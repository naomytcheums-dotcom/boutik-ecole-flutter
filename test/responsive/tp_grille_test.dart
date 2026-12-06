import 'package:boutik_ecole/figma/live/tp_ui.dart' show tpGrid;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Les cartes se répartissent sur 1, 2 puis 3 colonnes selon la largeur (disposition seule, sans données réelles).
void main() {
  for (final (largeur, colonnes) in [(390.0, 1), (700.0, 2), (1100.0, 3)]) {
    testWidgets('grille de cartes à $largeur px : $colonnes colonne(s)', (t) async {
      t.view.physicalSize = Size(largeur, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(MaterialApp(home: Scaffold(body: SingleChildScrollView(child: tpGrid([for (var i = 0; i < 6; i++) Container(key: ValueKey('c$i'), height: 50, color: Colors.blue)])))));
      final lefts = {for (var i = 0; i < 6; i++) t.getTopLeft(find.byKey(ValueKey('c$i'))).dx};
      expect(lefts.length, colonnes);
    });
  }
}
