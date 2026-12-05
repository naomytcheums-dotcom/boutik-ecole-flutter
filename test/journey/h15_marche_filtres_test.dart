import 'dart:convert';

import 'package:boutik_ecole/app.dart';
import 'package:boutik_ecole/figma/gen.dart' show GAnim, GScreen;
import 'package:boutik_ecole/figma/live/auth.dart';
import 'package:boutik_ecole/figma/live/backend.dart';
import 'package:boutik_ecole/figma/live/marche/decouverte.dart' show marcheFilieres;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../helpers/fake_supabase.dart';
import '../helpers/render.dart' show loadAppFonts;

/// Marketplace en compte connecté, sur tablette et ordinateur : les listes de filtres s'ouvrent, le choix relance la recherche.
void main() {
  late FakeSupabase srv;
  setUpAll(() async {
    await loadAppFonts();
    srv = await FakeSupabase.start();
    await srv.initSupabase();
    srv.unknownIsError = false;
    final exp = DateTime.now().add(const Duration(hours: 4)).millisecondsSinceEpoch ~/ 1000;
    String b64(Map m) => base64Url.encode(utf8.encode(jsonEncode(m))).replaceAll('=', '');
    await Supabase.instance.client.auth.recoverSession(jsonEncode({
      'access_token': '${b64({'alg': 'HS256', 'typ': 'JWT'})}.${b64({'sub': FakeSupabase.userId, 'role': 'authenticated', 'exp': exp})}.signature',
      'token_type': 'bearer', 'expires_in': 14400, 'expires_at': exp, 'refresh_token': 'r',
      'user': {'id': FakeSupabase.userId, 'aud': 'authenticated', 'role': 'authenticated', 'email': 'essai.test@example.test', 'app_metadata': <String, dynamic>{}, 'user_metadata': <String, dynamic>{}, 'created_at': '2026-01-01T00:00:00Z'},
    }));
  });
  tearDownAll(() => srv.close());

  for (final taille in const [Size(768, 1024), Size(1041, 694), Size(1440, 900)]) {
    testWidgets('filtres utilisables en compte étudiant ${taille.width.toInt()} px', (t) async {
      GScreen.mockupFrame = false;
      GAnim.enabled = false;
      Backend.ready = true;
      addTearDown(() => GScreen.mockupFrame = true);
      t.view.physicalSize = taille;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      const compte = Account(name: 'Compte Essai', phone: '690000001', email: 'essai.test@example.test', password: '', role: 1, serverId: FakeSupabase.userId);
      await t.pumpWidget(ProviderScope(overrides: [initialAccountProvider.overrideWithValue(compte)], child: const BoutikEcoleApp(initialLocation: '/marche')));
      await settleReal(t, rounds: 4);
      // fenêtres d'après connexion (conditions à accepter, profil à compléter) : elles se ferment d'un toucher
      for (var i = 0; i < 4; i++) {
        await t.pump(const Duration(seconds: 1));
        await settleReal(t, rounds: 2);
        final plusTard = find.textContaining('Plus tard');
        if (plusTard.evaluate().isNotEmpty) await t.tap(plusTard.last);
        await t.pump(const Duration(milliseconds: 600));
      }
      expect(find.byType(Dialog), findsNothing, reason: 'aucune fenêtre ne reste ouverte');
      final filiere = marcheFilieres.values.elementAt(1);
      for (final (liste, choix) in [('Toutes les filières', filiere), ('Tous les besoins', 'Un étudiant qui sait coder'), ('Popularité', 'Prix croissant')]) {
        final avant = srv.callsOf('marketplace_search').length;
        await t.tap(find.text(liste).first);
        await t.pump(const Duration(milliseconds: 400));
        await t.pump(const Duration(milliseconds: 400));
        final entree = find.text(choix);
        expect(entree, findsWidgets, reason: 'la liste « $liste » s’ouvre');
        await t.tap(entree.last);
        await t.pump(const Duration(milliseconds: 400));
        // besoins : plusieurs choix possibles, validés ensemble
        final appliquer = find.text('Appliquer (1)');
        if (appliquer.evaluate().isNotEmpty) {
          await t.tap(appliquer);
          await t.pump(const Duration(milliseconds: 400));
        }
        await settleReal(t, rounds: 3);
        expect(srv.callsOf('marketplace_search').length, greaterThan(avant), reason: 'le choix dans « $liste » relance la recherche');
      }
      // critère absent de la liste : la personne l'écrit elle-même
      await t.tap(find.text('Toutes catégories'));
      await t.pump(const Duration(milliseconds: 600));
      await t.enterText(find.widgetWithIcon(TextField, Icons.search).last, 'apiculture');
      await t.pump(const Duration(milliseconds: 300));
      await t.tap(find.text('Rechercher « apiculture »'));
      await t.pump(const Duration(milliseconds: 400));
      await settleReal(t, rounds: 3);
      expect(srv.callsOf('marketplace_search').last.toString(), contains('apiculture'));
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 61));
    });
  }
}
