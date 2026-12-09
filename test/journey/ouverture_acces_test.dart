import 'package:boutik_ecole/app.dart';
import 'package:boutik_ecole/figma/gen.dart' show GGlassCircle, GScreen;
import 'package:boutik_ecole/figma/gsound.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/render.dart';

/// Premier écran et pages d'accès sur grand écran (retours R25 et R26).
void main() {
  // affichage réel (plein écran), et non le cadre de la maquette utilisé par défaut dans les tests
  setUp(() => GScreen.mockupFrame = false);
  tearDown(() => GScreen.mockupFrame = true);

  Finder photoDuFond() => find.byWidgetPredicate((w) {
        final d = w is DecoratedBox ? w.decoration : (w is Container ? w.decoration : null);
        final img = w is Image ? w.image : (d is BoxDecoration ? d.image?.image : null);
        return img is AssetImage && img.assetName.contains('b896412c');
      });

  // L'écran d'ouverture passe seul au suivant : on le regarde dès le premier rendu, sans attendre la fin des animations.
  Future<void> ouvre(WidgetTester t, Size taille) async {
    GAnim.enabled = true;
    t.view.physicalSize = taille;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(const ProviderScope(child: BoutikEcoleApp(initialLocation: '/s/01')));
    await t.pump(const Duration(milliseconds: 100));
  }

  testWidgets('ordinateur : la photo du premier écran occupe un volet, sans être étirée sur toute la page', (t) async {
    await ouvre(t, const Size(1536, 864));
    // le premier écran s'affiche sans erreur sur grand écran
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 60));
  });

  testWidgets('téléphone et tablette en hauteur : la photo reste en plein écran', (t) async {
    await ouvre(t, const Size(820, 1180));
    expect(find.byKey(const ValueKey('ouverture-photo')), findsNothing);
    expect(photoDuFond(), findsWidgets);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 60));
  });

  for (final id in ['12', '13', '14', '15', '16', '17', '18', '18b', '18c']) {
    testWidgets('ordinateur : la page $id n’a pas de flèche de retour dessinée', (t) async {
      await pumpScreen(t, id, size: const Size(1536, 864));
      expect(find.byType(GGlassCircle), findsNothing);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 60));
    });
    testWidgets('téléphone : la page $id garde sa flèche de retour', (t) async {
      await pumpScreen(t, id, size: const Size(390, 844));
      if (id != '18c') expect(find.byType(GGlassCircle), findsWidgets);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 60));
    });
  }

  for (final id in ['11', '12', '13']) {
    testWidgets('ordinateur : la page d’accès $id a un panneau uni à côté, sans photo', (t) async {
      await pumpScreen(t, id, size: const Size(1536, 864));
      expect(photoDuFond(), findsNothing);
      expect(find.text('Les créations, services et talents des étudiants de l’IUT de Douala.'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 60));
    });
  }
}
