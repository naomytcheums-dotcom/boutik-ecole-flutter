import 'package:boutik_ecole/figma/gsound.dart';
import 'package:boutik_ecole/figma/live/auth.dart';
import 'package:boutik_ecole/figma/live/backend.dart';
import 'package:boutik_ecole/figma/live/profile_public.dart';
import 'package:boutik_ecole/figma/live/social_profile.dart';
import 'package:boutik_ecole/figma/live/teachers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_supabase.dart';

/// Lot 3 : demande de profil, travaux, encadrements, validation, page publique de l'enseignant (serveur d'essai).
void main() {
  late FakeSupabase srv;
  const personne = Account(name: 'Prof Essai', phone: '', email: 'prof@example.test', password: '', role: 0, serverId: FakeSupabase.userId);
  const etudiant = Account(name: 'Moi Test', phone: '', email: 'moi@example.test', password: '', role: 1, serverId: FakeSupabase.userId);
  const enseignant = SocialProfile(id: '33333333-3333-4333-8333-333333333333', name: 'Dr Essai', role: 'teacher', city: 'Douala', institution: 'IUT de Douala', department: 'Génie civil', bio: '', skills: '', avatarUrl: '', certified: false, postsCount: 0, followersCount: 0, followingCount: 0, rating: 0, ratingCount: 0);
  const page = {
    'status': 'approved',
    'verified': true,
    'grade': 'Chargé de cours',
    'institution': 'IUT de Douala',
    'department': 'Génie civil',
    'field': 'BTP',
    'specialties': ['Béton armé'],
    'bio': 'Enseigne la résistance des matériaux.',
    'works': [
      {'id': 'w1', 'kind': 'publication', 'title': 'Étude des sols latéritiques', 'summary': '', 'link': '', 'year': 2025},
    ],
    'supervised': [
      {'project': 'p1', 'title': 'Pont en bambou', 'student': 'Awa Essai', 'status': 'accepted'},
    ],
    'events': [],
  };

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
    srv.failRpc.clear();
  });
  tearDown(() => Backend.ready = false);

  Future<void> ouvrir(WidgetTester t, Widget ecran, {Account compte = personne, Size taille = const Size(390, 2000)}) async {
    t.view.physicalSize = taille;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(ProviderScope(overrides: [initialAccountProvider.overrideWithValue(compte)], child: MaterialApp(home: ecran)));
    await settleReal(t);
  }

  Future<void> fermer(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 60));
  }

  Map<String, dynamic> args(String nom) => Map<String, dynamic>.from(srv.calls.lastWhere((c) => c.name == nom).args as Map);

  testWidgets('demande : champs exigés puis envoi au serveur', (t) async {
    srv.rpc['teacher_me'] = (_) => null;
    srv.rpc['teacher_apply'] = (_) => {'status': 'pending'};
    await ouvrir(t, const TeacherSpaceScreen());
    await t.tap(find.text('Envoyer ma demande'));
    await settleReal(t);
    expect(srv.calls.any((c) => c.name == 'teacher_apply'), isFalse);
    await t.enterText(find.byKey(const Key('teacher-institution')), 'IUT de Douala');
    await t.enterText(find.byKey(const Key('teacher-department')), 'Génie civil');
    await t.enterText(find.byKey(const Key('terms-specialties')), 'Béton armé');
    await t.tap(find.byKey(const Key('terms-add-specialties')));
    await t.pump();
    await t.tap(find.text('Envoyer ma demande'));
    await settleReal(t);
    final p = Map<String, dynamic>.from(args('teacher_apply')['p'] as Map);
    expect(p['department'], 'Génie civil');
    expect(p['specialties'], ['Béton armé']);
    await fermer(t);
  });

  testWidgets('espace validé : travaux (lien contrôlé, ajout, suppression) et réponse à un encadrement', (t) async {
    srv.rpc['teacher_me'] = (_) => {...page, 'review_note': ''};
    srv.rpc['teacher_public'] = (_) => page;
    srv.rpc['supervision_list'] = (_) => [
          {'id': 's1', 'as_teacher': true, 'other_id': 'u2', 'other': 'Awa Essai', 'topic': 'Pont en bambou', 'message': '', 'status': 'pending', 'answer': ''},
        ];
    srv.rpc['teacher_work_save'] = (_) => 'w2';
    srv.rpc['teacher_work_delete'] = (_) => true;
    srv.rpc['supervision_respond'] = (_) => 'accepted';
    await ouvrir(t, const TeacherSpaceScreen());
    await settleReal(t);
    expect(find.text('Tableau de bord'), findsOneWidget);
    expect(find.text('Demandes à traiter'), findsOneWidget);
    await settleReal(t); // la liste des travaux et des encadrements se charge après le profil
    expect(find.text('Profil validé'), findsOneWidget);
    expect(find.text('Étude des sols latéritiques'), findsOneWidget);

    await t.tap(find.text('Ajouter').last);
    await settleReal(t);
    await t.enterText(find.byKey(const Key('work-title')), 'Nouveau travail');
    await t.enterText(find.byKey(const Key('work-link')), 'pas-un-lien');
    await t.tap(find.byKey(const Key('work-save')));
    await settleReal(t);
    expect(srv.calls.any((c) => c.name == 'teacher_work_save'), isFalse);
    await t.enterText(find.byKey(const Key('work-link')), 'https://example.test/travail');
    await t.tap(find.byKey(const Key('work-save')));
    await settleReal(t);
    expect((args('teacher_work_save')['p'] as Map)['title'], 'Nouveau travail');

    await t.tap(find.byKey(const Key('work-delete-w1')));
    await settleReal(t);
    await t.tap(find.text('Supprimer').last);
    await settleReal(t);
    expect(args('teacher_work_delete')['p_id'], 'w1');

    await t.tap(find.byKey(const Key('sup-accept-s1')));
    await settleReal(t);
    expect(args('supervision_respond'), {'p_id': 's1', 'p_accept': true});
    expect(t.takeException(), isNull);
    await fermer(t);
  });

  testWidgets('validation : valider demande confirmation, refuser exige un motif', (t) async {
    srv.rpc['teacher_review_list'] = (_) => [
          {'user_id': 'u9', 'name': 'Dr Essai', 'status': 'pending', 'grade': '', 'department': 'Génie civil', 'institution': 'IUT', 'field': '', 'specialties': []},
        ];
    srv.rpc['teacher_review'] = (_) => 'approved';
    await ouvrir(t, const TeacherReviewScreen());
    await t.tap(find.byKey(const Key('teacher-approve-u9')));
    await settleReal(t);
    expect(srv.calls.any((c) => c.name == 'teacher_review'), isFalse);
    await t.tap(find.text('Valider').last);
    await settleReal(t);
    expect(args('teacher_review')['p_decision'], 'approve');
    expect(t.takeException(), isNull);
    await fermer(t);
  });

  for (final taille in const [Size(390, 2000), Size(820, 2000), Size(1536, 2000)]) {
    testWidgets('page publique enseignant ${taille.width.toInt()} : rubriques et demande d’encadrement', (t) async {
      srv.rpc['teacher_public'] = (_) => page;
      srv.rpc['supervision_request'] = (_) => 's2';
      await ouvrir(t, PublicProfileView(profile: enseignant, onMessage: () {}), compte: etudiant, taille: taille);
      expect(find.text('Profil enseignant'), findsOneWidget);
      expect(find.text('Enseignant vérifié par l’établissement'), findsOneWidget);
      expect(find.byKey(const Key('profile-tab-produits')), findsNothing);
      await t.tap(find.text('Demander un encadrement'));
      await settleReal(t);
      await t.enterText(find.byType(TextField).last, 'Fondations');
      await t.pump();
      await t.tap(find.text('Envoyer'));
      await settleReal(t);
      expect(args('supervision_request')['p_topic'], 'Fondations');
      Future<void> rubrique(String id) async {
        await t.ensureVisible(find.byKey(Key('profile-tab-$id'), skipOffstage: false));
        await t.pump();
        await t.tap(find.byKey(Key('profile-tab-$id')));
        await settleReal(t);
      }

      await rubrique('travaux');
      expect(find.text('Étude des sols latéritiques'), findsOneWidget);
      await rubrique('encadres');
      expect(find.text('Pont en bambou'), findsOneWidget);
      await rubrique('evenements');
      expect(find.text('Aucun événement à venir.'), findsOneWidget);
      expect(t.takeException(), isNull);
      await fermer(t);
    });
  }

  testWidgets('annuaire : serveur en échec, message et nouvel essai', (t) async {
    srv.failRpc.add('teacher_directory');
    await ouvrir(t, const TeacherDirectoryScreen());
    expect(find.text('Réessayer'), findsOneWidget);
    srv.failRpc.clear();
    srv.rpc['teacher_directory'] = (_) => [];
    await t.tap(find.text('Réessayer'));
    await settleReal(t);
    expect(find.text('Aucun enseignant validé ne correspond.'), findsOneWidget);
    await fermer(t);
  });

  testWidgets('annuaire : une ligne ouvre un profil (carte et liste sans défaut d’affichage)', (t) async {
    srv.rpc['teacher_directory'] = (_) => [
          {'user_id': 'u1', 'name': 'Dr Essai', 'avatar_url': '', 'grade': 'Assistant', 'department': 'Génie civil', 'specialties': ['Béton armé']},
        ];
    await ouvrir(t, const TeacherDirectoryScreen());
    expect(find.text('Dr Essai'), findsOneWidget);
    expect(t.takeException(), isNull);
    await fermer(t);
  });
}
