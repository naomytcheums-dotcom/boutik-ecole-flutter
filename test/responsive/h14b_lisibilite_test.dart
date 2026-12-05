import 'dart:convert';

import 'package:boutik_ecole/app.dart';
import 'package:boutik_ecole/figma/gen.dart' show GAnim, GScreen;
import 'package:boutik_ecole/figma/live/auth.dart';
import 'package:boutik_ecole/figma/live/backend.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../helpers/fake_supabase.dart';
import '../helpers/render.dart' show loadAppFonts;

/// Défauts de lisibilité trouvés le 05/12 sur les écrans en mode connecté (les images de référence ne montrent que la maquette) : textes superposés et liens
/// cachés sous le bouton du bas. Faux serveur local, listes vides.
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

  const compte = Account(name: 'Compte Essai', phone: '690000001', email: 'essai.test@example.test', password: '', role: 1, serverId: FakeSupabase.userId);

  Future<void> ouvrir(WidgetTester t, String id) async {
    GScreen.mockupFrame = false;
    GAnim.enabled = false;
    Backend.ready = true;
    addTearDown(() => GScreen.mockupFrame = true);
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(ProviderScope(overrides: [initialAccountProvider.overrideWithValue(compte)], child: BoutikEcoleApp(initialLocation: '/s/$id')));
    await settleReal(t, rounds: 3);
  }

  Future<void> fin(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 61));
  }

  /// Zone réellement dessinée par les lettres d'un texte.
  Rect encre(Element e) {
    final r = e.renderObject! as RenderParagraph;
    final boites = r.getBoxesForSelection(TextSelection(baseOffset: 0, extentOffset: r.text.toPlainText().length));
    var u = boites.first.toRect();
    for (final b in boites) {
      u = u.expandToInclude(b.toRect());
    }
    return MatrixUtils.transformRect(r.getTransformTo(null), u);
  }

  Rect de(WidgetTester t, String texte) => encre(find.descendant(of: find.textContaining(texte), matching: find.byType(RichText)).evaluate().first);

  for (final (id, haut, bas) in [
    ('149', 'Le changement s’applique', 'Accessibilité'),
    ('231', 'Logo, affiche, vidéo', 'Découvrir'),
    ('A2', 'Logo, affiche, vidéo', 'Découvrir'),
  ]) {
    testWidgets('écran $id : « $haut » ne recouvre pas « $bas »', (t) async {
      await ouvrir(t, id);
      expect(de(t, haut).bottom, lessThanOrEqualTo(de(t, bas).top + 1));
      await fin(t);
    });
  }

  testWidgets('vérification étudiant (18c) : les deux liens sous le bouton sont atteignables en faisant défiler', (t) async {
    await ouvrir(t, '18c');
    await t.drag(find.byType(Scrollable).first, const Offset(0, -600));
    await t.pump(const Duration(milliseconds: 600));
    final bouton = de(t, 'Envoyer pour validation'), passer = de(t, 'Passer pour l’instant'), badge = de(t, 'Demander aussi la certification');
    expect(passer.top, greaterThanOrEqualTo(bouton.bottom));
    expect(badge.bottom, lessThanOrEqualTo(844));
    await fin(t);
  });
}
