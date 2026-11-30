import 'dart:convert';
import 'dart:io';

import 'package:boutik_ecole/app.dart';
import 'package:boutik_ecole/figma/gen.dart' show GAnim, GScreen;
import 'package:boutik_ecole/figma/live/access.dart';
import 'package:boutik_ecole/figma/live/admin_access.dart' show kScreenPermissions;
import 'package:boutik_ecole/figma/live/auth.dart';
import 'package:boutik_ecole/figma/live/backend.dart';
import 'package:boutik_ecole/figma/live/seller_capability.dart' show isSellerScreenId;
import 'package:boutik_ecole/figma/registry.dart' show gBuilders;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../helpers/fake_supabase.dart';
import '../helpers/render.dart' show loadAppFonts;

/// Écrans réservés (organisation, département, direction, équipes internes, administrateur, vendeur), ouverts avec un compte qui y a droit,
/// de 320 à 2560 px : ni débordement ni erreur de mise en page. Le contrôle général utilise un compte étudiant et n'y voit que la page de refus.
/// Compte rendu : build/reserves.txt (écrans en défaut, et écrans restés derrière une page de garde, donc NON contrôlés).
const tailles = [Size(320, 700), Size(375, 812), Size(430, 932), Size(768, 1024), Size(1024, 768), Size(1280, 800), Size(1332, 800), Size(1440, 900), Size(1920, 1080), Size(2560, 1440)];

Account _compte(String role) {
  final (r, staff) = switch (role) {
    'company' => (2, ''),
    'dept' => (1, 'Resp. département'),
    'direction' => (1, 'Direction'),
    'finance' => (1, 'Finance'),
    'support' => (1, 'Support'),
    'admin' => (1, 'Admin global'),
    _ => (1, ''),
  };
  return Account(name: 'Compte Essai', phone: '690000001', email: 'essai.test@example.test', password: '', role: r, staff: staff, serverId: FakeSupabase.userId);
}

void main() {
  late FakeSupabase srv;
  setUpAll(() async {
    await loadAppFonts();
    srv = await FakeSupabase.start();
    await srv.initSupabase();
    srv.unknownIsError = false;
    // chef de département rattaché (sans cela, tous ses écrans n'affichent que « En attente de rattachement »)
    srv.rpc['my_department'] = (_) => {'attached': true, 'department': 'Département d’essai'};
    srv.rpc['my_seller_capability'] = (_) => {'can_sell': true, 'can_publish': true, 'role': 'student', 'conditions': <Object>[]};
    final exp = DateTime.now().add(const Duration(hours: 4)).millisecondsSinceEpoch ~/ 1000;
    String b64(Map m) => base64Url.encode(utf8.encode(jsonEncode(m))).replaceAll('=', '');
    await Supabase.instance.client.auth.recoverSession(jsonEncode({
      'access_token': '${b64({'alg': 'HS256', 'typ': 'JWT'})}.${b64({'sub': FakeSupabase.userId, 'role': 'authenticated', 'exp': exp})}.signature',
      'token_type': 'bearer', 'expires_in': 14400, 'expires_at': exp, 'refresh_token': 'r',
      'user': {'id': FakeSupabase.userId, 'aud': 'authenticated', 'role': 'authenticated', 'email': 'essai.test@example.test', 'app_metadata': <String, dynamic>{}, 'user_metadata': <String, dynamic>{}, 'created_at': '2026-01-01T00:00:00Z'},
    }));
  });
  tearDownAll(() => srv.close());

  final cas = <(String, String)>[
    for (final id in gBuilders.keys)
      if (isSellerScreenId(id))
        (id, 'student')
      else if (allowedRoles(id) case final roles? when !roles.contains('student'))
        for (final role in roles) (id, role),
  ];
  final seulement = Platform.environment['ECRANS']?.split(',');
  final defauts = <String>[], gardes = <String>{}, remplaces = <String>{};

  tearDownAll(() {
    Directory('build').createSync(recursive: true);
    File('build/reserves.txt').writeAsStringSync(
        '${cas.map((c) => c.$1).toSet().length} écrans réservés, ${cas.length} couples écran et rôle, ${tailles.length} largeurs\n${defauts.length} défaut(s)\n${defauts.join('\n')}\n${gardes.length} couple(s) non contrôlé(s) (refus ou attente)\n${gardes.join('\n')}\n${remplaces.length} couple(s) affichant une page réelle à la place de la maquette\n${remplaces.join('\n')}\n');
  });

  for (final (id, role) in cas) {
    if (seulement != null && !seulement.contains(id)) continue;
    testWidgets('écran $id, $role', (t) async {
      GScreen.mockupFrame = false;
      GAnim.enabled = false;
      Backend.ready = true;
      addTearDown(() => GScreen.mockupFrame = true);
      addTearDown(t.view.reset);
      t.view.devicePixelRatio = 1;
      final tout = <String>{for (final perms in kScreenPermissions.values) ...perms}.toList();
      srv.rpc['my_admin_access'] = (_) => {'role': role, 'is_admin': role == 'admin', 'teams': {'finance': tout, 'support': tout, 'security': tout, 'technical': tout}};
      for (final taille in tailles) {
        t.view.physicalSize = taille;
        final erreurs = <String>[];
        final avant = FlutterError.onError;
        FlutterError.onError = (d) => erreurs.add(d.exceptionAsString().split('\n').first);
        try {
          await t.pumpWidget(ProviderScope(key: UniqueKey(), overrides: [initialAccountProvider.overrideWithValue(_compte(role))], child: BoutikEcoleApp(initialLocation: '/s/$id')));
          await settleReal(t, rounds: 3);
          final classe = 'G_${id.replaceAll('-', '_')}';
          bool ouvert() => find.byWidgetPredicate((w) => w.runtimeType.toString().toLowerCase() == classe.toLowerCase()).evaluate().isNotEmpty;
          // droits lus sur le serveur (équipes, vendeur) : on attend l'écran avant de conclure à une page de garde
          for (var i = 0; i < 6 && !ouvert(); i++) {
            await settleReal(t, rounds: 3);
          }
          if (ouvert()) {
            await settleReal(t, rounds: 2);
          } else {
            // page réelle qui remplace la maquette (département, intégrations) : contrôlée mais signalée ; refus ou attente : non contrôlée
            final textes = [for (final e in find.byType(Text).evaluate()) (e.widget as Text).data ?? ''];
            (textes.any((x) => RegExp(r'Accès réservé|En attente de rattachement|Connexion requise').hasMatch(x)) || textes.length < 3 ? gardes : remplaces).add('$id ($role)');
          }
          await t.pumpWidget(const SizedBox());
          await t.pump(const Duration(seconds: 61));
        } finally {
          FlutterError.onError = avant;
        }
        final graves = erreurs.where((e) => e.contains('overflowed') || e.contains('RenderBox was not laid out') || e.contains('unbounded')).toSet();
        if (graves.isNotEmpty) defauts.add('$id ($role, ${taille.width.toInt()}) : ${graves.join(' | ')}');
      }
    });
  }
}
