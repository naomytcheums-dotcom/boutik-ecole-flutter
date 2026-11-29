import 'package:boutik_ecole/figma/live/skills_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('suggestions : début de mot d’abord, sans accents, déjà choisies écartées', () {
    expect(skillMatches('compta', skillSuggestions, const []), contains('Comptabilité'));
    expect(skillMatches('py', skillSuggestions, const []).first, 'Python');
    expect(skillMatches('py', skillSuggestions, const ['Python']), isNot(contains('Python')));
    expect(skillMatches('', skillSuggestions, const []), isEmpty);
  });

  testWidgets('plusieurs compétences : chaque choix devient une étiquette et le texte garde les virgules', (t) async {
    final c = TextEditingController(text: 'Design graphique');
    await t.pumpWidget(MaterialApp(home: Scaffold(body: SingleChildScrollView(child: SkillsField(controller: c)))));
    await t.enterText(find.byType(TextField), 'flut');
    await t.pump();
    await t.tap(find.text('Flutter'));
    await t.pump();
    expect(find.byType(InputChip), findsNWidgets(2));
    expect(c.text, 'Design graphique, Flutter');
    await t.enterText(find.byType(TextField), 'Apiculture');
    await t.pump();
    expect(c.text, 'Design graphique, Flutter, Apiculture', reason: 'une saisie non validée n’est pas perdue à l’enregistrement');
  });
}
