import 'dart:convert';

import 'package:boutik_ecole/app.dart';
import 'package:boutik_ecole/data/demo/section_a_demo.dart' show CartLine;
import 'package:boutik_ecole/data/repositories/repositories.dart' show cartProvider;
import 'package:boutik_ecole/figma/g/g_10.dart';
import 'package:boutik_ecole/figma/gen.dart' show GAnim, GScreen;
import 'package:boutik_ecole/figma/live/auth.dart';
import 'package:boutik_ecole/figma/live/backend.dart';
import 'package:boutik_ecole/figma/live/social_profile.dart';
import 'package:boutik_ecole/figma/live/talent_pages.dart' show PortfolioPage;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../helpers/fake_supabase.dart';
import '../helpers/render.dart' show loadAppFonts;

/// Parcours sur ordinateur (1280 × 800), compte étudiant, faux serveur : les boutons des pages larges mènent là où ils l'annoncent.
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

  void ecran(WidgetTester t) {
    GScreen.mockupFrame = false;
    GAnim.enabled = false;
    Backend.ready = true;
    addTearDown(() => GScreen.mockupFrame = true);
    t.view.physicalSize = const Size(1280, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
  }

  Future<GoRouter> ouvrir(WidgetTester t, String id) async {
    ecran(t);
    await t.pumpWidget(ProviderScope(overrides: [initialAccountProvider.overrideWithValue(compte)], child: BoutikEcoleApp(initialLocation: '/s/$id')));
    await settleReal(t, rounds: 4);
    return t.widget<MaterialApp>(find.byType(MaterialApp)).routerConfig! as GoRouter;
  }

  Future<void> fermer(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 61));
  }

  String adresse(GoRouter r) => r.routerDelegate.currentConfiguration.last.matchedLocation;

  testWidgets('panier : quantité, retrait puis « Passer la commande » ouvre la livraison', (t) async {
    final r = await ouvrir(t, '06');
    final c = ProviderScope.containerOf(t.element(find.byType(MaterialApp)));
    c.read(cartProvider.notifier).add(const CartLine('Article d’essai', 'Génie informatique', 5000, 'assets/figma/img/2e8548b8fa2eb7935169a49b6595e1aa760c7c62.png'));
    await t.pump();
    expect(find.text('Article d’essai'), findsOneWidget);
    await t.tap(find.byTooltip('Augmenter la quantité'));
    await t.pump();
    expect(c.read(cartProvider).single.qty, 2);
    await t.tap(find.byTooltip('Diminuer la quantité'));
    await t.pump();
    expect(c.read(cartProvider).single.qty, 1);
    await t.tap(find.text('Passer la commande'));
    await settleReal(t, rounds: 4);
    expect(adresse(r), '/s/07');
    await fermer(t);
  });

  testWidgets('barre latérale : chaque entrée ouvre sa page', (t) async {
    final r = await ouvrir(t, '03');
    for (final (label, id) in const [('Messages', '52'), ('Réseau social', '244'), ('Kéla', '231'), ('Projets', '78'), ('Profil', '10'), ('Accueil', '03')]) {
      await t.tap(find.text(label).first);
      await settleReal(t, rounds: 3);
      expect(adresse(r), '/s/$id', reason: label);
    }
    await fermer(t);
  });

  testWidgets('notifications, événements, commandes : les filtres répondent', (t) async {
    final r = await ouvrir(t, '50');
    await t.tap(find.widgetWithText(ChoiceChip, 'Commandes'));
    await t.pump();
    expect(t.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Commandes')).selected, isTrue);
    await t.tap(find.text('Réglages'));
    await settleReal(t, rounds: 3);
    expect(r.routerDelegate.currentConfiguration.last.matchedLocation, '/s/56');
    r.pop();
    await settleReal(t, rounds: 3);
    expect(find.text('Notifications'), findsWidgets);
    r.go('/s/100');
    await settleReal(t, rounds: 3);
    await t.tap(find.widgetWithText(ChoiceChip, 'Ateliers'));
    await t.pump();
    expect(t.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Ateliers')).selected, isTrue);
    await fermer(t);
  });

  testWidgets('parrainage et Talent Passport : les boutons ouvrent leur fenêtre', (t) async {
    srv.rpc['my_referral_code'] = (_) => 'PZ5KXXHT';
    final r = await ouvrir(t, '74');
    await t.tap(find.text('Partager mon profil'));
    await settleReal(t, rounds: 3);
    expect(find.byType(BottomSheet), findsOneWidget);
    Navigator.of(t.element(find.byType(BottomSheet))).pop();
    await settleReal(t, rounds: 3);
    r.go('/s/240');
    await settleReal(t, rounds: 6);
    expect(find.textContaining('ref=PZ5KXXHT'), findsOneWidget);
    await t.tap(find.text('Contacts'));
    await settleReal(t, rounds: 3);
    expect(adresse(r), '/s/241');
    await fermer(t);
  });

  testWidgets('profil d’une autre personne : « Écrire », « Portfolio » et le retour', (t) async {
    ecran(t);
    var ecrit = 0;
    const autre = SocialProfile(id: '22222222-2222-4222-8222-222222222222', name: 'Étudiante Essai', role: 'student', city: 'Douala', institution: 'IUT de Douala', department: 'Génie informatique', bio: '', skills: 'Flutter', avatarUrl: '', certified: false, postsCount: 0, followersCount: 0, followingCount: 0, rating: 0, ratingCount: 0);
    await t.pumpWidget(ProviderScope(overrides: [initialAccountProvider.overrideWithValue(compte)], child: MaterialApp(home: G_10(viewProfile: autre, onPrimary: () => ecrit++))));
    await settleReal(t, rounds: 4);
    await t.tap(find.text('Écrire'));
    await t.pump();
    expect(ecrit, 1);
    await t.tap(find.text('Portfolio'));
    await settleReal(t, rounds: 4);
    expect(find.byType(PortfolioPage), findsOneWidget);
    Navigator.of(t.element(find.byType(PortfolioPage))).pop();
    await settleReal(t, rounds: 3);
    expect(find.text('Étudiante Essai'), findsWidgets);
    await fermer(t);
  });

  testWidgets('écran réparti en colonnes : ses boutons répondent toujours', (t) async {
    final r = await ouvrir(t, '148-1');
    expect(find.byKey(const ValueKey('ecran-en-colonnes')), findsOneWidget);
    await t.tap(find.text('Langue et affichage'));
    await settleReal(t, rounds: 3);
    expect(adresse(r), '/s/149');
    await fermer(t);
  });
  testWidgets('discussion : liste et messages côte à côte ; formulaire long sur deux colonnes', (t) async {
    final r = await ouvrir(t, '53');
    expect(find.text('Messages'), findsWidgets);
    expect(find.text('Conversation'), findsOneWidget);
    expect(find.textContaining('Choisissez une conversation'), findsOneWidget);
    r.go('/s/218');
    await settleReal(t, rounds: 4);
    expect(find.byKey(const ValueKey('ecran-en-colonnes')), findsOneWidget);
    await t.enterText(find.byType(TextField).first, 'Lampe');
    await t.pump();
    expect(find.text('Lampe'), findsOneWidget);
    await fermer(t);
  });
}
