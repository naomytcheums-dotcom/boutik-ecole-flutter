import 'package:boutik_ecole/figma/g/g_179.dart';
import 'package:boutik_ecole/figma/g/g_49.dart';
import 'package:boutik_ecole/figma/live/backend.dart';
import 'package:boutik_ecole/figma/live/economie_page.dart';
import 'package:boutik_ecole/figma/live/guide_data.dart';
import 'package:boutik_ecole/figma/live/guide_pages.dart';
import 'package:boutik_ecole/figma/live/tour.dart';
import 'package:boutik_ecole/figma/registry.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/render.dart';

/// H14b guide : Économie de données honnête (F-011), guide exact et pages « comment faire » (F-042/F-043), visite guidée (F-044), aide (F-045).
void main() {
  tearDown(() => Backend.ready = false);

  group('données du guide', () {
    test('chaque filtre a des sujets et chaque aperçu d\'étape est un écran du manifeste', () {
      for (final c in guideCategoryNames) {
        expect(guideTopicsOf(c), isNotEmpty, reason: c);
      }
      for (final t in guideTopics) {
        expect(t.steps, isNotEmpty, reason: t.id);
        for (final s in t.steps) {
          if (s.screen != null) expect(gBuilders.containsKey(s.screen), isTrue, reason: '${t.id} : écran ${s.screen}');
        }
        if (!t.target.startsWith('/') && !t.target.startsWith('faq:')) expect(gBuilders.containsKey(t.target), isTrue, reason: '${t.id} : cible ${t.target}');
      }
    });

    test('recherche : mot entier, accents ignorés, jamais de résultat inventé', () {
      final e = guideEntries();
      expect(searchEntries(e, 'mot de passe').first.ref, 'motdepasse');
      expect(searchEntries(e, 'Hackathon').map((h) => h.ref), contains('hackathon'));
      expect(searchEntries(e, 'opportunites').isEmpty, isFalse);
      expect(searchEntries(e, 'zzqxw'), isEmpty);
      expect(searchEntries(e, 'a'), isEmpty);
    });

    test('ressources : seules les adresses https publiées par l\'administration sont affichées', () {
      final cms = [
        {'kind': 'page', 'active': true, 'title': 'Guide vidéo — Parrainer un ami', 'body': 'https://youtu.be/dQw4w9WgXcQ\nMa vidéo | https://www.youtube.com/watch?v=abcdefghijk\nhttp://non-securise.example\npas une adresse'},
        {'kind': 'page', 'active': false, 'title': 'Guide lien — Parrainer un ami', 'body': 'https://exemple.org/inactif'},
        {'kind': 'page', 'active': true, 'title': 'Guide lien — Contacter le support', 'body': 'https://exemple.org/aide'},
      ];
      final r = parseGuideResources(cms, 'Parrainer un ami');
      expect(r.map((x) => x.url), ['https://youtu.be/dQw4w9WgXcQ', 'https://www.youtube.com/watch?v=abcdefghijk']);
      expect(r.every((x) => x.isVideo), isTrue);
      expect(r.last.title, 'Ma vidéo');
      expect(parseGuideResources(null, 'Parrainer un ami'), isEmpty);
      expect(parseGuideResources(cms, 'Hackathon'), isEmpty);
    });
  });

  group('Économie de données : états réels', () {
    const on = {'data_saver': true, 'low_images': true, 'wifi_video': true, 'wifi_sync': true, 'sync_never': false};

    EcoState st(List<EcoModel> m, String key) => m.firstWhere((x) => x.key == key).state;

    test('Wi-Fi : les réglages « réseau mobile » attendent, ils ne prétendent pas être actifs', () {
      final m = ecoModels(on, cellular: false, networkKnown: true);
      expect(st(m, 'data_saver'), EcoState.active);
      expect(st(m, 'low_images'), EcoState.waiting);
      expect(st(m, 'wifi_video'), EcoState.waiting);
      expect(st(m, 'wifi_sync'), EcoState.waiting);
    });

    test('données mobiles : ils sont réellement actifs', () {
      final m = ecoModels(on, cellular: true, networkKnown: true);
      expect(st(m, 'low_images'), EcoState.active);
      expect(st(m, 'wifi_video'), EcoState.active);
      expect(st(m, 'wifi_sync'), EcoState.active);
    });

    test('mode économie coupé : images sans effet ; « jamais » prime sur la synchronisation', () {
      final m = ecoModels({...on, 'data_saver': false, 'sync_never': true}, cellular: true, networkKnown: true);
      expect(st(m, 'low_images'), EcoState.noEffect);
      expect(st(m, 'wifi_sync'), EcoState.noEffect);
      expect(st(m, 'sync_never'), EcoState.active);
    });

    test('réseau non détectable : le dit au lieu de présumer', () {
      final m = ecoModels(on, cellular: false, networkKnown: false);
      expect(m.firstWhere((x) => x.key == 'wifi_video').detail, contains('pas détectable'));
    });
  });

  group('écrans', () {
    testWidgets('Économie : flèche retour présente dès la première image, textes sélectionnables, cinq réglages', (t) async {
      SharedPreferences.setMockInitialValues({});
      t.view.physicalSize = const Size(390, 2400);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(const ProviderScope(child: MaterialApp(home: EconomieDonneesLive())));
      expect(find.byIcon(Icons.arrow_back), findsOneWidget);
      await t.pumpAndSettle();
      expect(find.byIcon(Icons.arrow_back), findsOneWidget);
      expect(find.byType(SelectableText), findsWidgets);
      expect(find.textContaining('Mode économie de données'), findsOneWidget);
      expect(find.textContaining('Ne jamais synchroniser'), findsOneWidget);
      expect(find.textContaining('n’est pas mesurée'), findsOneWidget);
    });

    testWidgets('recherche d\'aide : répond à la frappe, ouvre la page « comment faire » avec retour, et dit « aucun résultat » sinon', (t) async {
      SharedPreferences.setMockInitialValues({});
      await t.pumpWidget(ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: Column(children: [
              const SizedBox(height: 48, width: 342, child: HelpSearchField(hint: 'Rechercher')),
              const Expanded(child: HelpSearchResults()),
            ]),
          ),
        ),
      ));
      await t.enterText(find.byKey(const ValueKey('aide-recherche')), 'parrain');
      await t.pump();
      expect(find.byKey(const ValueKey('aide-resultat-0')), findsOneWidget);
      expect(find.text('Parrainer un ami'), findsWidgets);
      await t.tap(find.byKey(const ValueKey('aide-resultat-0')));
      await t.pumpAndSettle();
      expect(find.text('Comment faire · Débuter'), findsOneWidget);
      expect(find.text('Les étapes'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back), findsOneWidget);
      await t.tap(find.byIcon(Icons.arrow_back));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const ValueKey('aide-recherche')), 'zzqxw');
      await t.pump();
      expect(find.textContaining('Aucun résultat'), findsOneWidget);
    });

    testWidgets('guide connecté (179) : flèche retour dessinée dès l\'ouverture, un sujet mène à sa page d\'explication', (t) async {
      SharedPreferences.setMockInitialValues({});
      Backend.ready = true;
      t.view.physicalSize = const Size(390, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(ProviderScope(child: MaterialApp(home: Scaffold(body: SizedBox(width: 390, height: 844, child: const G_179())))));
      expect(find.byKey(const ValueKey('fleche-retour')), findsOneWidget);
      await t.pump(const Duration(milliseconds: 300));
      await t.tap(find.byKey(const ValueKey('guide-sujet-dossier')));
      await t.pumpAndSettle();
      expect(find.text('Comment faire · Débuter'), findsOneWidget);
    });

    testWidgets('aide connectée (49) : flèche retour et bannière avec décor', (t) async {
      SharedPreferences.setMockInitialValues({});
      Backend.ready = true;
      t.view.physicalSize = const Size(390, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await loadAppFonts();
      await t.pumpWidget(ProviderScope(child: MaterialApp(home: Scaffold(body: SizedBox(width: 390, height: 844, child: const G_49())))));
      expect(find.byKey(const ValueKey('fleche-retour')), findsOneWidget);
      expect(find.byKey(const ValueKey('aide-recherche')), findsOneWidget);
    });
  });

  group('visite guidée', () {
    Widget host() => ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: Column(children: const [
                SizedBox(height: 60, child: TourAnchor(id: 'home.search', child: SizedBox.expand())),
                SizedBox(height: 60, child: TourAnchor(id: 'home.hero', child: SizedBox.expand())),
                SizedBox(height: 60, child: TourAnchor(id: 'nav.kela', child: SizedBox.expand())),
              ]),
            ),
          ),
        );

    testWidgets('pointeur et fenêtre sur les éléments réels, étapes sautées si absentes, vue enregistrée à la fin', (t) async {
      SharedPreferences.setMockInitialValues({});
      await t.pumpWidget(host());
      final ctx = t.element(find.byType(Scaffold));
      final started = GuidedTour.start(ctx, goHome: false);
      await t.pump(const Duration(milliseconds: 200));
      await started;
      await t.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const ValueKey('visite-fenetre')), findsOneWidget);
      expect(find.byKey(const ValueKey('visite-main')), findsOneWidget);
      expect(find.text('Étape 1 sur 3'), findsOneWidget);
      expect(find.text('Rechercher'), findsOneWidget);
      expect(await GuidedTour.seen(), isFalse);
      await t.tap(find.byKey(const ValueKey('visite-suivant')));
      await t.pump(const Duration(milliseconds: 300));
      expect(find.text('Étape 2 sur 3'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('visite-precedent')));
      await t.pump(const Duration(milliseconds: 300));
      expect(find.text('Étape 1 sur 3'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('visite-suivant')));
      await t.pump(const Duration(milliseconds: 300));
      await t.tap(find.byKey(const ValueKey('visite-suivant')));
      await t.pump(const Duration(milliseconds: 300));
      expect(find.text('Terminer'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('visite-suivant')));
      await t.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const ValueKey('visite-fenetre')), findsNothing);
      expect(GuidedTour.active, isFalse);
      expect(await GuidedTour.seen(), isTrue);
    });

    testWidgets('quitter ferme sans marquer la visite comme terminée', (t) async {
      SharedPreferences.setMockInitialValues({});
      await t.pumpWidget(host());
      final started = GuidedTour.start(t.element(find.byType(Scaffold)), goHome: false);
      await t.pump(const Duration(milliseconds: 200));
      await started;
      await t.pump(const Duration(milliseconds: 300));
      await t.tap(find.byKey(const ValueKey('visite-quitter')));
      await t.pump(const Duration(milliseconds: 300));
      expect(GuidedTour.active, isFalse);
      expect(await GuidedTour.seen(), isFalse);
    });
  });
}
