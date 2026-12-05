import 'dart:convert';

import 'package:boutik_ecole/app.dart';
import 'package:boutik_ecole/figma/gen.dart' show GAnim;
import 'package:boutik_ecole/figma/live/account_menu.dart' show accountMenuEntries;
import 'package:boutik_ecole/figma/live/auth.dart';
import 'package:boutik_ecole/figma/live/backend.dart';
import 'package:boutik_ecole/figma/live/diplomes.dart';
import 'package:boutik_ecole/figma/live/diplomes_admin.dart';
import 'package:boutik_ecole/figma/live/diplomes_api.dart';
import 'package:boutik_ecole/figma/live/diplomes_public.dart';
import 'package:boutik_ecole/figma/live/qr.dart' show QrView, profileDeepLinkOf;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_supabase.dart';
import '../helpers/render.dart' show loadAppFonts;

/// F-037 : écrans du passeport de diplômes (titulaire, contrôle administrateur, vérification publique), sur le faux serveur.
const _ref = '0123456789abcdef0123456789abcdef';
const _student = Account(name: 'Aline Essai', phone: '', email: 'a@example.test', password: '', role: 1, serverId: FakeSupabase.userId);

const _proof = {'integrity': 'intact', 'signature': 'unsigned', 'content_hash': 'ab', 'invalidated_at': null, 'anchor': {'status': 'not_anchored'}};

Map<String, dynamic> _dossier(String status, {bool share = false, List<Map<String, dynamic>> documents = const []}) => {
      'id': 'd1', 'kind': 'diploma', 'title': 'Licence professionnelle en génie logiciel et systèmes répartis', 'field': 'Informatique', 'holder_name': 'Aline Essai',
      'awarding_body': 'Université d’essai', 'award_date': '2024-07-15', 'diploma_number': 'N-42', 'authenticating_body': 'Organisme d’essai', 'authentication_reference': 'R-1',
      'authentication_date': '2024-09-01', 'student_note': '', 'status': status, 'decision_reason': status == 'rejected' ? 'Pièce illisible' : null, 'submitted_at': '2026-01-02T00:00:00Z',
      'verified_at': status == 'verified' ? '2026-01-05T00:00:00Z' : null, 'revoked_at': null, 'public_ref': status == 'verified' ? _ref : null, 'share_enabled': share,
      'share_fields': share ? ['title'] : [], 'contest_status': null, 'documents': documents, 'history_intact': true,
      'history': [{'at': '2026-01-02T00:00:00Z', 'by': 'owner', 'action': 'submitted', 'note': '', 'internal': false}],
      'proof': status == 'verified' ? _proof : null,
    };

void main() {
  late FakeSupabase srv;
  setUpAll(() async {
    await loadAppFonts();
    srv = await FakeSupabase.start();
    await srv.initSupabase();
  });
  tearDownAll(() => srv.close());
  setUp(() {
    GAnim.enabled = false;
    Backend.ready = true;
    srv.calls.clear();
    srv.rpc.clear();
    srv.failRpc.clear();
  });

  Future<void> pump(WidgetTester t, Widget page, {Account? account = _student, Size size = const Size(390, 900)}) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(ProviderScope(overrides: [if (account != null) initialAccountProvider.overrideWithValue(account)], child: MaterialApp(home: page)));
    await settleReal(t);
  }

  Future<void> tapText(WidgetTester t, String label) async {
    final f = find.text(label).first;
    if (find.text(label).evaluate().isEmpty) await t.scrollUntilVisible(find.text(label), 250, scrollable: find.byType(Scrollable).first);
    await t.ensureVisible(f);
    await t.pump();
    await t.tap(f);
    await settleReal(t);
  }

  // fin de test : l'écran est démonté et les minuteries du client (requêtes, messages) s'écoulent
  void screen(String name, Future<void> Function(WidgetTester t) body) => testWidgets(name, (t) async {
        await body(t);
        await t.pumpWidget(const SizedBox());
        await t.pump(const Duration(seconds: 60));
      });

  test('lien public du QR : ouvert directement, et lui seul parmi les pages de vérification de diplôme', () {
    expect(diplomaPublicUrl(_ref), endsWith('/#/verifier/diplome/$_ref'));
    expect(profileDeepLinkOf('/verifier/diplome/$_ref'), '/verifier/diplome/$_ref');
    expect(profileDeepLinkOf('/diplomes'), isNull);
    expect(profileDeepLinkOf('/admin/diplomes'), isNull);
  });

  test('menu : « Mes diplômes » pour la personne, « Contrôle des diplômes » pour l’administrateur seul', () {
    bool has(String role, String label) => accountMenuEntries(role).any((e) => e.$1 == label);
    for (final r in ['client', 'student']) {
      expect(has(r, 'Mes diplômes'), isTrue, reason: r);
      expect(has(r, 'Contrôle des diplômes'), isFalse, reason: r);
    }
    for (final r in ['company', 'dept', 'direction', 'finance', 'support', 'visitor']) {
      expect(has(r, 'Contrôle des diplômes'), isFalse, reason: r);
    }
    expect(has('admin', 'Contrôle des diplômes'), isTrue);
    expect(has('company', 'Mes diplômes'), isFalse);
  });

  screen('titulaire : nouveau compte sans aucun dossier fictif, circuit et limite de la validation expliqués', (t) async {
    srv.rpc['diploma_mine'] = (_) => [];
    await pump(t, const DiplomasPage());
    expect(find.text('Aucun diplôme déposé'), findsOneWidget);
    expect(find.textContaining('ni la délivrance du diplôme'), findsOneWidget);
    expect(find.text('Ajouter un diplôme'), findsOneWidget);
  });

  screen('titulaire : lecture en échec = message et nouvelle tentative, jamais un faux vide', (t) async {
    srv.failRpc.add('diploma_mine');
    await pump(t, const DiplomasPage());
    expect(find.text('Lecture impossible'), findsOneWidget);
    expect(find.text('Aucun diplôme déposé'), findsNothing);
  });

  screen('titulaire : brouillon enregistré avec les champs saisis', (t) async {
    srv.rpc['diploma_save'] = (_) => 'd1';
    srv.rpc['diploma_mine'] = (_) => [_dossier('draft')];
    await pump(t, const DiplomaPage(id: 'nouveau'));
    await t.enterText(find.byType(TextField).first, 'Licence');
    await tapText(t, 'Enregistrer le brouillon');
    final c = srv.callsOf('diploma_save').single;
    expect(c.args['p_id'], isNull);
    expect((c.args['p'] as Map)['title'], 'Licence');
    expect((c.args['p'] as Map)['kind'], 'diploma');
    await t.pump(const Duration(seconds: 5));
  });

  screen('titulaire : diplôme validé, partage choisi information par information, QR seulement une fois activé', (t) async {
    var shared = false;
    srv.rpc['diploma_mine'] = (_) => [_dossier('verified', share: shared)];
    srv.rpc['diploma_share_set'] = (_) => shared = true;
    await pump(t, const DiplomaPage(id: 'd1'));
    expect(find.byType(QrView), findsNothing);
    await tapText(t, 'Intitulé');
    await tapText(t, 'Activer le partage');
    expect(srv.callsOf('diploma_share_set').single.args, {'p_id': 'd1', 'p_enabled': true, 'p_fields': ['title']});
    await t.scrollUntilVisible(find.byType(QrView), 250, scrollable: find.byType(Scrollable).first);
    expect(find.text('Couper le partage'), findsOneWidget);
    await t.pump(const Duration(seconds: 5));
  });

  screen('titulaire : refus motivé et contestation', (t) async {
    srv.rpc['diploma_mine'] = (_) => [_dossier('rejected')];
    srv.rpc['diploma_contest'] = (_) => true;
    await pump(t, const DiplomaPage(id: 'd1'));
    expect(find.text('Motif : Pièce illisible'), findsOneWidget);
    expect(find.text('Envoyer pour contrôle'), findsNothing);
    await t.scrollUntilVisible(find.text('Envoyer la contestation'), 250, scrollable: find.byType(Scrollable).first);
    await t.enterText(find.byType(TextField).last, 'La pièce a été rescannée en entier.');
    await tapText(t, 'Envoyer la contestation');
    expect(srv.callsOf('diploma_contest').single.args['p_message'], 'La pièce a été rescannée en entier.');
    await t.pump(const Duration(seconds: 5));
  });

  screen('administrateur : intégrité recalculée sur le fichier consulté, contrôles et observations envoyés avec la décision', (t) async {
    const path = 'u/d1/scan.jpg';
    final served = fileSha256(utf8.encode(jsonEncode({'Key': 'diplomas-private/$path', 'signedURL': '/object/sign/x?token=t'})));
    final d = {
      ..._dossier('in_review', documents: [
        {'id': 'f1', 'role': 'diploma', 'path': path, 'file_name': 'scan.jpg', 'mime': 'image/jpeg', 'sha256': served},
        {'id': 'f2', 'role': 'authentication', 'path': 'u/d1/auth.jpg', 'file_name': 'auth.jpg', 'mime': 'image/jpeg', 'sha256': 'autre'},
      ]),
      'account_name': 'Aline Essai', 'own_file': false, 'duplicates': [{'reason': 'même fichier', 'account_name': 'Autre', 'status': 'submitted'}],
    };
    srv.rpc['diploma_admin_get'] = (_) => d;
    srv.rpc['diploma_decide'] = (_) => 'verified';
    await pump(t, const AdminDiplomaPage(id: 'd1'), size: const Size(1280, 900));
    expect(find.text('Signaux de copie'), findsOneWidget);
    await tapText(t, 'Consulter et contrôler');
    expect(find.textContaining('Intégrité confirmée'), findsOneWidget);
    await tapText(t, 'Consulter et contrôler');
    expect(find.textContaining('ALERTE : le fichier diffère'), findsOneWidget);
    await tapText(t, 'Les documents sont lisibles et complets');
    await tapText(t, 'Valider');
    final args = srv.callsOf('diploma_decide').single.args;
    expect(args['p_decision'], 'verify');
    expect(args['p_checks'], {'readable': true});
    expect((args['p_file_hashes'] as Map)['f1'], served);
    await t.pump(const Duration(seconds: 5));
  });

  screen('administrateur : son propre dossier ne propose aucune décision', (t) async {
    srv.rpc['diploma_admin_get'] = (_) => {..._dossier('submitted'), 'account_name': 'Moi', 'own_file': true, 'duplicates': []};
    await pump(t, const AdminDiplomaPage(id: 'd1'));
    await t.scrollUntilVisible(find.textContaining('un autre administrateur'), 250, scrollable: find.byType(Scrollable).first);
    expect(find.text('Valider'), findsNothing);
    expect(find.text('Refuser'), findsNothing);
  });

  screen('public : sans compte, seulement les informations partagées ; initiales si le nom n’est pas partagé', (t) async {
    srv.rpc['diploma_public_verify'] = (_) => {'found': true, 'ref': _ref, 'kind': 'diploma', 'status': 'verified', 'validated_at': '2026-01-05T00:00:00Z', 'holder_initials': 'A. E.', 'title': 'Licence', 'proof': _proof};
    await pump(t, const DiplomaVerifyPage(reference: _ref), account: null);
    expect(find.text('Validé par Boutik-École'), findsOneWidget);
    expect(find.text('A. E.'), findsOneWidget);
    expect(find.textContaining('Aline'), findsNothing);
    expect(find.text('Délivré par'), findsNothing);
    expect(find.textContaining('pas encore inscrite'), findsOneWidget);
    expect(srv.callsOf('diploma_public_verify').single.args, {'p_ref': _ref});
  });

  screen('public : preuve altérée signalée, jamais présentée comme valide', (t) async {
    srv.rpc['diploma_public_verify'] = (_) => {'found': true, 'ref': _ref, 'kind': 'diploma', 'status': 'verified', 'holder_initials': 'A. E.', 'proof': {..._proof, 'integrity': 'altered'}};
    await pump(t, const DiplomaVerifyPage(reference: _ref), account: null);
    expect(find.text('ALERTE : preuve altérée'), findsOneWidget);
    expect(find.text('Validé par Boutik-École'), findsNothing);
  });

  screen('public : lien inconnu ou partage coupé', (t) async {
    srv.rpc['diploma_public_verify'] = (_) => {'found': false};
    await pump(t, const DiplomaVerifyPage(reference: 'x'), account: null);
    expect(find.text('Aucun diplôme consultable'), findsOneWidget);
  });

  for (final w in [360.0, 390.0, 600.0, 736.0, 768.0, 1024.0, 1280.0, 1440.0]) {
    screen('mise en page à ${w.toInt()} de large : titulaire, contrôle et page publique sans débordement', (t) async {
      final docs = [
        {'id': 'f1', 'role': 'diploma', 'path': 'u/d1/a.jpg', 'file_name': 'un-nom-de-fichier-particulierement-long-pour-un-scan-de-diplome-original.jpg', 'mime': 'image/jpeg', 'sha256': 'x'},
        {'id': 'f2', 'role': 'authentication', 'path': 'u/d1/b.pdf', 'file_name': 'preuve.pdf', 'mime': 'application/pdf', 'sha256': 'y'},
      ];
      srv.rpc['diploma_mine'] = (_) => [_dossier('verified', share: true, documents: docs)];
      srv.rpc['diploma_admin_get'] = (_) => {..._dossier('submitted', documents: docs), 'account_name': 'Aline Essai', 'own_file': false, 'duplicates': []};
      srv.rpc['diploma_admin_queue'] = (_) => [{'id': 'd1', 'title': _dossier('submitted')['title'], 'holder_name': 'Aline Essai', 'account_name': 'Aline Essai', 'status': 'submitted', 'submitted_at': '2026-01-02T00:00:00Z', 'contest_status': 'open'}];
      srv.rpc['diploma_anchor_status'] = (_) => {'waiting': 3, 'batches': [{'created_at': '2026-01-02T00:00:00Z', 'leaves': 4, 'status': 'submitted', 'last_error': 'aucun calendrier n’a répondu'}]};
      srv.rpc['diploma_public_verify'] = (_) => {'found': true, 'ref': _ref, 'kind': 'diploma', 'status': 'revoked', 'holder_name': 'Aline Essai', 'title': _dossier('verified')['title'], 'proof': {..._proof, 'content_hash': 'a' * 64}};
      for (final page in [const DiplomasPage(), const DiplomaPage(id: 'd1'), const AdminDiplomasPage(), const AdminDiplomaPage(id: 'd1'), const DiplomaVerifyPage(reference: _ref)]) {
        await pump(t, page, size: Size(w, 800));
        for (var i = 0; i < 12; i++) {
          await t.drag(find.byType(Scrollable).first, const Offset(0, -600), warnIfMissed: false);
          await t.pump(const Duration(milliseconds: 50));
        }
        expect(t.takeException(), isNull, reason: '${page.runtimeType} à $w');
        await t.pumpWidget(const SizedBox());
      }
    });
  }

  screen('accès direct : un étudiant n’ouvre pas le contrôle ; la page publique s’ouvre sans compte', (t) async {
    t.view.physicalSize = const Size(390, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(ProviderScope(overrides: [initialAccountProvider.overrideWithValue(_student)], child: const BoutikEcoleApp(initialLocation: '/admin/diplomes')));
    await settleReal(t);
    expect(find.byType(AdminDiplomasPage), findsNothing);
    expect(srv.callsOf('diploma_admin_queue'), isEmpty);
    await t.pumpWidget(const SizedBox());
    srv.rpc['diploma_public_verify'] = (_) => {'found': false};
    await t.pumpWidget(const ProviderScope(child: BoutikEcoleApp(initialLocation: '/verifier/diplome/$_ref')));
    await settleReal(t);
    expect(find.byType(DiplomaVerifyPage), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 30));
  });
}
