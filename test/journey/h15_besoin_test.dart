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
import '../helpers/render.dart' show loadAppFonts;

/// « Votre besoin » (191) en compte organisation : les six illustrations s'affichent, la frise suit la saisie réelle et le
/// bouton d'envoi reste présent sur ordinateur.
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

  for (final taille in const [Size(390, 844), Size(820, 1180), Size(1041, 694), Size(1440, 900)]) {
    testWidgets('votre besoin : images, frise et bouton ${taille.width.toInt()} px', (t) async {
      GScreen.mockupFrame = false;
      GAnim.enabled = false;
      Backend.ready = true;
      addTearDown(() => GScreen.mockupFrame = true);
      t.view.physicalSize = taille;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      const compte = Account(name: 'Compte Essai', phone: '690000001', email: 'essai.test@example.test', password: '', role: 2, serverId: FakeSupabase.userId);
      await t.pumpWidget(ProviderScope(overrides: [initialAccountProvider.overrideWithValue(compte)], child: const BoutikEcoleApp(initialLocation: '/s/191')));
      await settleReal(t, rounds: 4);
      for (var i = 0; i < 4; i++) {
        await t.pump(const Duration(seconds: 1));
        await settleReal(t, rounds: 2);
        final plusTard = find.textContaining('Plus tard');
        if (plusTard.evaluate().isNotEmpty) await t.tap(plusTard.last);
        await t.pump(const Duration(milliseconds: 600));
      }
      final illustrations = t.widgetList<DecoratedBox>(find.byType(DecoratedBox)).where((b) {
        final d = b.decoration;
        return d is BoxDecoration && d.image?.image is AssetImage && (d.image!.image as AssetImage).assetName.startsWith('assets/figma/img/');
      });
      expect(illustrations.length, greaterThanOrEqualTo(6), reason: 'aucune case grise à la place des illustrations');
      expect(find.byKey(const ValueKey('etape-1-1')), findsOneWidget, reason: 'première étape en cours');
      expect(find.byKey(const ValueKey('etape-2-0')), findsOneWidget, reason: 'les suivantes à venir');
      // les champs du formulaire, sans la recherche de la barre du haut du tableau de bord (tablette et ordinateur)
      final champs = find.descendant(of: find.byType(GScreen), matching: find.byType(TextField));
      await t.enterText(champs.at(0), 'Un logo et une charte pour notre association');
      await t.enterText(champs.at(1), 'beaucoup');
      await t.pump(const Duration(milliseconds: 400));
      expect(find.byKey(const ValueKey('etape-1-2')), findsOneWidget, reason: 'description remplie : cochée');
      expect(find.byKey(const ValueKey('etape-2-2')), findsNothing, reason: 'un montant illisible n’est jamais coché');
      final envoyer = find.text('Envoyer mon besoin');
      expect(envoyer, findsOneWidget);
      await t.ensureVisible(envoyer);
      await t.pump(const Duration(milliseconds: 300));
      await t.tap(envoyer, warnIfMissed: false);
      await t.pump(const Duration(milliseconds: 600));
      expect(find.byKey(const ValueKey('etape-2-3'), skipOffstage: false), findsOneWidget, reason: 'budget à corriger après envoi');
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 61));
    });
  }
}
