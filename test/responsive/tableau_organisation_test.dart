import 'package:boutik_ecole/app.dart';
import 'package:boutik_ecole/figma/gen.dart' show GAnim, GScreen;
import 'package:boutik_ecole/figma/live/auth.dart';
import 'package:boutik_ecole/figma/live/backend.dart';
import 'package:boutik_ecole/figma/live/org_shell.dart';
import 'package:boutik_ecole/figma/live/responsive.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_supabase.dart';
import '../helpers/render.dart' show loadAppFonts;

/// Espace organisation sur tablette et ordinateur : le tableau de bord de la maquette 187 est la seule structure ;
/// chaque entrée de son menu ouvre la rubrique dans sa zone de travail, sans second menu.
const _org = Account(name: 'Compte Essai', phone: '690000001', email: 'essai.test@example.test', password: '', role: 2, serverId: 'u-org');
const _etudiant = Account(name: 'Compte Essai', phone: '690000002', email: 'etu.test@example.test', password: '', role: 1, serverId: 'u-etu');

const _rubriques = ['/s/99', '/s/188', '/s/189', '/s/190', '/s/98', '/s/96', '/s/97', '/s/10', '/entreprise/equipe', '/s/148_1', '/s/49', '/marche', '/s/52', '/s/244', '/s/231', '/s/78', '/s/187'];

Future<void> _ouvrir(WidgetTester t, Account compte, String adresse, Size taille) async {
  GAnim.enabled = false;
  GScreen.mockupFrame = false;
  Backend.ready = true;
  addTearDown(() => GScreen.mockupFrame = true);
  t.view.physicalSize = taille;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(ProviderScope(overrides: [initialAccountProvider.overrideWithValue(compte)], child: BoutikEcoleApp(initialLocation: adresse)));
  await _attendre(t);
}

Future<void> _attendre(WidgetTester t) async {
  await settleReal(t, rounds: 8);
}

Future<void> _fermer(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 61));
}

void main() {
  late FakeSupabase serveur;
  setUpAll(() async {
    await loadAppFonts();
    serveur = await FakeSupabase.start();
    await serveur.initSupabase();
    serveur.unknownIsError = false;
  });
  tearDownAll(() => serveur.close());

  for (final taille in const [Size(1536, 720), Size(1280, 800), Size(820, 1180)]) {
    testWidgets('organisation ${taille.width.toInt()} px : chaque rubrique s’ouvre dans le tableau de bord', (t) async {
      await _ouvrir(t, _org, '/s/03', taille);
      expect(find.byType(OrgMenu), findsOneWidget);
      expect(find.text('Tableau de bord organisation'), findsOneWidget, reason: 'l’accueil est le tableau de bord');
      for (final cible in _rubriques) {
        final entree = find.byKey(ValueKey('menu-org-$cible'));
        await t.ensureVisible(entree);
        await t.pump();
        await t.tap(entree);
        await _attendre(t);
        expect(t.takeException(), isNull, reason: cible);
        expect(find.byType(OrgMenu), findsOneWidget, reason: '$cible a quitté le tableau de bord');
        expect(find.byType(OrgTopBar), findsOneWidget, reason: cible);
        final zone = t.getTopLeft(find.byType(OrgShellScope));
        expect(zone.dx, closeTo(orgMenuWidth(taille.width), 1), reason: '$cible : la zone de travail commence au bord du menu');
        expect(t.getBottomRight(find.byType(OrgShellScope)), Offset(taille.width, taille.height), reason: '$cible : toute la surface est utilisée');
      }
      await _fermer(t);
    });
  }

  for (final (staff, console) in const [('Resp. département', '108'), ('Direction', '117'), ('Admin global', '127'), ('Finance', '139'), ('Support', '145')]) {
    testWidgets('équipe « $staff » : console pleine largeur, et son menu conservé hors console', (t) async {
      final compte = Account(name: 'Compte Essai', phone: '690000003', email: 'equipe.test@example.test', password: '', role: 3, serverId: 'u-$console', staff: staff);
      await _ouvrir(t, compte, '/s/$console', const Size(1536, 720));
      expect(t.takeException(), isNull);
      expect(find.byType(OrgMenu), findsNothing, reason: 'la console a déjà son propre menu');
      await _fermer(t);
      await _ouvrir(t, compte, '/s/49', const Size(1536, 720));
      expect(t.takeException(), isNull);
      expect(find.byType(OrgMenu), findsOneWidget);
      final accueil = find.byKey(ValueKey('menu-org-/s/$console'));
      await t.ensureVisible(accueil);
      await t.tap(accueil);
      await _attendre(t);
      expect(t.takeException(), isNull);
      expect(find.byType(OrgMenu), findsNothing, reason: 'retour à la console du rôle');
      await _fermer(t);
    });
  }

  testWidgets('téléphone et autres acteurs : pas de tableau de bord organisation', (t) async {
    await _ouvrir(t, _org, '/s/187', const Size(390, 844));
    expect(find.byType(OrgMenu), findsNothing);
    await _fermer(t);
    await _ouvrir(t, _etudiant, '/s/03', const Size(1280, 800));
    expect(find.byType(OrgMenu), findsNothing);
    await _fermer(t);
  });
}
