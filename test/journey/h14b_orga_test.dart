import 'dart:typed_data';
import 'package:boutik_ecole/figma/live/need_media.dart';
import 'package:boutik_ecole/figma/gsound.dart';
import 'package:boutik_ecole/figma/live/auth.dart';
import 'package:boutik_ecole/figma/live/backend.dart';
import 'package:boutik_ecole/figma/live/company_indicators.dart';
import 'package:boutik_ecole/figma/live/dossier_pages.dart';
import 'package:boutik_ecole/figma/live/lists.dart';
import 'package:boutik_ecole/figma/live/lots.dart' show myNeedsDialog;
import 'package:boutik_ecole/figma/live/need_pages.dart';
import 'package:boutik_ecole/figma/live/tp_ui.dart' show TpSelect;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart' hide testWidgets;
import 'package:flutter_test/flutter_test.dart' as ft show testWidgets;
import 'package:go_router/go_router.dart';

import '../helpers/fake_supabase.dart';

/// Chaque test démonte l'arbre puis laisse expirer les minuteries de la connexion HTTP (sinon « Timer is still pending » et les tests suivants héritent d'une connexion morte).
void testWidgets(String name, Future<void> Function(WidgetTester) body) => ft.testWidgets(name, (t) async {
      await body(t);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 60));
    });

/// H14b · lot ORGA : filières de l'IUT, « Mes besoins » (page, archivage, compteur d'objectif), publication avec médias, dossier de mission,
/// indicateurs d'organisation.
const _newId = '22222222-2222-4222-8222-222222222222';

Map<String, dynamic> _need(String id, String status, {String title = 'Besoin', int target = 1, int reached = 0, int pending = 0, String reason = '', List<Map<String, dynamic>> media = const [], List<Map<String, dynamic>> proposals = const []}) => {
      'id': id, 'number': 'BES-$id', 'title': title, 'description': 'Description du besoin $id', 'status': status, 'target_count': target, 'reached': reached, 'pending': pending,
      'archive_reason': reason, 'media': media, 'proposals': proposals, 'milestones': const <Map<String, dynamic>>[], 'category': '', 'filiere': '',
    };

void main() {
  late FakeSupabase srv;
  const compte = Account(name: 'Org Test', phone: '', email: 'org@example.test', password: '', role: 2, serverId: FakeSupabase.userId);

  setUpAll(() async {
    srv = await FakeSupabase.start();
    await srv.initSupabase();
  });
  tearDownAll(() => srv.close());
  setUp(() {
    GAnim.enabled = false;
    Backend.ready = true;
    srv.calls.clear();
    srv.rpc.clear();
    srv.tables.clear();
    srv.failRpc.clear();
  });
  tearDown(() => Backend.ready = false);

  Widget app(Widget home) => ProviderScope(overrides: [initialAccountProvider.overrideWithValue(compte)], child: MaterialApp(home: home));

  Widget opener(Widget page) => app(Builder(builder: (c) => Scaffold(body: Center(child: TextButton(onPressed: () => Navigator.of(c).push(MaterialPageRoute<bool>(builder: (_) => page)), child: const Text('ouvrir'))))));

  void phone(WidgetTester t, {double h = 2600}) {
    t.view.physicalSize = Size(390, h);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
  }

  Finder field(String label) => find.descendant(of: find.ancestor(of: find.text(label), matching: find.byType(Column)).first, matching: find.byType(TextField));
  List<FakeCall> rpcCalls(String fn) => srv.calls.where((c) => c.kind == 'rpc' && c.name == fn).toList();

  group('F-016 : filières et catégories (affiche du concours, image 12)', () {
    test('19 filières réparties en 3 mentions (6 + 9 + 4), chacune avec son sigle et au moins 10 catégories', () {
      expect(iutFilieres.length, 19);
      expect(iutMentions.map((m) => (m.$1, m.$3.length)).toList(), [('MTT', 6), ('MTI', 9), ('MTIN', 4)]);
      expect(iutMentions.expand((m) => m.$3).toSet(), iutFilieres.toSet());
      for (final f in iutFilieres) {
        expect(iutMentionOf(f), isNotEmpty, reason: f);
        expect(iutFiliereCodes[f], isNotEmpty, reason: f);
        final cats = portfolioCategoriesByField[f];
        expect(cats, isNotNull, reason: f);
        expect(cats!.length, greaterThanOrEqualTo(10), reason: f);
        expect(cats.toSet().length, cats.length, reason: 'doublon dans $f');
      }
      expect(portfolioCategoriesByField.keys.toSet(), iutFilieres.toSet());
    });

    test('libellé « mention · filière » et retour au nom de la filière', () {
      for (final f in iutFilieres) {
        expect(iutFiliereFromLabel('${iutMentionOf(f)} · $f'), f);
      }
      expect(iutFilieresLabelled().first, 'MTT · Génie Logistique & Transport');
      expect(iutFiliereFromLabel('Filière libre'), 'Filière libre');
    });
  });

  group('Mes besoins : vraie page', () {
    testWidgets('la route /mes-besoins ouvre la page, la flèche retour revient à l’écran précédent', (t) async {
      phone(t);
      srv.rpc['needs_overview'] = (_) => {'can_decide': true, 'needs': [_need('n1', 'published', title: 'Application mobile')]};
      final router = GoRouter(routes: [
        GoRoute(path: '/', builder: (_, _) => Scaffold(body: Consumer(builder: (c, ref, _) => TextButton(onPressed: () => myNeedsDialog(c, ref), child: const Text('menu')))),),
        GoRoute(path: '/mes-besoins', builder: (_, _) => const MyNeedsPage()),
      ]);
      await t.pumpWidget(ProviderScope(overrides: [initialAccountProvider.overrideWithValue(compte)], child: MaterialApp.router(routerConfig: router)));
      await t.tap(find.text('menu'));
      await settleReal(t);
      expect(find.text('Mes besoins'), findsOneWidget);
      expect(find.text('Application mobile'), findsOneWidget);
      expect(find.bySemanticsLabel('Retour'), findsOneWidget);
      await t.tap(find.bySemanticsLabel('Retour'));
      await settleReal(t);
      expect(find.text('menu'), findsOneWidget);
      expect(find.text('Mes besoins'), findsNothing);
    });

    testWidgets('compteur d’objectif, onglets En cours / Archivés, médias joints', (t) async {
      phone(t);
      srv.rpc['needs_overview'] = (_) => {
            'can_decide': true,
            'needs': [
              _need('n1', 'published', title: 'Application mobile'),
              _need('n2', 'published', title: 'Recrutement de cinq stagiaires', target: 5, reached: 2, pending: 1, media: [{'id': 'md1', 'kind': 'link', 'path': 'https://exemple.test/prototype', 'name': ''}]),
              _need('n3', 'draft', title: 'Logo en cours'),
              _need('n4', 'expired', title: 'Ancien besoin'),
              _need('n5', 'completed', title: 'Besoin terminé', target: 2, reached: 2, reason: 'goal_reached'),
            ],
          };
      await t.pumpWidget(app(const MyNeedsPage()));
      await settleReal(t);
      expect(find.text('En cours (3)'), findsOneWidget);
      expect(find.text('Archivés (2)'), findsOneWidget);
      expect(find.text('2 déjà atteints sur 5 personnes'), findsOneWidget);
      expect(find.text('Objectif : 1 personne'), findsOneWidget);
      expect(find.text('1 proposition en attente'), findsOneWidget);
      expect(find.text('https://exemple.test/prototype'), findsOneWidget);
      expect(find.text('Ancien besoin'), findsNothing);
      await t.tap(find.text('Archivés (2)'));
      await t.pump();
      expect(find.text('Ancien besoin'), findsOneWidget);
      expect(find.text('Échéance dépassée · archivé'), findsOneWidget);
      expect(find.text('Republier avec une nouvelle date'), findsOneWidget);
      expect(find.text('Objectif atteint'), findsOneWidget);
      expect(find.text('2 déjà atteints sur 2 personnes'), findsOneWidget);
      expect(find.text('Application mobile'), findsNothing);
    });

    testWidgets('retrait et clôture archivent ; un brouillon sans proposition est réellement supprimé, après confirmation', (t) async {
      phone(t);
      srv.rpc['needs_overview'] = (_) => {
            'can_decide': true,
            'needs': [_need('n1', 'published', title: 'Application mobile'), _need('n2', 'published', title: 'Collectif', target: 5, reached: 2), _need('n3', 'draft', title: 'Logo en cours')],
          };
      srv.rpc['need_archive'] = (_) => {'ok': true};
      await t.pumpWidget(app(const MyNeedsPage()));
      await settleReal(t);
      expect(find.text('Retirer le besoin'), findsOneWidget);
      expect(find.text('Clôturer le besoin'), findsOneWidget);
      expect(find.text('Supprimer le brouillon'), findsOneWidget);

      await t.tap(find.text('Retirer le besoin'));
      await t.pumpAndSettle();
      expect(find.text('Retirer ce besoin ?'), findsOneWidget);
      await t.tap(find.text('Garder'));
      await t.pumpAndSettle();
      expect(rpcCalls('need_archive'), isEmpty);
      await t.tap(find.text('Retirer le besoin'));
      await t.pumpAndSettle();
      await t.tap(find.text('Retirer'));
      await settleReal(t);
      expect(rpcCalls('need_archive').single.args, containsPair('p_id', 'n1'));
      expect(rpcCalls('need_archive').single.args, containsPair('p_mode', 'withdraw'));

      srv.rpc['need_delete'] = (_) => const <String>[];
      await t.tap(find.text('Supprimer le brouillon'));
      await t.pumpAndSettle();
      expect(find.text('Supprimer définitivement ?'), findsOneWidget);
      await t.tap(find.text('Supprimer'));
      await settleReal(t);
      expect(rpcCalls('need_delete').single.args, containsPair('p_id', 'n3'));

      await t.tap(find.text('Clôturer le besoin'));
      await t.pumpAndSettle();
      await t.tap(find.text('Clôturer'));
      await settleReal(t);
      expect(rpcCalls('need_archive').last.args, containsPair('p_id', 'n2'));
      expect(rpcCalls('need_archive').last.args, containsPair('p_mode', 'close'));
      expect(srv.calls.where((c) => c.kind == 'write'), isEmpty);
    });

    testWidgets('refus du serveur : message honnête, aucun faux succès', (t) async {
      phone(t);
      srv.rpc['needs_overview'] = (_) => {'can_decide': true, 'needs': [_need('n1', 'published', title: 'Application mobile')]};
      srv.rpc['need_archive'] = (_) => throw const FakeRpcError('Seul le propriétaire peut retirer ce besoin.');
      await t.pumpWidget(app(const MyNeedsPage()));
      await settleReal(t);
      await t.tap(find.text('Retirer le besoin'));
      await t.pumpAndSettle();
      await t.tap(find.text('Retirer'));
      await settleReal(t);
      expect(find.textContaining('Seul le propriétaire peut retirer'), findsOneWidget);
      expect(find.textContaining('Besoin retiré'), findsNothing);
    });

    testWidgets('lecture impossible : état d’erreur avec « Réessayer », jamais une liste inventée', (t) async {
      phone(t, h: 900);
      srv.failRpc.add('needs_overview');
      await t.pumpWidget(app(const MyNeedsPage()));
      await settleReal(t);
      expect(find.text('Lecture impossible'), findsOneWidget);
      expect(find.text('Réessayer'), findsOneWidget);
      expect(find.text('En cours (0)'), findsNothing);
    });
  });

  group('Publication d’un besoin avec médias', () {
    testWidgets('publication sans image ni vidéo : refusée avec le motif, rien n’est envoyé', (t) async {
      phone(t);
      srv.rpc['company_publish_status'] = (_) => {'can': {'need': true, 'draft': true}};
      await t.pumpWidget(opener(const NeedFormPage()));
      await t.tap(find.text('ouvrir'));
      await settleReal(t);
      await t.enterText(field('Titre du besoin *'), 'Application mobile de suivi');
      await t.enterText(field('Description (contexte, objectifs, contraintes)'), 'Une application avec tableau de bord et export des données.');
      await t.ensureVisible(field('Minimum'));
      await t.enterText(field('Minimum'), '50000');
      await t.tap(find.text('Publier'));
      await settleReal(t);
      expect(find.textContaining('Ajoutez au moins une image ou une vidéo'), findsOneWidget);
      expect(rpcCalls('save_mission'), isEmpty);
    });

    testWidgets('titre, filière, catégorie, objectif de 5 personnes et lien joint : tout est envoyé, le besoin n’est créé qu’une fois', (t) async {
      phone(t);
      srv.rpc['company_publish_status'] = (_) => {'can': {'need': true, 'draft': true}, 'needs': {'used': 1, 'max': 10}};
      srv.rpc['save_mission'] = (_) => _newId;
      srv.rpc['need_set_details'] = (_) => {'ok': true};
      srv.rpc['need_media_add'] = (_) => _newId;
      await t.pumpWidget(opener(const NeedFormPage()));
      await t.tap(find.text('ouvrir'));
      await settleReal(t);
      expect(find.text('Besoins publiés : 1 sur 10.'), findsOneWidget);

      await t.enterText(field('Titre du besoin *'), 'Application mobile de suivi');
      await t.enterText(field('Description (contexte, objectifs, contraintes)'), 'Une application avec tableau de bord et export des données.');
      await t.enterText(field('Nombre de personnes recherchées (vide : une seule)'), '5');

      await t.tap(find.text('Aucune filière précise'));
      await t.pumpAndSettle();
      await t.tap(find.text('MTIN · Génie Informatique'));
      await t.pumpAndSettle();
      expect(find.textContaining('Mention MTIN'), findsOneWidget);
      await t.tap(find.descendant(of: find.widgetWithText(TpSelect, 'Catégorie'), matching: find.byIcon(Icons.keyboard_arrow_down_rounded)));
      await t.pumpAndSettle();
      await t.tap(find.text('Application mobile').last);
      await t.pumpAndSettle();

      await t.tap(find.bySemanticsLabel('Ajouter un lien'));
      await t.pumpAndSettle();
      await t.enterText(find.widgetWithText(TextField, 'Adresse (https://…)'), 'https://exemple.test/prototype');
      await t.tap(find.text('Ajouter'));
      await t.pumpAndSettle();
      expect(find.text('https://exemple.test/prototype'), findsOneWidget);
      expect(find.textContaining('sera envoyé à l’enregistrement'), findsOneWidget);

      await t.ensureVisible(field('Minimum'));
      await t.enterText(field('Minimum'), '50000');
      await t.tap(find.text('Brouillon'));
      await settleReal(t);
      await settleReal(t, rounds: 12); // trois appels successifs : enregistrement, détails, média
      final save = rpcCalls('save_mission').single.args;
      expect(save, containsPair('p_title', 'Application mobile de suivi'));
      expect(save, containsPair('p_publish', false));
      final details = rpcCalls('need_set_details').single.args;
      expect(details, containsPair('p_mission', _newId));
      expect(details, containsPair('p_filiere', 'Génie Informatique'));
      expect(details, containsPair('p_category', 'Application mobile'));
      expect(details, containsPair('p_target', 5));
      final media = rpcCalls('need_media_add').single.args;
      expect(media, containsPair('p_kind', 'link'));
      expect(media, containsPair('p_path', 'https://exemple.test/prototype'));
      expect(find.text('ouvrir'), findsOneWidget);
    });

    testWidgets('média refusé par le serveur : le besoin est enregistré, la page reste ouverte avec le motif, et un second essai ne crée pas de doublon', (t) async {
      phone(t);
      srv.rpc['company_publish_status'] = (_) => {'can': {'need': true, 'draft': true}};
      srv.rpc['save_mission'] = (_) => _newId;
      var fail = true;
      srv.rpc['need_media_add'] = (_) {
        if (fail) throw const FakeRpcError('Ce lien n’est pas accepté.');
        return _newId;
      };
      await t.pumpWidget(opener(const NeedFormPage()));
      await t.tap(find.text('ouvrir'));
      await settleReal(t);
      await t.enterText(field('Titre du besoin *'), 'Application mobile de suivi');
      await t.enterText(field('Description (contexte, objectifs, contraintes)'), 'Une application avec tableau de bord et export des données.');
      await t.tap(find.bySemanticsLabel('Ajouter un lien'));
      await t.pumpAndSettle();
      await t.enterText(find.widgetWithText(TextField, 'Adresse (https://…)'), 'https://exemple.test/x');
      await t.tap(find.text('Ajouter'));
      await t.pumpAndSettle();
      await t.ensureVisible(field('Minimum'));
      await t.enterText(field('Minimum'), '50000');
      await t.tap(find.text('Brouillon'));
      await settleReal(t);
      expect(find.textContaining('Ce lien n’est pas accepté.'), findsOneWidget);
      expect(find.text('Publier un besoin'), findsOneWidget);
      await t.pumpAndSettle(const Duration(seconds: 4));
      fail = false;
      await t.tap(find.text('Brouillon'));
      await settleReal(t, rounds: 12);
      expect(rpcCalls('save_mission').last.args, containsPair('p_id', _newId));
      expect(find.text('ouvrir'), findsOneWidget);
    });

    testWidgets('publication avec une image : brouillon d’abord ; si l’image n’arrive pas, rien n’est mis en ligne', (t) async {
      phone(t);
      srv.rpc['company_publish_status'] = (_) => {'can': {'need': true, 'draft': true}};
      srv.rpc['save_mission'] = (_) => _newId;
      var panne = true;
      srv.rpc['need_media_add'] = (_) {
        if (panne) throw const FakeRpcError('Envoi refusé.');
        return _newId;
      };
      final avant = pickNeedMedia;
      addTearDown(() => pickNeedMedia = avant);
      pickNeedMedia = (_, _) async => PendingNeedMedia.file('image', 'photo.png', Uint8List.fromList([1, 2, 3]), 'image/png');
      await t.pumpWidget(opener(const NeedFormPage()));
      await t.tap(find.text('ouvrir'));
      await settleReal(t);
      await t.enterText(field('Titre du besoin *'), 'Application mobile de suivi');
      await t.enterText(field('Description (contexte, objectifs, contraintes)'), 'Une application avec tableau de bord et export des données.');
      await t.ensureVisible(find.bySemanticsLabel('Ajouter : image'));
      await t.tap(find.bySemanticsLabel('Ajouter : image'));
      await t.pumpAndSettle();
      await t.ensureVisible(field('Minimum'));
      await t.enterText(field('Minimum'), '50000');
      await t.tap(find.text('Publier'));
      await settleReal(t, rounds: 12);
      expect([for (final c in rpcCalls('save_mission')) c.args['p_publish']], [false]);
      expect(find.textContaining('le besoin reste en brouillon'), findsOneWidget);
      await t.pumpAndSettle(const Duration(seconds: 6));

      panne = false;
      await t.tap(find.text('Publier'));
      await settleReal(t, rounds: 20);
      expect([for (final c in rpcCalls('save_mission')) c.args['p_publish']], [false, false, true]);
      expect(find.text('ouvrir'), findsOneWidget);
    });

    testWidgets('lien sans https : refusé avant tout envoi', (t) async {
      phone(t);
      srv.rpc['company_publish_status'] = (_) => {'can': {'need': true, 'draft': true}};
      await t.pumpWidget(app(const NeedFormPage()));
      await settleReal(t);
      await t.tap(find.bySemanticsLabel('Ajouter un lien'));
      await t.pumpAndSettle();
      await t.enterText(find.widgetWithText(TextField, 'Adresse (https://…)'), 'http://exemple.test');
      await t.tap(find.text('Ajouter'));
      await t.pumpAndSettle();
      expect(find.textContaining('Lien invalide'), findsOneWidget);
      expect(rpcCalls('need_media_add'), isEmpty);
    });
  });

  group('Dossier de mission : pages', () {
    testWidgets('liste des dossiers, puis dossier : messages, envoi d’un message', (t) async {
      phone(t, h: 1400);
      final dossier = {
        'mission': {'id': 'm1', 'number': 'MIS-0001', 'title': 'Site vitrine', 'status': 'in_progress', 'role': 'client', 'counterpart': 'Awa Test'},
        'messages': [{'mine': false, 'sender_name': 'Awa Test', 'body': 'Bonjour, voici ma première version.', 'created_at': '2026-12-01T10:00:00Z'}],
        'files': const <Map<String, dynamic>>[],
        'can_write': true,
      };
      srv.rpc['my_dossiers'] = (_) => [{'id': 'm1', 'number': 'MIS-0001', 'title': 'Site vitrine', 'status': 'in_progress', 'role': 'client', 'counterpart': 'Awa Test', 'messages': 1}];
      srv.rpc['mission_dossier'] = (_) => dossier;
      srv.rpc['send_mission_message'] = (_) => _newId;
      await t.pumpWidget(app(const MissionDossiersPage()));
      await settleReal(t);
      expect(find.text('Dossiers de mission'), findsOneWidget);
      expect(find.text('Site vitrine'), findsOneWidget);
      expect(find.textContaining('Prestataire : Awa Test'), findsOneWidget);

      await t.pumpWidget(app(const MissionDossierPage(missionId: 'm1')));
      await settleReal(t);
      expect(find.text('Dossier MIS-0001'), findsOneWidget);
      expect(find.text('Bonjour, voici ma première version.'), findsOneWidget);
      await t.tap(find.text('Envoyer'));
      await t.pump();
      expect(find.text('Écrivez un message avant d’envoyer.'), findsOneWidget);
      expect(rpcCalls('send_mission_message'), isEmpty);
      await t.pumpAndSettle(const Duration(seconds: 4));
      await t.enterText(field('Votre message'), 'Merci, je regarde.');
      await t.tap(find.text('Envoyer'));
      await settleReal(t);
      expect(rpcCalls('send_mission_message').single.args, containsPair('p_body', 'Merci, je regarde.'));
      expect(rpcCalls('send_mission_message').single.args, containsPair('p_mission', 'm1'));
    });

    testWidgets('dossier refusé : message du serveur affiché, pas de dossier inventé ; aucun dossier : état vide expliqué', (t) async {
      phone(t, h: 900);
      srv.rpc['mission_dossier'] = (_) => throw const FakeRpcError('Dossier introuvable.');
      await t.pumpWidget(app(const MissionDossierPage(missionId: 'm9')));
      await settleReal(t);
      expect(find.text('Dossier indisponible'), findsOneWidget);
      expect(find.textContaining('Dossier introuvable'), findsOneWidget);
      expect(find.text('Envoyer'), findsNothing);

      srv.rpc['my_dossiers'] = (_) => const <Map<String, dynamic>>[];
      await t.pumpWidget(app(const MissionDossiersPage()));
      await settleReal(t);
      expect(find.text('Aucun dossier'), findsOneWidget);
    });
  });

  group('Indicateurs d’organisation (F-030)', () {
    test('seules les rubriques renvoyées par le serveur sont affichées, aucune valeur d’exemple', () {
      expect(companyIndicatorStats(const {}), isEmpty);
      final s = companyIndicatorStats(const {'stages_filled': 3, 'jobs_filled': 0, 'missions_given': 7, 'collaborations': 2});
      expect(s, [('Stages pourvus', 3), ('Emplois pourvus', 0), ('Missions confiées', 7), ('Collaborations', 2)]);
    });

    test('lecture par la fonction serveur company_indicators ; erreur propagée', () async {
      srv.rpc['company_indicators'] = (a) => {'stages_filled': 4, 'owner': a['p_owner']};
      final c = ProviderContainer();
      addTearDown(c.dispose);
      final d = await c.read(companyIndicatorsProvider('').future);
      expect(d!['stages_filled'], 4);
      expect(d['owner'], isNull);
      final e = await c.read(companyIndicatorsProvider('abc').future);
      expect(e!['owner'], 'abc');
      srv.failRpc.add('company_indicators');
      final c2 = ProviderContainer();
      addTearDown(c2.dispose);
      await expectLater(c2.read(companyIndicatorsProvider('x').future), throwsA(anything));
    });
  });
}
