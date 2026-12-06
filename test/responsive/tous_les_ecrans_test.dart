import 'dart:convert';
import 'dart:io';

import 'package:boutik_ecole/app.dart';
import 'package:boutik_ecole/figma/gen.dart' show GAnim, GScreen;
import 'package:boutik_ecole/figma/live/auth.dart';
import 'package:boutik_ecole/figma/live/backend.dart';
import 'package:boutik_ecole/figma/live/responsive.dart';
import 'package:boutik_ecole/figma/registry.dart' show gBuilders;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../helpers/fake_supabase.dart';
import '../helpers/render.dart' show loadAppFonts;

/// Validation responsive : chaque écran, ouvert en mode connecté avec un compte étudiant (faux serveur, listes vides), de 320 à
/// 2560 px de large, sans débordement ni erreur d'affichage. Les écarts sont écrits dans build/responsive.txt.
const tailles = [Size(320, 700), Size(360, 740), Size(375, 812), Size(390, 844), Size(430, 932), Size(600, 960), Size(736, 1024), Size(768, 1024), Size(1024, 768), Size(1280, 800), Size(1332, 800), Size(1440, 900), Size(1920, 1080), Size(2560, 1440)];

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

  test('points de rupture', () {
    expect([deviceFor(320), deviceFor(599), deviceFor(600), deviceFor(1023), deviceFor(1024), deviceFor(1440), deviceFor(2560)],
        [Device.mobile, Device.mobile, Device.tablet, Device.tablet, Device.desktop, Device.large, Device.large]);
    expect(sidebarFor('/s/03'), isTrue);
    expect(sidebarFor('/s/01'), isFalse);
    expect(sidebarFor('/s/127'), isFalse); // console web : sa propre navigation
  });

  const compte = Account(name: 'Compte Essai', phone: '690000001', email: 'essai.test@example.test', password: '', role: 1, serverId: FakeSupabase.userId);
  final seulement = Platform.environment['ECRANS']?.split(',');
  for (final taille in tailles) {
    group('largeur ${taille.width.toInt()}', () {
      final defauts = <String>[];
      tearDownAll(() {
        Directory('build').createSync(recursive: true);
        File('build/responsive_${taille.width.toInt()}.txt').writeAsStringSync('${defauts.length} écran(s) en défaut\n${defauts.join('\n')}\n');
      });
      for (final id in gBuilders.keys.where((k) => seulement == null || seulement.contains(k))) {
        testWidgets('écran $id', (t) async {
          GScreen.mockupFrame = false;
          GAnim.enabled = false;
          Backend.ready = true;
          addTearDown(() => GScreen.mockupFrame = true);
          t.view.physicalSize = taille;
          t.view.devicePixelRatio = 1;
          addTearDown(t.view.reset);
          final erreurs = <String>[];
          final avant = FlutterError.onError;
          FlutterError.onError = (d) => erreurs.add(d.exceptionAsString().split('\n').first);
          try {
            await t.pumpWidget(ProviderScope(overrides: [initialAccountProvider.overrideWithValue(compte)], child: BoutikEcoleApp(initialLocation: '/s/$id')));
            await settleReal(t, rounds: 3);
            await t.pumpWidget(const SizedBox());
            await t.pump(const Duration(seconds: 61));
          } finally {
            FlutterError.onError = avant;
          }
          final graves = erreurs.where((e) => e.contains('overflowed') || e.contains('RenderBox was not laid out') || e.contains('unbounded')).toSet();
          if (graves.isNotEmpty) defauts.add('$id : ${graves.join(' | ')}');
          expect(graves, isEmpty);
        });
      }
    });
  }
}
