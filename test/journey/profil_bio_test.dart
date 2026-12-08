import 'package:boutik_ecole/figma/live/auth.dart';
import 'package:boutik_ecole/figma/gen.dart' show GScreen;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Retour R30 : une présentation longue tient sur deux lignes et se lit en entier au toucher.
void main() {
  testWidgets('bio longue : coupée sur la page, entière dans la fenêtre', (t) async {
    final long = List.filled(12, 'Je fabrique des meubles et des objets en bois.').join(' ');
    final compte = Account(name: 'Awa', phone: '', email: 'awa@example.test', password: '', role: 1, bio: long);
    await t.pumpWidget(ProviderScope(
      overrides: [initialAccountProvider.overrideWithValue(compte)],
      child: MaterialApp(home: Scaffold(body: GScreen(w: 390, h: 844, children: [profileBio(470)]))),
    ));
    await t.pump(const Duration(seconds: 1));
    final texte = t.widget<Text>(find.byWidgetPredicate((w) => w is Text && w.maxLines == 2));
    expect(texte.overflow, TextOverflow.ellipsis);
    await t.tap(find.byWidgetPredicate((w) => w is Text && w.maxLines == 2), warnIfMissed: false);
    await t.pumpAndSettle();
    expect(find.text('Fermer'), findsOneWidget);
  });
}
