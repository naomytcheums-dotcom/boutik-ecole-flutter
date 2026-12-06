import 'package:boutik_ecole/app.dart';
import 'package:boutik_ecole/figma/gen.dart';
import 'package:boutik_ecole/figma/gsound.dart';
import 'package:boutik_ecole/figma/live/auth.dart';
import 'package:boutik_ecole/figma/live/org_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/render.dart';

/// H14b : sur tablette, un écran qui reçoit le menu commun ne dessine pas en plus son propre menu du bas.
void main() {
  setUpAll(loadAppFonts);
  setUp(() {
    GScreen.mockupFrame = false;
    GAnim.enabled = false;
  });
  tearDown(() => GScreen.mockupFrame = true);

  for (final id in ['03', '10', '179', '261']) {
    testWidgets('tablette 768 : un seul menu du bas sur /s/$id', (t) async {
      t.view.physicalSize = const Size(768, 1024);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(ProviderScope(overrides: [initialAccountProvider.overrideWithValue(seedAccounts.first)], child: BoutikEcoleApp(initialLocation: '/s/$id')));
      for (var i = 0; i < 4; i++) {
        await t.pump(const Duration(milliseconds: 300));
      }
      expect(find.byKey(const ValueKey('menu-bas-commun')), findsOneWidget);
      expect(find.byKey(gMenuKey), findsNothing);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 60));
    });

    testWidgets('tablette 768, équipe : le menu du tableau de bord remplace celui du bas sur /s/$id', (t) async {
      t.view.physicalSize = const Size(768, 1024);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(ProviderScope(overrides: [initialAccountProvider.overrideWithValue(seedAccounts.last)], child: BoutikEcoleApp(initialLocation: '/s/$id')));
      for (var i = 0; i < 4; i++) {
        await t.pump(const Duration(milliseconds: 300));
      }
      expect(find.byType(OrgMenu), findsOneWidget);
      expect(find.byKey(const ValueKey('menu-bas-commun')), findsNothing);
      expect(find.byKey(gMenuKey), findsNothing);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 60));
    });
  }
}
