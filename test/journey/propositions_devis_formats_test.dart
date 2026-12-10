import 'package:boutik_ecole/figma/g/g_93.dart';
import 'package:boutik_ecole/figma/g/g_95.dart';
import 'package:boutik_ecole/figma/gen.dart';
import 'package:boutik_ecole/figma/live/auth.dart';
import 'package:boutik_ecole/figma/live/backend.dart';
import 'package:boutik_ecole/figma/live/console.dart';
import 'package:boutik_ecole/figma/live/entreprise.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../helpers/render.dart';

class _Rows extends RpcRows {
  _Rows(super.fn, this.v);
  final List<Map<String, dynamic>>? v;
  @override
  List<Map<String, dynamic>>? build() => v;
}

const _long = 'Refonte complète de la boutique en ligne avec catalogue, suivi des commandes et formation de toute l’équipe';

void main() {
  setUpAll(loadAppFonts);
  setUp(() => GScreen.mockupFrame = false);
  tearDown(() {
    GScreen.mockupFrame = true;
    Backend.ready = false;
  });

  Future<void> monter(WidgetTester t, Widget ecran, double largeur, List<Override> overrides) async {
    Backend.ready = true;
    GAnim.enabled = false;
    t.view.physicalSize = Size(largeur, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(ProviderScope(overrides: overrides, child: MaterialApp(home: ecran)));
    await t.pumpAndSettle();
    ProviderScope.containerOf(t.element(find.byWidget(ecran))).read(authProvider.notifier).login(demoAccount);
    await t.pumpAndSettle();
  }

  for (final largeur in <double>[390, 620, 820, 1400]) {
    testWidgets('propositions reçues à $largeur px : lisibles, sans débordement', (t) async {
      await monter(t, const G_93(), largeur, [
        companyProposalsProvider.overrideWith(() => _Rows('company_proposals', [
              {'id': 'p1', 'author': 'Marie-Françoise Ngo Bassilekin', 'amount': 1250000, 'delay_days': 45, 'status': 'pending', 'mission': _long},
              {'id': 'p2', 'author': 'Paul', 'amount': 80000, 'delay_days': 7, 'status': 'accepted', 'mission': 'Logo'},
            ])),
      ]);
      expect(t.takeException(), isNull);
      expect(find.text('Marie-Françoise Ngo Bassilekin'), findsOneWidget);
    });

    testWidgets('devis à $largeur px : lisibles, sans débordement', (t) async {
      await monter(t, const G_95(), largeur, [
        quotesListProvider.overrideWith(() => _Rows('table:quote_requests', [
              {'id': 'q1', 'brief': _long, 'quote_amount': 1250000, 'quote_delay_days': 45, 'status': 'quoted'},
              {'id': 'q2', 'brief': 'Logo', 'quote_amount': null, 'status': 'requested'},
            ])),
      ]);
      expect(t.takeException(), isNull);
      expect(find.text(_long), findsOneWidget);
    });
  }
}
