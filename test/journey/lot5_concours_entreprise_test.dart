import 'package:boutik_ecole/figma/gsound.dart';
import 'package:boutik_ecole/figma/live/auth.dart';
import 'package:boutik_ecole/figma/live/backend.dart';
import 'package:boutik_ecole/figma/live/org_contests.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_supabase.dart';

/// Lot 5 : concours notés d'une entreprise et leur validation (serveur d'essai).
void main() {
  late FakeSupabase srv;
  const compte = Account(name: 'Chantiers Essai', phone: '', email: 'org@example.test', password: '', role: 2, serverId: FakeSupabase.userId);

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

  Future<void> ouvrir(WidgetTester t, Widget ecran, Size taille) async {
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

  Map<String, dynamic> concours(String statut) => {
        'id': 'c1', 'title': 'Défi passerelle', 'description': 'Concevoir une passerelle.', 'theme': 'BTP', 'rules': '', 'city': 'Douala',
        'reg_close_at': '2027-01-10T22:59:00Z', 'submit_close_at': '2027-01-20T22:59:00Z', 'places': 20, 'entry_fee': 0,
        'status': statut, 'submitted': false, 'review_note': statut == 'draft' ? 'Précisez le règlement' : '',
        'jurors': [{'name': 'Tom E.', 'email': 'tom@example.test'}],
        'teams': [{'id': 't1', 'name': 'Les Ponts', 'hidden': false, 'members': 3, 'project': 'Passerelle bambou', 'description': 'Douze mètres.', 'demo_url': '', 'submitted': true, 'notes': 1}],
      };

  for (final taille in const [Size(390, 1800), Size(820, 1600), Size(1536, 1100)]) {
    testWidgets('entreprise ${taille.width.toInt()} : suivi, juré, résultats', (t) async {
      srv.rpc['contest_org_mine'] = (_) => [concours('judging')];
      srv.rpc['assign_contest_juror'] = (_) => 'added';
      srv.rpc['set_contest_status'] = (_) => 'results';
      await ouvrir(t, const OrgContestsScreen(), taille);
      expect(find.text('Délibération du jury'), findsOneWidget);
      expect(find.textContaining('Passerelle bambou · 1 note(s)'), findsOneWidget);
      await t.tap(find.text('Publier les résultats'));
      await settleReal(t);
      await t.tap(find.text('Confirmer'));
      await settleReal(t);
      expect(args('set_contest_status'), {'p_contest': 'c1', 'p_status': 'results'});
      expect(t.takeException(), isNull);
      await fermer(t);
    });
  }

  testWidgets('brouillon renvoyé : motif visible, envoi à validation sans dotation', (t) async {
    srv.rpc['contest_org_mine'] = (_) => [concours('draft')];
    srv.rpc['save_contest'] = (_) => 'c1';
    await ouvrir(t, const OrgContestsScreen(), const Size(820, 1600));
    expect(find.text('À corriger : Précisez le règlement'), findsOneWidget);
    await t.tap(find.widgetWithText(FilledButton, 'Envoyer à validation'));
    await settleReal(t);
    await t.tap(find.widgetWithText(FilledButton, 'Envoyer à validation').last);
    await settleReal(t);
    final a = args('save_contest');
    expect([a['p_id'], a['p_publish'], a['p_prize'], a['p_title']], ['c1', true, 0, 'Défi passerelle']);
    expect(t.takeException(), isNull);
    await fermer(t);
  });

  testWidgets('serveur sans la fonction : message clair', (t) async {
    srv.failRpc.add('contest_org_mine');
    await ouvrir(t, const OrgContestsScreen(), const Size(390, 900));
    expect(find.text('Réessayer'), findsOneWidget);
    expect(find.text('Créer un concours noté'), findsNothing);
    await fermer(t);
  });

  testWidgets('administration : valide et publie', (t) async {
    srv.rpc['contest_org_queue'] = (_) => [
          {...concours('draft'), 'organizer': 'Chantiers Essai'},
        ];
    srv.rpc['contest_org_decide'] = (_) => 'published';
    await ouvrir(t, const ContestReviewScreen(), const Size(390, 1400));
    await t.tap(find.text('Valider et publier'));
    await settleReal(t);
    expect(args('contest_org_decide'), {'p_id': 'c1', 'p_approve': true, 'p_note': ''});
    expect(t.takeException(), isNull);
    await fermer(t);
  });
}
