import 'dart:io';

import 'package:boutik_ecole/app.dart';
import 'package:boutik_ecole/figma/gen.dart';
import 'package:boutik_ecole/figma/live/access.dart';
import 'package:boutik_ecole/figma/live/account_menu.dart';
import 'package:boutik_ecole/figma/live/auth.dart';
import 'package:boutik_ecole/core/router/paths.dart' show screenPath;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../helpers/render.dart';

/// Pages du menu volontairement sans icône « Tous les menus » : présentation, plein écran, consoles d'administration,
/// et écrans dont l'en-tête porte déjà une autre action à cet endroit (ou n'a pas le rond de retour commun).
const _sansMenu = {'/s/02', '/s/245', '/s/178', '/s/176', '/s/26', '/s/73', '/s/P5', '/s/L1', '/s/300', '/s/265', '/s/280', '/s/264', '/s/139', '/s/284', '/s/305', '/comptes-test'};

bool _has(Finder f) => f.evaluate().isNotEmpty;

void main() {
  setUpAll(loadAppFonts);
  final comptes = <String, Account>{
    for (final a in seedAccounts)
      if (!a.suspended) roleKey(a): a,
    'client': const Account(name: 'Client Essai', phone: '677000099', email: 'client@example.test', password: 'Boutik2026'),
  };
  // Destinations du menu « 3 points » : écrans (par identifiant) et pages ouvertes par une route.
  final src = File('lib/figma/live/account_menu.dart').readAsStringSync();
  final routeOf = <String, String>{
    for (final m in RegExp(r"Future<void> (_\w+)\(BuildContext context, WidgetRef ref\) async => GoRouter\.of\(context\)\.push\('([^']+)'\);").allMatches(src)) m[1]!: m[2]!,
  };
  final cibles = <String, (String, Set<String>)>{};
  for (final role in comptes.keys) {
    for (final (label, screen) in accountMenuEntries(role)) {
      String? chemin = screen == null ? null : screenPath(screen.replaceAll('_', '-'));
      if (chemin == null) {
        final m = RegExp("_Entry\\('${RegExp.escape(label)}', action: (_\\w+)").firstMatch(src);
        chemin = m == null ? null : routeOf[m[1]];
      }
      if (chemin == null) continue;
      cibles.putIfAbsent(chemin, () => (label, <String>{})).$2.add(role);
    }
  }
  for (final e in cibles.entries) {
    testWidgets('menu à trois points, ${e.value.$1} (${e.key})', (t) async {
      GAnim.enabled = false;
      GScreen.mockupFrame = false;
      addTearDown(() => GScreen.mockupFrame = true);
      t.view.physicalSize = const Size(390, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final role = e.value.$2.first;
      await t.pumpWidget(ProviderScope(
        overrides: [initialAccountProvider.overrideWithValue(comptes[role])],
        child: BoutikEcoleApp(initialLocation: screenPath('03')),
      ));
      await t.pump(const Duration(seconds: 1));
      GoRouter.of(t.element(find.byType(Navigator).last)).push(e.key);
      for (var i = 0; i < 6; i++) {
        await t.pump(const Duration(milliseconds: 500));
      }
      expect(t.takeException(), isNull);
      final menu = _has(find.byIcon(Icons.menu_rounded)) || _has(find.byIcon(Icons.menu)) || _has(find.byKey(gMenuKey)) || _has(find.byKey(const ValueKey('menu-bas-commun'))) || _has(find.byIcon(Icons.more_vert)) || _has(find.byIcon(Icons.more_horiz)) || _has(find.byIcon(Icons.more_vert_rounded)) || _has(find.byIcon(Icons.more_horiz_rounded)) || _has(find.bySemanticsLabel(RegExp('menu', caseSensitive: false)));
      if (!_sansMenu.contains(e.key)) expect(menu, isTrue, reason: 'aucun accès au menu sur ${e.key}');
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 30));
    });
  }

  // Consoles (toiles larges) affichées sur téléphone : le bouton « trois points » de la barre ouvre le menu commun, déconnexion comprise.
  for (final id in ['108', '127', '139', 'D1']) {
    testWidgets('console $id sur téléphone : menu « trois points » commun dans la barre', (t) async {
      GAnim.enabled = false;
      GScreen.mockupFrame = false;
      addTearDown(() => GScreen.mockupFrame = true);
      t.view.physicalSize = const Size(390, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(ProviderScope(overrides: [initialAccountProvider.overrideWithValue(comptes['admin'])], child: BoutikEcoleApp(initialLocation: screenPath(id))));
      await t.pump(const Duration(seconds: 1));
      final bouton = find.byIcon(Icons.more_vert_rounded);
      expect(bouton, findsOneWidget);
      await t.tap(bouton);
      await t.pump(const Duration(seconds: 1));
      expect(find.textContaining('Mon compte · '), findsOneWidget);
      await t.scrollUntilVisible(find.text('Se déconnecter'), 250, scrollable: find.byType(Scrollable).last);
      expect(find.text('Se déconnecter'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 30));
    });
  }
}
