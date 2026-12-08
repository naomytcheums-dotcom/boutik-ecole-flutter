import 'package:boutik_ecole/figma/gsound.dart';
import 'package:boutik_ecole/figma/live/auth.dart';
import 'package:boutik_ecole/figma/live/backend.dart';
import 'package:boutik_ecole/figma/live/concours_screens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_supabase.dart';

/// Annonces : types adaptés, corrections demandées par l'équipe puis renvoyées par l'organisateur (serveur d'essai).
void main() {
  late FakeSupabase srv;
  const organisation = Account(name: 'Org Test', phone: '', email: 'org@example.test', password: '', role: 2, serverId: FakeSupabase.userId);
  const equipe = Account(name: 'Ada Admin', phone: '', email: 'ada@example.test', password: '', role: 0, staff: 'admin', serverId: FakeSupabase.userId);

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
    srv.rpc['ann_media'] = (_) => {};
  });
  tearDown(() => Backend.ready = false);

  Map<String, dynamic> annonce(String statut, {String? motif}) => {'id': 'a1', 'title': 'Partenariat briques', 'organizer': 'Chantiers', 'kind': 'partnership', 'domain': 'other', 'status': statut, 'review_note': motif};

  Future<void> ouvrir(WidgetTester t, Account compte, {Size taille = const Size(390, 1600)}) async {
    t.view.physicalSize = taille;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(ProviderScope(overrides: [initialAccountProvider.overrideWithValue(compte)], child: const MaterialApp(home: MyAnnouncementsScreen())));
    await settleReal(t);
  }

  Future<void> fermer(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 60));
  }

  Future<void> toucher(WidgetTester t, Finder f) async {
    await t.ensureVisible(f);
    await t.pump();
    await t.tap(f);
    await settleReal(t);
  }

  Map<String, dynamic> args(String nom) => Map<String, dynamic>.from(srv.calls.lastWhere((c) => c.name == nom).args as Map);

  test('chaque type a ses propres choix ; pas de récompense en argent entre organisations', () {
    expect(annKinds.keys, containsAll(['challenge', 'innovation_challenge', 'event', 'partnership', 'innovation', 'funding', 'collaboration']));
    expect(annDocumentChoices('partnership'), isNot(contains('Carte d’étudiant')));
    expect(annDocumentChoices('funding'), contains('Plan d’affaires'));
    expect(annAllowsPrize('funding'), isFalse);
    expect(annAllowsPrize('hackathon'), isTrue);
    expect(annStepChoices('collaboration'), contains('Rendez-vous de présentation'));
  });

  testWidgets('équipe : demander des corrections avec un motif, et lire l’historique', (t) async {
    srv.rpc['ann_my_posted'] = (_) => [annonce('pending')];
    srv.rpc['ann_request_changes'] = (_) => 'changes';
    srv.rpc['ann_history'] = (_) => [
          {'action': 'submitted', 'note': '', 'at': '2026-12-08T10:00:00Z', 'by': 'Org'},
        ];
    await ouvrir(t, equipe);
    await toucher(t, find.byKey(const Key('ann-changes-a1')));
    await t.enterText(find.byType(TextField).last, 'Précisez la description.');
    await t.pump();
    await toucher(t, find.text('Envoyer'));
    expect(args('ann_request_changes'), {'p_id': 'a1', 'p_note': 'Précisez la description.'});
    await t.pump(const Duration(seconds: 10));
    await toucher(t, find.byKey(const Key('ann-history-a1')));
    expect(find.textContaining('Envoyée par Org'), findsOneWidget);
    expect(t.takeException(), isNull);
    await fermer(t);
  });

  for (final taille in const [Size(390, 1600), Size(820, 1600), Size(1536, 1000)]) {
    testWidgets('organisateur ${taille.width.toInt()} : motif visible, corriger et renvoyer', (t) async {
      srv.rpc['ann_my_posted'] = (_) => [annonce('changes', motif: 'Précisez la description.')];
      srv.rpc['ann_detail'] = (_) => {'title': 'Partenariat briques', 'description': 'Court', 'deadline': '2027-01-10', 'official_url': 'https://exemple.cm/x'};
      srv.rpc['ann_resubmit'] = (_) => 'pending';
      await ouvrir(t, organisation, taille: taille);
      expect(find.text('Motif : Précisez la description.'), findsOneWidget);
      expect(find.text('Corrections demandées'), findsOneWidget);
      await toucher(t, find.byKey(const Key('ann-fix-a1')));
      await settleReal(t);
      await t.enterText(find.byKey(const Key('fix-description')), 'Nous cherchons un fournisseur de briques.');
      await toucher(t, find.byKey(const Key('fix-send')));
      final a = args('ann_resubmit');
      expect(a['p_id'], 'a1');
      expect((a['p'] as Map)['description'], 'Nous cherchons un fournisseur de briques.');
      expect((a['p'] as Map)['deadline'], '2027-01-10');
      expect(a.containsKey('p_path'), isFalse);
      expect(t.takeException(), isNull);
      await fermer(t);
    });
  }
}
