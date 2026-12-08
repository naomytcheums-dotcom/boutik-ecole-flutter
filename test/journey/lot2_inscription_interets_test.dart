import 'package:boutik_ecole/figma/gsound.dart';
import 'package:boutik_ecole/figma/live/auth.dart';
import 'package:boutik_ecole/figma/live/backend.dart';
import 'package:boutik_ecole/figma/live/interests.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../helpers/fake_supabase.dart';

/// Lot 2 : les secteurs sont proposés à la création du compte (serveur d'essai).
void main() {
  late FakeSupabase srv;
  const compte = Account(name: 'Moi Test', phone: '', email: 'moi@example.test', password: '', role: 1, serverId: FakeSupabase.userId);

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

  Map<String, dynamic> vide({List<String> secteurs = const []}) => {'sectors': secteurs, 'fields': [], 'skills': [], 'interests': [], 'notify_matches': false};

  Future<void> ouvrir(WidgetTester t) async {
    t.view.physicalSize = const Size(390, 1600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final routeur = GoRouter(routes: [
      GoRoute(path: '/', builder: (context, _) => Scaffold(body: TextButton(onPressed: () => proposeInterestsAtSignup(context), child: const Text('suite')))),
      GoRoute(path: '/mes-interets', builder: (_, s) => InterestsScreen(welcome: s.uri.queryParameters['bienvenue'] == '1')),
    ]);
    await t.pumpWidget(ProviderScope(overrides: [initialAccountProvider.overrideWithValue(compte)], child: MaterialApp.router(routerConfig: routeur)));
    await settleReal(t);
    await t.tap(find.text('suite'));
    await settleReal(t);
    await settleReal(t);
  }

  Future<void> fermer(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 60));
  }

  testWidgets('aucun choix : l’étape s’ouvre, enregistre et revient au parcours', (t) async {
    srv.rpc['interests_get'] = (_) => vide();
    srv.rpc['interests_set'] = (_) => vide(secteurs: ['BTP']);
    await ouvrir(t);
    expect(find.textContaining('Dernière étape'), findsOneWidget);
    await t.enterText(find.byKey(const Key('terms-sectors')), 'BTP');
    await t.tap(find.byKey(const Key('terms-add-sectors')));
    await settleReal(t);
    await t.ensureVisible(find.text('Enregistrer'));
    await t.tap(find.text('Enregistrer'));
    await settleReal(t);
    await settleReal(t);
    expect((srv.calls.lastWhere((c) => c.name == 'interests_set').args as Map)['p']['sectors'], ['BTP']);
    expect(find.text('suite'), findsOneWidget);
    expect(find.textContaining('Dernière étape'), findsNothing);
    expect(t.takeException(), isNull);
    await fermer(t);
  });

  testWidgets('« Plus tard » laisse continuer ; déjà choisis ou serveur ancien : pas d’étape', (t) async {
    srv.rpc['interests_get'] = (_) => vide();
    await ouvrir(t);
    await t.ensureVisible(find.text('Plus tard'));
    await t.tap(find.text('Plus tard'));
    await settleReal(t);
    expect(find.text('suite'), findsOneWidget);
    await fermer(t);

    srv.rpc['interests_get'] = (_) => vide(secteurs: ['Santé']);
    await ouvrir(t);
    expect(find.textContaining('Dernière étape'), findsNothing);
    await fermer(t);

    srv.failRpc.add('interests_get');
    await ouvrir(t);
    expect(find.textContaining('Dernière étape'), findsNothing);
    expect(t.takeException(), isNull);
    await fermer(t);
  });
}
