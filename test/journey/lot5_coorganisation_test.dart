import 'package:boutik_ecole/figma/gsound.dart';
import 'package:boutik_ecole/figma/live/auth.dart';
import 'package:boutik_ecole/figma/live/backend.dart';
import 'package:boutik_ecole/figma/live/coorganisation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_supabase.dart';

/// Lot 5 : inscription d'un étudiant, gestion par les organisateurs, invitations de partenaires (serveur d'essai).
void main() {
  late FakeSupabase srv;
  const etudiant = Account(name: 'Eve Essai', phone: '', email: 'eve@example.test', password: '', role: 1, serverId: FakeSupabase.userId);
  const organisation = Account(name: 'Atelier Essai', phone: '', email: 'org@example.test', password: '', role: 2, serverId: FakeSupabase.userId);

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

  Future<void> ouvrir(WidgetTester t, Widget ecran, {Account compte = organisation, Size taille = const Size(390, 2400)}) async {
    t.view.physicalSize = taille;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(ProviderScope(overrides: [initialAccountProvider.overrideWithValue(compte)], child: MaterialApp(home: ecran)));
    await settleReal(t);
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
  bool appele(String nom) => srv.calls.any((c) => c.name == nom);

  testWidgets('fiche d’annonce : partenaires affichés et inscription motivée', (t) async {
    srv.rpc['ann_partners_list'] = (_) => [
          {'org_id': 'o2', 'name': 'Chantiers Essai', 'responsibility': 'Fournit le jury', 'status': 'accepted'},
        ];
    srv.rpc['ann_participation'] = (_) => {'open': true, 'enabled': true, 'capacity': 20, 'taken': 3, 'mine': null, 'can_manage': false, 'is_main': false};
    srv.rpc['ann_participate'] = (_) => null;
    await ouvrir(t, const Scaffold(body: SingleChildScrollView(child: AnnouncementCoorgBlock(id: 'a1'))), compte: etudiant);
    expect(find.text('Chantiers Essai · Fournit le jury'), findsOneWidget);
    expect(find.text('3 place(s) prise(s) sur 20'), findsOneWidget);
    expect(find.text('Organiser : partenaires et inscrits'), findsNothing);
    await toucher(t, find.text('S’inscrire'));
    await toucher(t, find.byKey(const Key('apply-ok')));
    expect(appele('ann_participate'), isFalse);
    await t.enterText(find.byKey(const Key('apply-why')), 'Je veux construire une maquette de pont.');
    await toucher(t, find.byKey(const Key('apply-ok')));
    expect(args('ann_participate')['p_ann'], 'a1');
    expect(t.takeException(), isNull);
    await fermer(t);
  });

  testWidgets('serveur sans ces fonctions : la fiche n’ajoute rien', (t) async {
    srv.failRpc.addAll(['ann_partners_list', 'ann_participation']);
    await ouvrir(t, const Scaffold(body: AnnouncementCoorgBlock(id: 'a1')), compte: etudiant);
    expect(find.byType(Text), findsNothing);
    expect(t.takeException(), isNull);
    await fermer(t);
  });

  for (final taille in const [Size(390, 2400), Size(820, 2400), Size(1536, 2400)]) {
    testWidgets('organisation ${taille.width.toInt()} : ouvrir, accepter, refuser avec motif, inviter', (t) async {
      srv.rpc['ann_participation'] = (_) => {'open': false, 'enabled': false, 'capacity': null, 'taken': 0, 'mine': null, 'can_manage': true, 'is_main': true};
      srv.rpc['ann_participants_list'] = (_) => [
            {'user_id': 'u1', 'name': 'Eve Essai', 'team': 'Bâtisseurs', 'motivation': 'Je veux participer.', 'status': 'applied'},
          ];
      srv.rpc['ann_partners_list'] = (_) => [];
      srv.rpc['ann_registration_set'] = (_) => null;
      srv.rpc['ann_participant_decide'] = (_) => 'accepted';
      srv.rpc['ann_partner_search'] = (_) => [
            {'id': 'o2', 'name': 'Chantiers Essai'},
          ];
      srv.rpc['ann_partner_invite'] = (_) => null;
      await ouvrir(t, const AnnouncementOrganiseScreen(id: 'a1'), taille: taille);
      await t.enterText(find.byKey(const Key('coorg-capacity')), '25');
      await toucher(t, find.byKey(const Key('audience-teacher')));
      await toucher(t, find.text('Ouvrir les inscriptions'));
      expect(args('ann_registration_set'), {'p_ann': 'a1', 'p_open': true, 'p_capacity': 25, 'p_audience': ['student', 'teacher']});
      await toucher(t, find.byKey(const Key('part-accept-u1')));
      expect(args('ann_participant_decide')['p_accept'], true);
      await toucher(t, find.byKey(const Key('part-refuse-u1')));
      await t.enterText(find.byType(TextField).last, 'Équipe complète');
      await t.pump();
      await toucher(t, find.text('Confirmer'));
      expect(args('ann_participant_decide')['p_note'], 'Équipe complète');
      await toucher(t, find.text('Inviter une organisation'));
      await toucher(t, find.byKey(const Key('partner-send')));
      expect(appele('ann_partner_invite'), isFalse);
      await t.enterText(find.byKey(const Key('partner-search')), 'Chan');
      await settleReal(t);
      await toucher(t, find.byKey(const Key('partner-o2')));
      await t.enterText(find.byKey(const Key('partner-role')), 'Jury technique');
      await toucher(t, find.byKey(const Key('partner-manage')));
      await toucher(t, find.byKey(const Key('partner-send')));
      expect(args('ann_partner_invite'), {'p_ann': 'a1', 'p_org': 'o2', 'p_responsibility': 'Jury technique', 'p_can_manage': true});
      expect(t.takeException(), isNull);
      await fermer(t);
    });
  }

  testWidgets('public : le bouton « S’inscrire » suit l’éligibilité donnée par le serveur', (t) async {
    srv.rpc['ann_partners_list'] = (_) => [];
    for (final eligible in [true, false]) {
      srv.rpc['ann_participation'] = (_) => {'open': true, 'capacity': null, 'taken': 0, 'mine': null, 'can_manage': false, 'audience': ['teacher', 'company'], 'eligible': eligible};
      await ouvrir(t, const Scaffold(body: SingleChildScrollView(child: AnnouncementCoorgBlock(id: 'a1'))));
      expect(find.text('Ouverte aux : enseignants, entreprises'), findsOneWidget);
      expect(find.text('S’inscrire'), eligible ? findsOneWidget : findsNothing);
      expect(t.takeException(), isNull);
      await fermer(t);
    }
  });

  testWidgets('invitations reçues : accepter', (t) async {
    srv.rpc['ann_coorg_list'] = (_) => [
          {'announcement': 'a1', 'title': 'Hackathon BTP', 'organizer': 'Atelier Essai', 'ann_status': 'published', 'org_id': 'o2', 'responsibility': 'Jury', 'status': 'invited', 'can_manage': false},
        ];
    srv.rpc['ann_partner_respond'] = (_) => 'accepted';
    await ouvrir(t, const CoorgListScreen());
    await toucher(t, find.byKey(const Key('coorg-accept-a1')));
    expect(args('ann_partner_respond'), {'p_ann': 'a1', 'p_accept': true, 'p_org': 'o2'});
    expect(t.takeException(), isNull);
    await fermer(t);
  });
}
