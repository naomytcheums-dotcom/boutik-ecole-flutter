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
    // exemples de test (faux serveur uniquement) pour voir les cartes remplies : CAPTURE_DATA=1
    if (Platform.environment['CAPTURE_DATA'] == '1') _exemples(srv);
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
        // page ouverte par un bouton (sans adresse propre) : CAPTURE_TAP='libellé du bouton'
        final toucher = Platform.environment['CAPTURE_TAP'] ?? '';
        if (toucher.isNotEmpty) {
          await t.tap(find.text(toucher).first);
          await settleReal(t, rounds: 12);
        }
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

void _exemples(FakeSupabase srv) {
  const autre = '22222222-2222-2222-2222-222222222222';
  Map<String, dynamic> besoin(String titre, String statut) => {
        'id': 'b-$titre', 'number': '#BR-2026-0001', 'title': titre, 'status': statut, 'category': 'Design graphique', 'filiere': 'Génie informatique',
        'budget_min': 100000, 'budget_max': 150000, 'deadline': '2027-01-15', 'description': 'Refaire notre identité visuelle et les supports de la rentrée.',
        'target_count': 1, 'media': [{'kind': 'link', 'path': 'https://example.test/maquette', 'name': 'Maquette'}], 'proposals': <dynamic>[], 'milestones': <dynamic>[],
      };
  srv.rpc['needs_overview'] = (_) => {'needs': [besoin('Identité visuelle', 'published'), besoin('Site vitrine', 'draft'), besoin('Vidéo de présentation', 'published')], 'can_decide': true};
  srv.rpc['open_calls'] = (_) => [{...besoin('Identité visuelle', 'published'), 'company': 'Atelier Essai', 'verified': true, 'proposals': 0, 'created_at': DateTime.now().toIso8601String()}];
  srv.rpc['talents_list'] = (_) => [
        {'id': autre, 'name': 'Awa N.', 'department': 'Génie informatique', 'skills': 'Flutter, Figma, Réseaux', 'certified': true},
        {'id': FakeSupabase.userId, 'name': 'Moi Même', 'department': 'Génie informatique', 'skills': 'Moi', 'certified': false},
      ];
  srv.tables['projects'] = [
    {'id': 'p1', 'kind': 'projet', 'title': 'Séchoir solaire', 'summary': 'Un séchoir pour les fruits, alimenté par le soleil.', 'department': 'Génie mécanique', 'media': <dynamic>[], 'status': 'approved', 'updated_at': '2026-11-29T10:00:00Z'},
    {'id': 'p2', 'kind': 'innovation', 'title': 'Alerte inondation', 'summary': 'Capteur et message d’alerte pour le quartier.', 'department': 'Génie électrique', 'media': <dynamic>[], 'status': 'draft', 'updated_at': '2026-11-20T10:00:00Z'},
  ];
  srv.rpc['my_shop'] = (_) => {'id': 's1', 'slug': 'atelier-essai', 'name': 'Atelier Essai', 'description': 'Objets en bois recyclé faits à l’IUT.', 'city': 'Douala', 'status': 'active', 'categories': <dynamic>[], 'socials': <String, dynamic>{}, 'is_owner': true, 'role': 'owner'};
  srv.rpc['my_seller_capability'] = (_) => {'can_sell': true, 'can_publish': true, 'role': 'student', 'conditions': <dynamic>[]};
  srv.rpc['public_profile'] = (a) => {'id': a['p_user'], 'name': 'Awa N.', 'role': 'student', 'city': 'Douala', 'department': 'Génie informatique', 'bio': 'Développeuse mobile et designer.', 'skills': 'Flutter, Figma', 'certified': true, 'followers': 3, 'following': 2, 'posts': 0};
  srv.rpc['product_detail'] = (_) => {'found': true, 'is_owner': false, 'seller_id': autre, 'description': 'Faite à la main en bois recyclé.',
        'card': {'id': 'l1', 'title': 'Lampe en bois', 'price': 4500, 'stock': 3, 'offer_type': 'product', 'shop_slug': 'atelier-essai', 'shop_name': 'Atelier Essai'},
        'seller': {'name': 'Awa N.', 'certified': true, 'department': 'Génie informatique'}, 'images': <dynamic>[]};
  srv.tables['listings'] = [
    {'id': 'l1', 'title': 'Lampe en bois', 'price': 4500, 'stock': 3, 'status': 'draft', 'category': 'Artisanat', 'seller_id': FakeSupabase.userId, 'images': <dynamic>[], 'description': 'Faite à la main.', 'created_at': '2026-11-01T10:00:00Z'},
  ];
  srv.tables['portfolio_items'] = [
    {'id': 'f1', 'kind': 'project', 'title': 'Application de cantine', 'url': '', 'media_path': '', 'featured': true},
    {'id': 'f2', 'kind': 'link', 'title': 'Dépôt de code', 'url': 'https://example.test', 'media_path': '', 'featured': false},
  ];
}
