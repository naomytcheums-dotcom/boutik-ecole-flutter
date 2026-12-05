import 'package:boutik_ecole/figma/g/g_11.dart';
import 'package:boutik_ecole/figma/g/g_261.dart';
import 'package:boutik_ecole/figma/g/g_99.dart';
import 'package:boutik_ecole/figma/gen.dart';
import 'package:boutik_ecole/figma/live/auth.dart';
import 'package:boutik_ecole/figma/live/backend.dart';
import 'package:boutik_ecole/figma/live/tp_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../helpers/render.dart';

const _logoBe = 'assets/figma/img/2e8548b8fa2eb7935169a49b6595e1aa760c7c62.png';
const _kela = 'assets/figma/img/2b51b5d6469cca917952ac344a2ddf9cc1440830.png';

Finder _asset(String path) => find.byWidgetPredicate((w) => w is Image && w.image is AssetImage && (w.image as AssetImage).assetName == path);

void main() {
  setUpAll(loadAppFonts);
  setUp(() {
    GScreen.mockupFrame = false;
    GAnim.enabled = false;
  });
  tearDown(() => GScreen.mockupFrame = true);

  testWidgets('barre latérale PC : vrai logo BE et icône Kéla orange d’origine', (t) async {
    await pumpScreen(t, '03', size: const Size(1280, 900));
    expect(_asset(_logoBe), findsWidgets);
    expect(_asset(_kela), findsWidgets);
    expect(find.byIcon(Icons.assistant_outlined), findsNothing);
  });

  testWidgets('connexion : le champ mot de passe a la taille du champ e-mail', (t) async {
    t.view.physicalSize = const Size(390, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(const ProviderScope(child: MaterialApp(home: G_11())));
    await t.pump();
    final champs = t.widgetList<GField>(find.byType(GField)).toList();
    final mail = champs.firstWhere((f) => !f.obscure), mdp = champs.firstWhere((f) => f.obscure);
    expect((mdp.size, mdp.weight, mdp.hintColor), (mail.size, mail.weight, mail.hintColor));
  });

  testWidgets('page « réelle » : flèche retour et icône menu présentes dès l’ouverture', (t) async {
    await t.pumpWidget(const ProviderScope(child: MaterialApp(home: TpPage(title: 'Essai', children: []))));
    expect(find.byIcon(Icons.arrow_back), findsOneWidget);
    expect(find.byIcon(Icons.menu_rounded), findsOneWidget);
  });

  testWidgets('Mon espace connecté : « Mes commandes et leur suivi » ouvre la liste des commandes', (t) async {
    Backend.ready = true;
    addTearDown(() => Backend.ready = false);
    t.view.physicalSize = const Size(390, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final router = GoRouter(routes: [
      GoRoute(path: '/', builder: (_, _) => const G_261()),
      GoRoute(path: '/s/45', builder: (_, _) => const Scaffold(body: Text('LISTE-45'))),
    ]);
    await t.pumpWidget(ProviderScope(child: MaterialApp.router(routerConfig: router)));
    await t.pump();
    ProviderScope.containerOf(t.element(find.byType(G_261))).read(authProvider.notifier).login(demoAccount);
    await t.pumpAndSettle();
    await t.tap(find.text('Mes commandes et leur suivi'));
    await t.pumpAndSettle();
    expect(find.text('LISTE-45'), findsOneWidget);
  });

  testWidgets('Historique (99) et Mon espace (261) : une flèche retour fonctionnelle, pas de flèche en double', (t) async {
    t.view.physicalSize = const Size(390, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(const ProviderScope(child: MaterialApp(home: G_99())));
    await t.pump();
    expect(find.byType(GGlassCircle), findsOneWidget);
    await t.pumpWidget(const ProviderScope(child: MaterialApp(home: G_261())));
    await t.pump();
    expect(find.byType(GGlassCircle), findsOneWidget);
    expect(find.byType(GlassBack), findsNothing);
  });
}
