import 'dart:convert';

import 'package:boutik_ecole/app.dart';
import 'package:boutik_ecole/figma/gen.dart' show GAnim, GScreen;
import 'package:boutik_ecole/figma/live/auth.dart';
import 'package:boutik_ecole/figma/live/backend.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../helpers/fake_supabase.dart';

/// F-023 à F-025 : sur le profil connecté, « + » ouvre le choix d'un réseau et enregistre le lien ; « Site web » demande le lien.
void main() {
  late FakeSupabase srv;
  setUpAll(() async {
    srv = await FakeSupabase.start();
    await srv.initSupabase();
    final exp = DateTime.now().add(const Duration(hours: 2)).millisecondsSinceEpoch ~/ 1000;
    String b64(Map m) => base64Url.encode(utf8.encode(jsonEncode(m))).replaceAll('=', '');
    await Supabase.instance.client.auth.recoverSession(jsonEncode({
      'access_token': '${b64({'alg': 'HS256', 'typ': 'JWT'})}.${b64({'sub': FakeSupabase.userId, 'role': 'authenticated', 'exp': exp})}.signature',
      'token_type': 'bearer', 'expires_in': 7200, 'expires_at': exp, 'refresh_token': 'r',
      'user': {'id': FakeSupabase.userId, 'aud': 'authenticated', 'role': 'authenticated', 'email': 'essai.test@example.test', 'app_metadata': <String, dynamic>{}, 'user_metadata': <String, dynamic>{}, 'created_at': '2026-01-01T00:00:00Z'},
    }));
  });
  tearDownAll(() => srv.close());

  Future<void> profil(WidgetTester t) async {
    GScreen.mockupFrame = false;
    GAnim.enabled = false;
    Backend.ready = true;
    addTearDown(() => GScreen.mockupFrame = true);
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    srv.calls.clear();
    const compte = Account(name: 'Nina Test', phone: '690000001', email: 'nina@example.com', password: '', role: 1, serverId: FakeSupabase.userId);
    await t.pumpWidget(ProviderScope(overrides: [initialAccountProvider.overrideWithValue(compte)], child: BoutikEcoleApp(initialLocation: '/s/10')));
    await settleReal(t);
  }

  Future<void> fin(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 61));
  }

  // « + » et « Site web » sont sur la même ligne que le mot « Liens » (maquette : x 339 et 273, mot centré en 38,5).
  Offset surLaLigneDesLiens(WidgetTester t, double dx) => t.getCenter(find.text('Liens').first) + Offset(dx, 0);

  testWidgets('« + » ouvre le choix du réseau, le lien saisi est enregistré sur le serveur', (t) async {
    srv.rpc['save_profile_links'] = (_) => null;
    await profil(t);
    await t.tapAt(surLaLigneDesLiens(t, 300.5));
    await settleReal(t);
    expect(find.text('Ajouter un réseau'), findsOneWidget);
    await t.tap(find.text('Instagram').last);
    await settleReal(t);
    await t.enterText(find.byType(TextField).last, 'https://www.instagram.com/essai');
    await t.tap(find.text('OK'));
    await settleReal(t);
    final appels = srv.callsOf('save_profile_links');
    expect(appels, hasLength(1));
    expect(jsonEncode(appels.single.args), contains('instagram.com/essai'));
    await fin(t);
  });

  testWidgets('« Site web » demande le lien du portfolio', (t) async {
    await profil(t);
    await t.tapAt(surLaLigneDesLiens(t, 234.5));
    await settleReal(t);
    expect(find.byType(TextField), findsWidgets);
    expect(srv.callsOf('save_profile_links'), isEmpty);
    await fin(t);
  });
}
