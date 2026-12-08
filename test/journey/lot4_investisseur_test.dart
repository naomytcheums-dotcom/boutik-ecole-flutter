import 'package:boutik_ecole/figma/gsound.dart';
import 'package:boutik_ecole/figma/live/auth.dart';
import 'package:boutik_ecole/figma/live/backend.dart';
import 'package:boutik_ecole/figma/live/investors.dart';
import 'package:boutik_ecole/figma/live/profile_public.dart';
import 'package:boutik_ecole/figma/live/social_profile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_supabase.dart';

/// Lot 4 : profil, découverte, favoris, suivi d'un intérêt, portefeuille (serveur d'essai).
void main() {
  late FakeSupabase srv;
  const compte = Account(name: 'Ines Essai', phone: '', email: 'ines@example.test', password: '', role: 0, serverId: FakeSupabase.userId);
  const investisseur = SocialProfile(id: '44444444-4444-4444-8444-444444444444', name: 'Ines Essai', role: 'investor', city: '', institution: '', department: '', bio: '', skills: '', avatarUrl: '', certified: false, postsCount: 0, followersCount: 0, followingCount: 0, rating: 0, ratingCount: 0);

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

  Future<void> ouvrir(WidgetTester t, Widget ecran, {Size taille = const Size(390, 2200)}) async {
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

  Future<void> toucher(WidgetTester t, Finder f) async {
    await t.ensureVisible(f);
    await t.pump();
    await t.tap(f);
    await settleReal(t);
  }

  Map<String, dynamic> args(String nom) => Map<String, dynamic>.from(srv.calls.lastWhere((c) => c.name == nom).args as Map);
  bool appele(String nom) => srv.calls.any((c) => c.name == nom);

  testWidgets('demande : présentation et type de soutien exigés, aucune somme ne transite', (t) async {
    srv.rpc['investor_me'] = (_) => null;
    srv.rpc['investor_apply'] = (_) => {'status': 'pending'};
    await ouvrir(t, const InvestorSpaceScreen());
    expect(find.textContaining('Aucune somme ne transite'), findsOneWidget);
    await toucher(t, find.text('Envoyer ma demande'));
    expect(appele('investor_apply'), isFalse);
    await t.enterText(find.byKey(const Key('investor-bio')), 'J’accompagne des projets étudiants depuis cinq ans.');
    await toucher(t, find.byKey(const Key('support-mentoring')));
    await toucher(t, find.text('Envoyer ma demande'));
    expect((args('investor_apply')['p'] as Map)['support_types'], ['mentoring']);
    await fermer(t);
  });

  testWidgets('découverte : favori, dossier et demande d’information', (t) async {
    srv.rpc['investor_projects'] = (_) => [
          {'id': 'pr1', 'title': 'Four solaire', 'summary': 'Un four.', 'domain': 'Énergie', 'progress': 'Prototype', 'owner': 'Eve Essai', 'match': true, 'favorite': false, 'deal': null},
        ];
    srv.rpc['investor_favorite'] = (_) => true;
    srv.rpc['deal_open'] = (_) => 'd1';
    await ouvrir(t, const InvestorProjectsScreen());
    expect(find.text('Dans vos secteurs'), findsOneWidget);
    expect(find.byKey(const Key('dossier-pr1')), findsOneWidget);
    await toucher(t, find.byKey(const Key('fav-pr1')));
    expect(args('investor_favorite'), {'p_project': 'pr1', 'p_on': true});
    await toucher(t, find.byKey(const Key('contact-pr1')));
    await t.enterText(find.byType(TextField).last, 'Quel est le coût du prototype ?');
    await t.pump();
    await toucher(t, find.text('Envoyer'));
    expect(args('deal_open')['p_project'], 'pr1');
    expect(t.takeException(), isNull);
    await fermer(t);
  });

  testWidgets('suivi côté porteur : accepter un soutien demande s’il doit être public ; pas de bouton « proposer un soutien »', (t) async {
    srv.rpc['deal_get'] = (_) => {
          'id': 'd1', 'status': 'open', 'as_investor': false, 'project': 'pr1', 'title': 'Four solaire', 'other_id': 'u1', 'other': 'Ines Essai',
          'items': [
            {'id': 1, 'mine': false, 'kind': 'message', 'body': 'Bonjour', 'state': 'info', 'place': '', 'answer': ''},
            {'id': 2, 'mine': false, 'kind': 'support', 'body': 'Deux heures de suivi par mois.', 'support_type': 'mentoring', 'state': 'proposed', 'place': '', 'answer': ''},
          ],
        };
    srv.rpc['deal_answer'] = (_) => 'accepted';
    srv.rpc['deal_message'] = (_) => null;
    await ouvrir(t, const DealScreen(dealId: 'd1'));
    expect(find.text('Proposer un soutien'), findsNothing);
    await toucher(t, find.byKey(const Key('item-accept-2')));
    expect(appele('deal_answer'), isFalse);
    await toucher(t, find.byKey(const Key('accept-private')));
    expect(args('deal_answer'), {'p_item': 2, 'p_accept': true, 'p_public': false});
    await t.enterText(find.byKey(const Key('deal-input')), 'Merci beaucoup');
    await toucher(t, find.text('Envoyer'));
    expect(args('deal_message')['p_body'], 'Merci beaucoup');
    expect(t.takeException(), isNull);
    await fermer(t);
  });

  testWidgets('suivi côté investisseur : engagement décrit avant envoi ; suivi clos sans action', (t) async {
    var clos = false;
    srv.rpc['deal_get'] = (_) => {'id': 'd1', 'status': clos ? 'closed' : 'open', 'as_investor': true, 'project': 'pr1', 'title': 'Four solaire', 'other_id': 'u2', 'other': 'Eve Essai', 'items': []};
    srv.rpc['deal_support'] = (_) => null;
    srv.rpc['deal_close'] = (_) => null;
    await ouvrir(t, const DealScreen(dealId: 'd1'));
    await toucher(t, find.text('Proposer un soutien'));
    await toucher(t, find.byKey(const Key('support-ok')));
    expect(appele('deal_support'), isFalse);
    await t.enterText(find.byKey(const Key('support-terms')), 'Deux heures de suivi par mois pendant six mois.');
    await toucher(t, find.byKey(const Key('support-ok')));
    expect(args('deal_support')['p_type'], 'mentoring');
    clos = true;
    await toucher(t, find.byKey(const Key('deal-close')));
    await t.enterText(find.byType(TextField).last, 'Projet terminé');
    await t.pump();
    await toucher(t, find.text('Clore').last);
    await settleReal(t);
    expect(args('deal_close')['p_reason'], 'Projet terminé');
    expect(find.byKey(const Key('deal-input')), findsNothing);
    await fermer(t);
  });

  for (final taille in const [Size(390, 2200), Size(820, 2200), Size(1536, 2200)]) {
    testWidgets('page publique investisseur ${taille.width.toInt()}', (t) async {
      srv.rpc['investor_public'] = (_) => {
            'status': 'approved', 'verified': true, 'kind': 'incubator', 'organisation': 'Incubateur Essai', 'title': 'Responsable', 'bio': 'Nous accompagnons des prototypes étudiants.',
            'support_types': ['incubation'], 'sectors': ['Énergie'], 'criteria': 'Un prototype fonctionnel.',
            'portfolio': [
              {'project': 'pr1', 'title': 'Four solaire', 'owner': 'Eve Essai', 'support': ['mentoring']},
            ],
          };
      await ouvrir(t, PublicProfileView(profile: investisseur, onMessage: () {}), taille: taille);
      expect(find.text('Profil investisseur'), findsOneWidget);
      expect(find.text('Un prototype fonctionnel.'), findsOneWidget);
      await toucher(t, find.byKey(const Key('profile-tab-portefeuille'), skipOffstage: false));
      expect(find.text('Four solaire'), findsOneWidget);
      expect(t.takeException(), isNull);
      await fermer(t);
    });
  }

  testWidgets('validation par l’administration : confirmation avant envoi', (t) async {
    srv.rpc['investor_review_list'] = (_) => [
          {'user_id': 'u9', 'name': 'Ines Essai', 'status': 'pending', 'kind': 'individual', 'organisation': '', 'title': '', 'bio': 'Présentation', 'criteria': ''},
        ];
    srv.rpc['investor_review'] = (_) => {'status': 'approved'};
    await ouvrir(t, const InvestorReviewScreen());
    await toucher(t, find.byKey(const Key('investor-approve-u9')));
    expect(appele('investor_review'), isFalse);
    await toucher(t, find.text('Valider').last);
    expect(args('investor_review')['p_decision'], 'approve');
    await fermer(t);
  });
}
