import 'dart:convert';

import 'package:boutik_ecole/app.dart';
import 'package:boutik_ecole/figma/gen.dart' show GAnim, GScreen;
import 'package:boutik_ecole/figma/live/auth.dart';
import 'package:boutik_ecole/figma/live/backend.dart';
import 'package:boutik_ecole/figma/live/responsive.dart' show sidebarCollapsed, sidebarCollapsedWidth, sidebarWidth;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../helpers/fake_supabase.dart';
import '../helpers/render.dart' show loadAppFonts;

/// Barre latérale à partir de 1024 px : entrée Marketplace et ses rubriques, repli et dépli au clic, choix mémorisé.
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

  for (final taille in const [Size(1041, 694), Size(1440, 900)]) {
    testWidgets('barre latérale : marketplace et repli ${taille.width.toInt()} px', (t) async {
      SharedPreferences.setMockInitialValues({});
      sidebarCollapsed.value = false;
      GScreen.mockupFrame = false;
      GAnim.enabled = false;
      Backend.ready = true;
      addTearDown(() => GScreen.mockupFrame = true);
      t.view.physicalSize = taille;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      const compte = Account(name: 'Compte Essai', phone: '690000001', email: 'essai.test@example.test', password: '', role: 1, serverId: FakeSupabase.userId);
      await t.pumpWidget(ProviderScope(overrides: [initialAccountProvider.overrideWithValue(compte)], child: const BoutikEcoleApp(initialLocation: '/s/19')));
      await settleReal(t, rounds: 4);
      for (var i = 0; i < 4; i++) {
        await t.pump(const Duration(seconds: 1));
        await settleReal(t, rounds: 2);
        final plusTard = find.textContaining('Plus tard');
        if (plusTard.evaluate().isNotEmpty) await t.tap(plusTard.last);
        await t.pump(const Duration(milliseconds: 600));
      }
      Future<void> poser() async {
        for (var i = 0; i < 4; i++) {
          await t.pump(const Duration(milliseconds: 120));
        }
        await settleReal(t, rounds: 3);
      }

      final bascule = find.byKey(const ValueKey('barre-bascule'));
      expect(find.text('Toutes les offres'), findsNothing);
      await t.tap(find.text('Marketplace').first);
      await poser();
      for (final r in ['Toutes les offres', 'Appels et besoins', 'Mon panier', 'Mes boutiques']) {
        expect(find.text(r), findsWidgets, reason: 'rubrique « $r »');
      }
      await t.tap(find.text('Appels et besoins').first);
      await poser();
      expect(t.takeException(), isNull);
      final large = t.getTopLeft(bascule).dx;
      expect(large, greaterThan(sidebarWidth(taille.width) - 70));
      await t.tap(bascule);
      await poser();
      expect(t.getCenter(bascule).dx, lessThan(sidebarCollapsedWidth));
      expect(find.text('Boutik-École'), findsNothing);
      expect((await SharedPreferences.getInstance()).getBool('be.barre_repliee'), isTrue);
      expect(t.takeException(), isNull);
      await t.tap(bascule);
      await poser();
      expect(t.getTopLeft(bascule).dx, closeTo(large, 1));
      expect(t.takeException(), isNull);
      sidebarCollapsed.value = false;
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 61));
    });
  }
}
