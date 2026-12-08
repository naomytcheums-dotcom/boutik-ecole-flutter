import 'package:boutik_ecole/figma/gsound.dart';
import 'package:boutik_ecole/figma/live/auth.dart';
import 'package:boutik_ecole/figma/live/backend.dart';
import 'package:boutik_ecole/figma/live/etablissements.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../helpers/fake_supabase.dart';

/// Établissements, mise en relation et passeport d'activité (serveur d'essai), au téléphone, à la tablette et à l'ordinateur.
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

  Future<void> ouvrir(WidgetTester t, String chemin, double largeur) async {
    t.view.physicalSize = Size(largeur, 1800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final routeur = GoRouter(initialLocation: chemin, routes: [
      GoRoute(path: '/etablissements', builder: (_, _) => const InstitutionsScreen()),
      GoRoute(path: '/etablissement/:id', builder: (_, s) => InstitutionScreen(id: s.pathParameters['id']!)),
      GoRoute(path: '/suggestions', builder: (_, _) => const SuggestionsScreen()),
      GoRoute(path: '/passeport-activite/:id', builder: (_, s) => ActorRecordScreen(userId: s.pathParameters['id']!)),
      GoRoute(path: '/projet/:id', builder: (_, s) => Scaffold(body: Text('projet ${s.pathParameters['id']}'))),
    ]);
    await t.pumpWidget(ProviderScope(overrides: [initialAccountProvider.overrideWithValue(compte)], child: MaterialApp.router(routerConfig: routeur)));
    await settleReal(t);
    await settleReal(t);
  }

  Future<void> fermer(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 60));
  }

  Map<String, dynamic> page({bool editer = false, String presentation = ''}) => {
        'id': 'e1', 'name': 'Institut Essai', 'short_name': 'IE', 'city': 'Douala', 'presentation': presentation, 'website': '', 'can_edit': editer,
        'departments': ['Génie civil'], 'programs': ['Bâtiment'], 'posts': [{'id': 'o1', 'title': 'Journée portes ouvertes', 'author': 'u2'}], 'students': 3, 'teachers': [], 'projects': [{'id': 'p1', 'title': 'Pont léger'}], 'events': [], 'announcements': [], 'partners': [],
      };

  for (final largeur in [390.0, 820.0, 1536.0]) {
    testWidgets('annuaire puis page d’un établissement ($largeur)', (t) async {
      srv.rpc['institutions_directory'] = (_) => [{'id': 'e1', 'name': 'Institut Essai', 'city': 'Douala'}];
      srv.rpc['institution_public'] = (_) => page();
      await ouvrir(t, '/etablissements', largeur);
      await t.tap(find.text('Institut Essai'));
      await settleReal(t);
      await settleReal(t);
      expect(find.text('Génie civil'), findsOneWidget);
      expect(find.text('Bâtiment'), findsOneWidget);
      expect(find.text('Journée portes ouvertes'), findsOneWidget);
      expect(find.textContaining('pas encore rédigé'), findsOneWidget);
      // une rubrique vide ne s'affiche pas, et un visiteur ne peut rien modifier
      expect(find.text('Partenaires'), findsNothing);
      expect(find.text('Modifier la page'), findsNothing);
      await t.tap(find.text('Pont léger'));
      await settleReal(t);
      expect(find.text('projet p1'), findsOneWidget);
      expect(t.takeException(), isNull);
      await fermer(t);
    });
  }

  testWidgets('la direction présente son établissement ; le refus du serveur est montré', (t) async {
    var texte = '';
    srv.rpc['institution_public'] = (_) => page(editer: true, presentation: texte);
    srv.rpc['institution_page_save'] = (a) {
      texte = '${(a as Map)['p_presentation']}';
      return null;
    };
    await ouvrir(t, '/etablissement/e1', 390);
    await t.tap(find.text('Modifier la page'));
    await settleReal(t);
    await t.enterText(find.byKey(const Key('institution-presentation')), 'École d’ingénieurs.');
    srv.failRpc.add('institution_page_save');
    await t.tap(find.text('Enregistrer'));
    await settleReal(t);
    expect(find.text('Présenter l’établissement'), findsOneWidget);
    srv.failRpc.clear();
    await t.tap(find.text('Enregistrer'));
    await settleReal(t);
    await settleReal(t);
    expect(find.text('École d’ingénieurs.'), findsOneWidget);
    expect(find.text('Présenter l’établissement'), findsNothing);
    expect(t.takeException(), isNull);
    await fermer(t);
  });

  testWidgets('suggestions : les points communs sont écrits ; sans intérêts, on explique quoi faire', (t) async {
    srv.rpc['suggestions'] = (_) => {
          'has_terms': true, 'talents': [], 'organisations': [], 'teachers': [],
          'projects': [{'id': 'p1', 'title': 'Pont léger', 'subtitle': 'BTP', 'reasons': ['BTP']}],
        };
    await ouvrir(t, '/suggestions', 390);
    expect(find.text('En commun : BTP'), findsOneWidget);
    expect(find.text('Talents'), findsNothing);
    await fermer(t);

    srv.rpc['suggestions'] = (_) => {'has_terms': false, 'talents': [], 'organisations': [], 'projects': [], 'teachers': []};
    await ouvrir(t, '/suggestions', 1536);
    expect(find.textContaining('Indiquez vos centres'), findsOneWidget);
    expect(find.text('Mes centres d’intérêt'), findsOneWidget);
    expect(t.takeException(), isNull);
    await fermer(t);
  });

  testWidgets('passeport : chaque rubrique dit d’où vient l’information ; vide, il le dit', (t) async {
    srv.rpc['actor_record'] = (_) => [
          {'title': 'Co-organisations', 'origin': 'Invitations acceptées', 'items': [{'label': 'Forum métiers', 'at': '2026-11-02T10:00:00Z'}]},
        ];
    await ouvrir(t, '/passeport-activite/u1', 820);
    expect(find.text('Invitations acceptées'), findsOneWidget);
    expect(find.textContaining('Forum métiers — 02/11/2026'), findsOneWidget);
    await fermer(t);

    srv.rpc['actor_record'] = (_) => [];
    await ouvrir(t, '/passeport-activite/u1', 390);
    expect(find.textContaining('Rien d’enregistré'), findsOneWidget);
    expect(t.takeException(), isNull);
    await fermer(t);
  });
}
