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

/// Profil connecté sur téléphone : « Partager » et « Modifier mon profil » répondent au toucher.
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

  for (final cas in const [('Partager', 'Copier le lien'), ('Modifier mon profil', 'Changer ma photo')]) {
    testWidgets('profil connecté : « ${cas.$1} » répond', (t) async {
      GScreen.mockupFrame = false;
      GAnim.enabled = false;
      Backend.ready = true;
      addTearDown(() => GScreen.mockupFrame = true);
      t.view.physicalSize = const Size(375, 812);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      const compte = Account(name: 'Nina Test', phone: '690000001', email: 'nina@example.com', password: '', role: 1, serverId: FakeSupabase.userId);
      await t.pumpWidget(ProviderScope(overrides: [initialAccountProvider.overrideWithValue(compte)], child: BoutikEcoleApp(initialLocation: '/s/10')));
      await settleReal(t);
      final bouton = find.text(cas.$1);
      final point = t.getCenter(bouton.last);
      await t.tapAt(point);
      await settleReal(t);
      await t.pump(const Duration(milliseconds: 500));
      expect(find.text(cas.$2), findsOneWidget);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 61));
    });
  }
}
