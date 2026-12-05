import 'package:boutik_ecole/figma/live/responsive.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

/// La console de l'organisation s'ouvre par-dessus l'accueil : la barre latérale doit suivre l'écran du dessus
/// (sinon la console s'affichait avec deux menus côte à côte sur ordinateur).
void main() {
  testWidgets('la barre latérale suit l’écran ouvert par-dessus un autre', (t) async {
    final router = GoRouter(initialLocation: '/s/03', routes: [
      for (final p in ['/s/03', '/s/187', '/s/95']) GoRoute(path: p, builder: (_, _) => const SizedBox()),
    ]);
    addTearDown(router.dispose);
    await t.pumpWidget(MaterialApp.router(routerConfig: router));
    expect(topPath(router), '/s/03');

    router.push('/s/187');
    await t.pumpAndSettle();
    expect(topPath(router), '/s/187');
    expect(sidebarFor(topPath(router)), isFalse, reason: 'la console web a déjà son menu');

    router.pop();
    await t.pumpAndSettle();
    expect(topPath(router), '/s/03');

    router.go('/s/95');
    await t.pumpAndSettle();
    expect(topPath(router), '/s/95');
    expect(sidebarFor(topPath(router)), isTrue);
  });
}
