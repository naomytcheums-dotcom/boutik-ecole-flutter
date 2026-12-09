import 'dart:convert';

import 'package:boutik_ecole/figma/gen.dart' show GAnim;
import 'package:boutik_ecole/figma/live/account_phones.dart';
import 'package:boutik_ecole/figma/live/account_security.dart';
import 'package:boutik_ecole/figma/live/auth.dart';
import 'package:boutik_ecole/figma/live/backend.dart';
import 'package:boutik_ecole/figma/live/channel_status.dart';
import 'package:boutik_ecole/figma/live/decisions.dart' show mfaObligationText;
import 'package:boutik_ecole/figma/live/legal.dart';
import 'package:boutik_ecole/figma/live/personal_info.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../helpers/fake_supabase.dart';

/// H14b · lot COMPTE : mot de passe, déconnexion globale, conditions, numéros, rappel de profil, état réel des canaux.
void main() {
  late FakeSupabase srv;

  Future<void> openSession({String email = 'essai.test@example.test', Map<String, dynamic> meta = const {}}) async {
    final exp = DateTime.now().add(const Duration(hours: 2)).millisecondsSinceEpoch ~/ 1000;
    String b64(Map m) => base64Url.encode(utf8.encode(jsonEncode(m))).replaceAll('=', '');
    await Supabase.instance.client.auth.recoverSession(jsonEncode({
      'access_token': '${b64({'alg': 'HS256', 'typ': 'JWT'})}.${b64({'sub': FakeSupabase.userId, 'role': 'authenticated', 'exp': exp})}.signature',
      'token_type': 'bearer', 'expires_in': 7200, 'expires_at': exp, 'refresh_token': 'r',
      'user': {'id': FakeSupabase.userId, 'aud': 'authenticated', 'role': 'authenticated', 'email': email, 'app_metadata': <String, dynamic>{}, 'user_metadata': meta, 'created_at': '2026-01-01T00:00:00Z'},
    }));
  }

  setUpAll(() async {
    srv = await FakeSupabase.start();
    await srv.initSupabase();
  });
  tearDownAll(() => srv.close());
  setUp(() {
    Backend.ready = true;
    srv.calls.clear();
    srv.rpc.clear();
    srv.tables.clear();
    srv.auth.clear();
    srv.failRpc.clear();
  });

  group('numéros et canaux (logique pure)', () {
    const a = Account(name: 'Nina', phone: '', email: '', password: '', role: 1, serverId: FakeSupabase.userId);
    test('numéro d’inscription : fiche, identifiant de connexion, inscription — sinon vide', () {
      expect(registrationPhone(a.copyWith(phone: '677000081')), '677000081');
      expect(registrationPhone(a, sessionEmail: '690111222@phone.boutik-ecole.cm'), '690111222');
      expect(registrationPhone(a, sessionEmail: 'nina@example.com', sessionMetaPhone: '+237 655 00 00 01'), '655000001');
      expect(registrationPhone(a, sessionEmail: 'nina@example.com', sessionMetaPhone: 'abc'), '');
      expect(registrationPhone(null), '');
    });

    test('saisie d’un autre numéro : camerounais ou international, sinon refusé', () {
      expect(internationalPhone('677 00 00 81'), '+237677000081');
      expect(internationalPhone('+33 6 12 34 56 78'), '+33612345678');
      expect(internationalPhone('12'), isNull);
      expect(internationalPhone('+0123456789'), isNull);
      expect(formatPhone('677000081'), '+237 6 77 00 00 81');
    });

    test('état réel d’un canal : jamais une promesse', () {
      const verified = PhoneBook(primary: '+237677000081', primaryVerified: true);
      const unverified = PhoneBook(primary: '+237677000081');
      String s(String ch, {bool on = true, bool? ok, PhoneBook? book, bool device = false, String wa = ''}) => channelStatusText(channel: ch, on: on, configured: ok, book: book, hasDevice: device, whatsappNumber: wa);
      expect(s('whatsapp', on: false), contains('Désactivé'));
      expect(s('whatsapp', ok: false, book: verified), contains('non configuré'));
      expect(s('whatsapp', book: const PhoneBook()), contains('Aucun numéro'));
      expect(s('whatsapp', book: unverified), contains('à vérifier'));
      expect(s('whatsapp', book: verified, wa: '699000000'), contains('différent'));
      expect(s('whatsapp', book: verified, wa: '+237 677 00 00 81'), contains('Actif'));
      expect(s('app', device: false), contains('pas encore abonné'));
      expect(s('app', device: true), contains('reçoit'));
    });

    test('2FA : la règle affichée est facultative, aucune obligation inventée', () {
      expect(mfaObligationText(staff: false), startsWith('Facultative'));
      expect(mfaObligationText(staff: true), contains('pas encore imposée'));
    });

    test('mot de passe : chaque issue a un message lisible', () {
      for (final k in PasswordChangeKind.values) {
        expect(passwordChangeMessage(PasswordChangeResult(k)), isNotEmpty);
      }
      expect(passwordChangeMessage(const PasswordChangeResult(PasswordChangeKind.failed, 'quota')), contains('quota'));
    });
  });

  group('changement de mot de passe et déconnexion globale (serveur simulé)', () {
    setUp(() => openSession());

    test('mot de passe actuel refusé par le serveur : rien n’est modifié', () async {
      srv.auth['token'] = (_) => (status: 400, body: {'error_code': 'invalid_credentials', 'msg': 'Invalid login credentials'});
      final r = await changePasswordRequest(current: 'Ancien1234', next: 'Nouveau5678');
      expect(r.kind, PasswordChangeKind.wrongCurrent);
      expect(srv.calls.where((c) => c.name == 'user'), isEmpty);
    });

    test('même mot de passe : refusé sans appel au serveur', () async {
      final r = await changePasswordRequest(current: 'Ancien1234', next: 'Ancien1234');
      expect(r.kind, PasswordChangeKind.sameAsOld);
      expect(srv.calls, isEmpty);
    });

    test('mot de passe actuel exact : le nouveau est envoyé au serveur et la connexion de contrôle est refermée', () async {
      srv.auth['token'] = (_) => (status: 200, body: {'access_token': 'probe', 'refresh_token': 'probe-r', 'token_type': 'bearer', 'expires_in': 3600});
      srv.auth['logout'] = (_) => (status: 204, body: null);
      srv.auth['user'] = (_) => (
            status: 200,
            body: {'id': FakeSupabase.userId, 'aud': 'authenticated', 'role': 'authenticated', 'email': 'essai.test@example.test', 'app_metadata': <String, dynamic>{}, 'user_metadata': <String, dynamic>{}, 'created_at': '2026-01-01T00:00:00Z'}
          );
      final r = await changePasswordRequest(current: 'Ancien1234', next: 'Nouveau5678');
      expect(r.kind, PasswordChangeKind.done);
      expect(srv.callsOf('user').single.args['password'], 'Nouveau5678');
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(srv.callsOf('logout').first.query['scope'], 'local');
    });

    test('mot de passe trop faible : message dédié', () async {
      srv.auth['token'] = (_) => (status: 200, body: {'access_token': 'probe', 'refresh_token': 'probe-r', 'token_type': 'bearer', 'expires_in': 3600});
      srv.auth['logout'] = (_) => (status: 204, body: null);
      srv.auth['user'] = (_) => (status: 422, body: {'code': 422, 'error_code': 'weak_password', 'msg': 'Password is too weak'});
      final r = await changePasswordRequest(current: 'Ancien1234', next: 'Nouveau5678');
      expect(r.kind, PasswordChangeKind.weak);
    });

    test('déconnexion de tous les appareils : appareils retirés, puis sessions fermées (portée globale)', () async {
      srv.rpc['unregister_all_devices'] = (_) => null;
      srv.auth['logout'] = (_) => (status: 204, body: null);
      final r = await closeAllSessions();
      expect(r.devicesCleared, isTrue);
      expect(r.revoked, isTrue);
      expect(srv.callsOf('unregister_all_devices'), hasLength(1));
      expect(srv.callsOf('logout').single.query['scope'], 'global');
    });

    test('déconnexion globale refusée par le serveur : échec annoncé avec le motif, aucun faux succès', () async {
      srv.rpc['unregister_all_devices'] = (_) => null;
      srv.auth['logout'] = (_) => (status: 500, body: {'msg': 'panne simulée'});
      final r = await closeAllSessions();
      expect(r.revoked, isFalse);
      expect(Backend.signOutAllError, isNotNull);
    });
  });

  group('écrans', () {
    Future<ProviderContainer> pumpApp(WidgetTester t, Widget home, {Account? account}) async {
      GAnim.enabled = false;
      t.view.physicalSize = const Size(390, 1000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final c = ProviderContainer(overrides: [if (account != null) initialAccountProvider.overrideWithValue(account)]);
      addTearDown(c.dispose);
      await t.pumpWidget(UncontrolledProviderScope(container: c, child: MaterialApp(home: Scaffold(body: home))));
      await settleReal(t);
      return c;
    }

    Future<void> finish(WidgetTester t) async {
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 61));
    }

    const nina = Account(name: 'Nina Test', phone: '', email: 'nina@example.com', password: '', role: 1, serverId: FakeSupabase.userId);

    testWidgets('conditions : l’acceptation confirmée par le serveur se voit aussitôt, sans relecture', (t) async {
      await openSession();
      srv.rpc['my_terms'] = (_) => null;
      srv.rpc['my_sales_terms'] = (_) => null;
      final c = await pumpApp(t, const SizedBox(height: 400, child: TermsAcceptedPanel()), account: nina);
      expect(find.textContaining('déjà accepté'), findsNothing);
      c.read(termsAcceptedForProvider.notifier).confirm(FakeSupabase.userId);
      await settleReal(t);
      expect(find.textContaining('déjà accepté'), findsOneWidget);
      await finish(t);
    });

    testWidgets('informations personnelles : numéro d’inscription pré-rempli, autres numéros listés et ajout proposé', (t) async {
      await openSession(email: '677000081@phone.boutik-ecole.cm');
      srv.rpc['profile_phones_list'] = (_) => {
            'primary': null,
            'extras': [
              {'id': '22222222-2222-4222-8222-222222222222', 'phone': '+237699112233', 'label': 'Pro', 'verified': false}
            ],
          };
      await pumpApp(t, const PersonalInfoPage(), account: nina);
      final fields = tester(t);
      expect(fields, contains('677000081'));
      final dump = [for (final w in t.widgetList<Text>(find.byType(Text))) w.data ?? ''].join(' | ');
      expect(find.text('+237 6 99 11 22 33'), findsOneWidget, reason: dump);
      expect(find.textContaining('Déclaré, non vérifié'), findsOneWidget);
      expect(find.text('Ajouter un numéro'), findsOneWidget);
      await finish(t);
    });

    testWidgets('rappel de profil : une fenêtre par jour au plus, avec ce qui manque', (t) async {
      await openSession();
      srv.rpc['profile_completion_reminder'] = (_) => {'missing': ['ville', 'photo de profil'], 'notified': true};
      late WidgetRef captured;
      late BuildContext ctx;
      await pumpApp(
        t,
        Consumer(builder: (context, ref, _) {
          captured = ref;
          ctx = context;
          return const SizedBox();
        }),
        account: nina,
      );
      final first = remindIncompleteProfile(ctx, captured);
      await settleReal(t);
      expect(find.text('Complétez votre profil'), findsOneWidget);
      expect(find.text('ville'), findsOneWidget);
      expect(find.byIcon(Icons.location_on_outlined), findsOneWidget, reason: 'une icône (pas un emoji) devant l’élément manquant');
      expect(find.text('📍'), findsNothing);
      await t.tap(find.text('Plus tard'));
      await settleReal(t);
      expect(await first, isTrue);
      expect(await t.runAsync(() => remindIncompleteProfile(ctx, captured)), isFalse);
      expect(srv.callsOf('profile_completion_reminder'), hasLength(1));
      await finish(t);
    });

    testWidgets('rappel de profil : profil complet, aucune fenêtre', (t) async {
      await openSession();
      srv.rpc['profile_completion_reminder'] = (_) => {'missing': <String>[], 'notified': false};
      late WidgetRef captured;
      late BuildContext ctx;
      await pumpApp(
        t,
        Consumer(builder: (context, ref, _) {
          captured = ref;
          ctx = context;
          return const SizedBox();
        }),
        account: nina,
      );
      final shown = await t.runAsync(() => remindIncompleteProfile(ctx, captured));
      expect(shown, isFalse);
      expect(find.text('Complétez votre profil'), findsNothing);
      await finish(t);
    });
  });
}

List<String> tester(WidgetTester t) => [for (final f in t.widgetList<TextField>(find.byType(TextField))) f.controller?.text ?? ''];
