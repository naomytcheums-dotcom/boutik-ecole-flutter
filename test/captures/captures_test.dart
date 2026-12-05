import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:boutik_ecole/app.dart';
import 'package:boutik_ecole/figma/gen.dart' show GAnim, GScreen;
import 'package:boutik_ecole/figma/live/auth.dart';
import 'package:boutik_ecole/figma/live/backend.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../helpers/fake_supabase.dart';
import '../helpers/render.dart' show loadAppFonts, precacheVisibleImages;

/// Captures d'écran en mode connecté (faux serveur local, listes vides) pour contrôler la mise en page tablette et ordinateur.
/// Ne s'exécute que sur demande :
///   $env:CAPTURE='01,247'; $env:CAPTURE_SIZES='768x1024,1280x800'; $env:CAPTURE_ROLE='etudiant'; flutter test test/captures/captures_test.dart
/// Images écrites dans build/captures/ (jamais versionnées).
void main() {
  final ecrans = (Platform.environment['CAPTURE'] ?? '').split(',').where((s) => s.isNotEmpty).toList();
  if (ecrans.isEmpty) {
    test('captures : variable CAPTURE absente', () {}, skip: 'à la demande seulement');
    return;
  }
  final tailles = [
    for (final s in (Platform.environment['CAPTURE_SIZES'] ?? '1041x694').split(',')) Size(double.parse(s.split('x')[0]), double.parse(s.split('x')[1])),
  ];
  final role = Platform.environment['CAPTURE_ROLE'] ?? 'etudiant';
  final compte = switch (role) {
    'visiteur' => null,
    _ => Account(
        name: 'Compte Essai',
        phone: '690000001',
        email: 'essai.test@example.test',
        password: '',
        role: switch (role) { 'client' => 0, 'organisation' => 2, 'departement' || 'admin' => 3, _ => 1 },
        serverId: FakeSupabase.userId,
        staff: switch (role) { 'admin' => 'Admin global', 'departement' => 'Resp. département', _ => '' },
      ),
  };

  late FakeSupabase srv;
  setUpAll(() async {
    await loadAppFonts();
    final flutterRoot = Platform.environment['FLUTTER_ROOT'] ?? r'C:\Users\NITROV15\dev\flutter';
    final icones = File('$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
    if (icones.existsSync()) {
      await (FontLoader('MaterialIcons')..addFont(Future.value(ByteData.view(icones.readAsBytesSync().buffer)))).load();
    }
    srv = await FakeSupabase.start();
    await srv.initSupabase();
    srv.unknownIsError = false;
    if (compte != null) {
      final exp = DateTime.now().add(const Duration(hours: 4)).millisecondsSinceEpoch ~/ 1000;
      String b64(Map m) => base64Url.encode(utf8.encode(jsonEncode(m))).replaceAll('=', '');
      await Supabase.instance.client.auth.recoverSession(jsonEncode({
        'access_token': '${b64({'alg': 'HS256', 'typ': 'JWT'})}.${b64({'sub': FakeSupabase.userId, 'role': 'authenticated', 'exp': exp})}.signature',
        'token_type': 'bearer', 'expires_in': 14400, 'expires_at': exp, 'refresh_token': 'r',
        'user': {'id': FakeSupabase.userId, 'aud': 'authenticated', 'role': 'authenticated', 'email': 'essai.test@example.test', 'app_metadata': <String, dynamic>{}, 'user_metadata': <String, dynamic>{}, 'created_at': '2026-01-01T00:00:00Z'},
      }));
    }
  });
  tearDownAll(() => srv.close());

  for (final id in ecrans) {
    for (final taille in tailles) {
      testWidgets('capture $role $id ${taille.width.toInt()}x${taille.height.toInt()}', (t) async {
        GScreen.mockupFrame = false;
        GAnim.enabled = false;
        Backend.ready = true;
        addTearDown(() => GScreen.mockupFrame = true);
        t.view.physicalSize = taille;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        final chemin = id.startsWith('/') ? id : '/s/$id';
        await t.pumpWidget(ProviderScope(overrides: [initialAccountProvider.overrideWithValue(compte)], child: BoutikEcoleApp(initialLocation: chemin)));
        await settleReal(t, rounds: 12);
        try {
          await precacheVisibleImages(t);
        } catch (_) {/* animations continues */}
        await t.pump(const Duration(milliseconds: 900));
        final vue = t.binding.renderViews.first;
        await t.runAsync(() async {
          // ignore: invalid_use_of_protected_member
          final ui.Image img = await (vue.layer! as OffsetLayer).toImage(Offset.zero & taille);
          final png = await img.toByteData(format: ui.ImageByteFormat.png);
          final f = File('build/captures/${role}_${id.replaceAll('/', '_')}_${taille.width.toInt()}x${taille.height.toInt()}.png');
          f.createSync(recursive: true);
          f.writeAsBytesSync(png!.buffer.asUint8List());
        });
        t.takeException();
        await t.pumpWidget(const SizedBox());
        await t.pump(const Duration(seconds: 61));
      });
    }
  }
}
