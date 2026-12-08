import 'package:boutik_ecole/figma/gsound.dart';
import 'package:boutik_ecole/figma/live/auth.dart';
import 'package:boutik_ecole/figma/live/backend.dart';
import 'package:boutik_ecole/figma/live/interests.dart';
import 'package:boutik_ecole/figma/live/profile_public.dart';
import 'package:boutik_ecole/figma/live/social_profile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_supabase.dart';

/// Lot 2 : une seule page publique à rubriques, centres d'intérêt, public visé.
void main() {
  late FakeSupabase srv;
  const compte = Account(name: 'Moi Test', phone: '', email: 'moi@example.test', password: '', role: 1, serverId: FakeSupabase.userId);
  const autre = SocialProfile(id: '22222222-2222-4222-8222-222222222222', name: 'Awa Essai', role: 'student', city: 'Douala', institution: 'IUT de Douala', department: 'Génie civil', bio: 'Maquettes de ponts.', skills: 'AutoCAD', avatarUrl: '', certified: false, postsCount: 1, followersCount: 4, followingCount: 2, rating: 0, ratingCount: 0);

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

  Future<void> ouvrir(WidgetTester t, Widget page, {Size taille = const Size(390, 1800)}) async {
    t.view.physicalSize = taille;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(ProviderScope(overrides: [initialAccountProvider.overrideWithValue(compte)], child: MaterialApp(home: page)));
    await settleReal(t);
  }

  Future<void> fermer(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 60));
  }

  for (final taille in const [Size(390, 1800), Size(820, 1800), Size(1536, 1800)]) {
    testWidgets('page publique ${taille.width.toInt()} : actions, rubriques et visite', (t) async {
      srv.rpc['creator_profile_tabs'] = (_) => {'tabs': {'publications': 1, 'projets': 0, 'produits': 0, 'lives': 0, 'clips': 0, 'reposts': 0}};
      srv.rpc['creator_tab_items'] = (_) => {'tab': 'publications', 'items': [{'id': 'p1', 'title': 'Maquette de pont', 'at': '2026-12-01T10:00:00Z', 'pinned': false}], 'next': null};
      var ecrit = 0;
      await ouvrir(t, PublicProfileView(profile: autre, onMessage: () => ecrit++), taille: taille);
      expect(find.text('Awa Essai'), findsOneWidget);
      expect(find.byKey(const Key('social-follow')), findsOneWidget);
      expect(find.byKey(const Key('social-block')), findsOneWidget);
      expect(find.text('Maquettes de ponts.'), findsOneWidget);
      await t.tap(find.text('Écrire'));
      expect(ecrit, 1);
      await t.tap(find.byKey(const Key('profile-tab-publications')));
      await settleReal(t);
      expect(find.text('Maquette de pont'), findsOneWidget);
      expect(srv.calls.any((c) => c.name == 'profile_visit_record'), isTrue);
      expect(t.takeException(), isNull);
      await fermer(t);
    });
  }

  testWidgets('mon propre aperçu : ni abonnement, ni message, ni blocage', (t) async {
    const moi = SocialProfile(id: FakeSupabase.userId, name: 'Moi Test', role: 'student', city: '', institution: '', department: '', bio: '', skills: '', avatarUrl: '', certified: false, postsCount: 0, followersCount: 0, followingCount: 0, rating: 0, ratingCount: 0);
    await ouvrir(t, PublicProfileView(profile: moi, onMessage: () {}));
    expect(find.byKey(const Key('social-follow')), findsNothing);
    expect(find.byKey(const Key('social-message')), findsNothing);
    expect(find.byKey(const Key('social-block')), findsNothing);
    await fermer(t);
  });

  testWidgets('rubrique vide : elle le dit, sans rien inventer', (t) async {
    srv.rpc['creator_tab_items'] = (_) => {'tab': 'publications', 'items': [], 'next': null};
    await ouvrir(t, PublicProfileView(profile: autre, onMessage: () {}));
    await t.tap(find.byKey(const Key('profile-tab-publications')));
    await settleReal(t);
    expect(find.text('Aucune publication pour le moment.'), findsOneWidget);
    await fermer(t);
  });

  testWidgets('centres d’intérêt : lecture, ajout sans doublon, enregistrement', (t) async {
    srv.rpc['interests_get'] = (_) => {'sectors': [], 'fields': ['Génie civil'], 'skills': [], 'interests': [], 'notify_matches': false};
    srv.rpc['interests_set'] = (_) => {};
    await ouvrir(t, const InterestsScreen());
    expect(find.text('Génie civil'), findsOneWidget);
    await t.enterText(find.byKey(const Key('terms-skills')), 'AutoCAD, autocad, Revit');
    await t.tap(find.byKey(const Key('terms-add-skills')));
    await t.pump();
    await t.tap(find.byKey(const Key('interests-notify')));
    await t.pump();
    await t.tap(find.text('Enregistrer'));
    await settleReal(t);
    final p = srv.calls.firstWhere((c) => c.name == 'interests_set').args['p'] as Map;
    expect(p['skills'], ['AutoCAD', 'Revit']);
    expect(p['fields'], ['Génie civil']);
    expect(p['notify_matches'], true);
    await t.pump(const Duration(seconds: 5));
    await fermer(t);
  });

  testWidgets('public visé : choix validé et résumé lisible', (t) async {
    Map<String, List<String>>? choisi;
    await ouvrir(t, Builder(builder: (context) => Scaffold(body: TextButton(onPressed: () async => choisi = await askPostAudience(context, null), child: const Text('ouvrir')))));
    await t.tap(find.text('ouvrir'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('audience-company')));
    await t.enterText(find.byKey(const Key('terms-fields')), 'Génie civil');
    await t.tap(find.byKey(const Key('terms-add-fields')));
    await t.pump();
    await t.tap(find.byKey(const Key('audience-ok')));
    await t.pumpAndSettle();
    expect(audienceIsEmpty(choisi), isFalse);
    expect(audienceSummary(choisi!), 'Entreprises, Génie civil');
    await fermer(t);
  });
}
