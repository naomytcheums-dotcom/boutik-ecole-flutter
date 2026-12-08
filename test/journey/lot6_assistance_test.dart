import 'package:boutik_ecole/figma/gsound.dart';
import 'package:boutik_ecole/figma/live/assistance.dart';
import 'package:boutik_ecole/figma/live/auth.dart';
import 'package:boutik_ecole/figma/live/backend.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_supabase.dart';

/// Lot 6 : assistance (ligne épinglée, fil, boîte de l'équipe) et badges (serveur d'essai).
void main() {
  late FakeSupabase srv;
  const compte = Account(name: 'Moi Test', phone: '', email: 'moi@example.test', password: '', role: 0, serverId: FakeSupabase.userId);

  setUpAll(() async {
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
  tearDown(() => Backend.ready = false);

  Future<void> ouvrir(WidgetTester t, Widget ecran, {Size taille = const Size(390, 1400)}) async {
    t.view.physicalSize = taille;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(ProviderScope(overrides: [initialAccountProvider.overrideWithValue(compte)], child: MaterialApp(home: ecran)));
    await settleReal(t);
  }

  Future<void> fermer(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 60));
  }

  Map<String, dynamic> args(String nom) => Map<String, dynamic>.from(srv.calls.lastWhere((c) => c.name == nom).args as Map);

  testWidgets('ligne épinglée : réponse non lue ; absente si le serveur ne connaît pas l’assistance', (t) async {
    srv.rpc['support_chat_summary'] = (_) => {'last_body': 'Nous regardons.', 'unread': 1, 'agent': false};
    await ouvrir(t, const Scaffold(body: SupportPinnedTile()));
    expect(find.text('Assistance Boutik-École'), findsOneWidget);
    expect(find.text('Nous regardons.'), findsOneWidget);
    expect(t.takeException(), isNull);
    await fermer(t);
    srv.failRpc.add('support_chat_summary');
    await ouvrir(t, const Scaffold(body: SupportPinnedTile()));
    expect(find.byKey(const Key('support-pinned')), findsNothing);
    await fermer(t);
  });

  for (final taille in const [Size(390, 1400), Size(820, 1400), Size(1536, 900)]) {
    testWidgets('fil d’assistance ${taille.width.toInt()} : envoi', (t) async {
      srv.rpc['support_chat_get'] = (_) => {
            'name': 'Boutik-École',
            'messages': [
              {'id': 1, 'body': 'Ma commande est bloquée', 'mine': true, 'from_support': false, 'created_at': '2026-12-08T10:00:00Z'},
              {'id': 2, 'body': 'Nous regardons.', 'mine': false, 'from_support': true, 'created_at': '2026-12-08T11:00:00Z'},
            ],
          };
      srv.rpc['support_chat_send'] = (_) => null;
      await ouvrir(t, const SupportChatScreen(), taille: taille);
      expect(find.text('Nous regardons.'), findsOneWidget);
      await t.enterText(find.byKey(const Key('support-input')), 'Merci');
      await t.tap(find.byKey(const Key('support-send')));
      await settleReal(t);
      expect(args('support_chat_send'), {'p_body': 'Merci', 'p_user': null});
      expect(t.takeException(), isNull);
      await fermer(t);
    });
  }

  testWidgets('boîte de l’équipe et réponse à une personne', (t) async {
    srv.rpc['support_chat_inbox'] = (_) => [
          {'user_id': 'u1', 'name': 'Carl Essai', 'last_body': 'Bonjour', 'last_at': '2026-12-08T10:00:00Z', 'waiting': true},
        ];
    await ouvrir(t, const SupportChatInboxScreen());
    expect(find.text('À répondre'), findsOneWidget);
    expect(t.takeException(), isNull);
    await fermer(t);
    srv.rpc['support_chat_get'] = (_) => {'name': 'Carl Essai', 'messages': []};
    srv.rpc['support_chat_send'] = (_) => null;
    await ouvrir(t, const SupportChatScreen(userId: 'u1'));
    await t.enterText(find.byKey(const Key('support-input')), 'Bonjour Carl');
    await t.tap(find.byKey(const Key('support-send')));
    await settleReal(t);
    expect(args('support_chat_send')['p_user'], 'u1');
    await fermer(t);
  });

  testWidgets('badges : critère affiché ; aucun badge, aucune rubrique', (t) async {
    srv.rpc['profile_badges'] = (_) => [
          {'code': 'projet_valide', 'label': 'Projet validé', 'criterion': 'Projet publié après examen', 'count': 2, 'since': '2026-11-01T00:00:00Z'},
        ];
    await ouvrir(t, const Scaffold(body: BadgesBlock(userId: 'u1')));
    expect(find.text('Projet validé · 2'), findsOneWidget);
    expect(find.textContaining('Projet publié après examen'), findsOneWidget);
    await fermer(t);
    srv.rpc['profile_badges'] = (_) => [];
    await ouvrir(t, const Scaffold(body: BadgesBlock(userId: 'u1')));
    expect(find.text('Badges'), findsNothing);
    await fermer(t);
  });
}
