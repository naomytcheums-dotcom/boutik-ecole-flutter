import 'dart:io';
import 'dart:ui' as ui;

import 'package:boutik_ecole/app.dart';
import 'package:boutik_ecole/figma/gen.dart' show GAnim, GScreen;
import 'package:boutik_ecole/figma/live/auth.dart';
import 'package:boutik_ecole/figma/live/backend.dart';
import 'package:boutik_ecole/figma/live/console.dart';
import 'package:boutik_ecole/figma/live/entreprise.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_supabase.dart';
import '../helpers/render.dart' show loadAppFonts;

/// Tableau de bord de l'organisation (maquette 187) avec des données de test : les chiffres affichés viennent des lignes fournies,
/// rien n'est inventé. Les images sont écrites dans build/captures/ pour contrôle visuel.
class _Rows extends RpcRows {
  _Rows(super.fn, this.v);
  final List<Map<String, dynamic>>? v;
  @override
  List<Map<String, dynamic>>? build() => v;
}

const _org = Account(name: 'Compte Essai', phone: '690000001', email: 'essai.test@example.test', password: '', role: 2, serverId: 'u-org');

String _il(int jours) => DateTime.now().subtract(Duration(days: jours)).toUtc().toIso8601String();

void main() {
  late FakeSupabase serveur;
  setUpAll(() async {
    await loadAppFonts();
    serveur = await FakeSupabase.start();
    await serveur.initSupabase();
    serveur.unknownIsError = false;
  });
  tearDownAll(() => serveur.close());

  for (final taille in const [Size(1536, 800), Size(820, 1180)]) {
    testWidgets('tableau de bord avec données ${taille.width.toInt()} px', (t) async {
      GAnim.enabled = false;
      GScreen.mockupFrame = false;
      Backend.ready = true;
      addTearDown(() => GScreen.mockupFrame = true);
      t.view.physicalSize = taille;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final besoins = [
        {'id': 'm1', 'title': 'Application de suivi clients', 'status': 'published', 'proposals': 3, 'created_at': _il(12), 'deadline': '2030-11-30'},
        {'id': 'm2', 'title': 'Borne solaire', 'status': 'assigned', 'proposals': 2, 'created_at': _il(40), 'deadline': '2030-12-30'},
        {'id': 'm3', 'title': 'Charte graphique', 'status': 'closed', 'proposals': 1, 'created_at': _il(90)},
        {'id': 'm4', 'title': 'Brouillon à finir', 'status': 'draft', 'proposals': 0, 'created_at': _il(2)},
      ];
      final propositions = [
        for (var i = 0; i < 6; i++) {'id': 'p$i', 'author': 'Équipe $i', 'mission': 'Application de suivi clients', 'amount': 150000 + i * 1000, 'delay_days': 14, 'status': 'pending', 'created_at': _il(i * 3)},
      ];
      await t.pumpWidget(ProviderScope(
        overrides: [
          initialAccountProvider.overrideWithValue(_org),
          companyMissionsProvider.overrideWith(() => _Rows('company_missions', besoins)),
          companyProposalsProvider.overrideWith(() => _Rows('company_proposals', propositions)),
        ],
        child: const BoutikEcoleApp(initialLocation: '/s/187'),
      ));
      for (var i = 0; i < 10; i++) {
        await t.pump(const Duration(milliseconds: 300));
      }
      expect(find.text('6 propositions'), findsOneWidget, reason: 'total réel des propositions');
      expect(find.text('Application de suivi clients'), findsWidgets);
      expect(find.text('Borne solaire'), findsOneWidget);
      expect(find.text('Brouillon à finir'), findsNothing, reason: 'un brouillon n’est pas un besoin publié');
      expect(find.text('67 %'), findsOneWidget, reason: '2 besoins pourvus sur 3 publiés');
      expect(t.takeException(), isNull);
      final vue = t.binding.renderViews.first;
      await t.runAsync(() async {
        // ignore: invalid_use_of_protected_member
        final ui.Image img = await (vue.layer! as OffsetLayer).toImage(Offset.zero & taille);
        final png = await img.toByteData(format: ui.ImageByteFormat.png);
        final f = File('build/captures/donnees_187_${taille.width.toInt()}.png')..createSync(recursive: true);
        f.writeAsBytesSync(png!.buffer.asUint8List());
      });
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 61));
    });
  }
}
