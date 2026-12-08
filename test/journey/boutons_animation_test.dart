import 'package:boutik_ecole/figma/gsound.dart';
import 'package:boutik_ecole/figma/live/marche/marche_widgets.dart' show mButton;
import 'package:boutik_ecole/figma/live/tp_ui.dart' show TpButton;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Retour R28 : même vie sur les boutons que sur « Commencer », sans surcharger ni forcer ceux qui limitent les animations.
void main() {
  setUp(() {
    GAnim.enabled = true;
    GVie.respiration = true;
  });
  tearDown(() => GVie.respiration = false);

  Widget page(Widget bouton, {bool calme = false}) => MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(size: const Size(390, 800), disableAnimations: calme),
          child: Scaffold(body: Center(child: bouton)),
        ),
      );

  Finder respiration() => find.byKey(const ValueKey('respiration'));

  testWidgets('le bouton principal respire et répond à l’appui, une seule fois', (t) async {
    var appuis = 0;
    for (final bouton in [mButton('Publier', () => appuis++), TpButton('Publier', () => appuis++)]) {
      await t.pumpWidget(page(bouton));
      expect(respiration(), findsOneWidget);
      await t.tap(find.text('Publier'));
      await t.pump(const Duration(milliseconds: 200));
      await t.pumpWidget(const SizedBox());
    }
    expect(appuis, 2);
  });

  testWidgets('un bouton secondaire, un bouton inactif ou la réduction des animations : pas de respiration', (t) async {
    for (final w in [page(mButton('Annuler', () {}, dark: false)), page(mButton('Publier', null)), page(const TpButton('Publier', null)), page(mButton('Publier', () {}), calme: true)]) {
      await t.pumpWidget(w);
      expect(respiration(), findsNothing);
      await t.pumpWidget(const SizedBox());
    }
  });
}
