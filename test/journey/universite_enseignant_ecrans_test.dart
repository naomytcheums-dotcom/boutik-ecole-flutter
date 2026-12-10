import 'package:boutik_ecole/figma/live/auth.dart';
import 'package:boutik_ecole/figma/live/backend.dart';
import 'package:boutik_ecole/figma/live/dept_publications.dart';
import 'package:boutik_ecole/figma/live/dept_space.dart' show DeptCall, deptCallProvider;
import 'package:boutik_ecole/figma/live/teacher_academic.dart';
import 'package:boutik_ecole/figma/live/universite_space.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/render.dart';

const _long = 'Étude comparative des réseaux de capteurs alimentés par l’énergie solaire en zone équatoriale';

/// Réponses serveur simulées (les droits réels sont testés sur base jetable : supabase/tests/docker_essai).
Object? _reponse(DeptCall c) => switch (c.fn) {
      'teacher_dashboard' => {'supervision_requests': 2, 'offer_requests': 0, 'partner_requests': 1, 'jury_invitations': 0, 'supervisions_running': 3, 'publications': 2},
      'teacher_agenda' => [{'at': '2026-12-20T14:30:00Z', 'kind': 'Soutenance', 'title': _long, 'place': 'Salle 4'}],
      'teacher_lab_mine' => {
          'publications': [{'id': 'p1', 'kind': 'article', 'title': _long, 'authors': 'P. Prof', 'venue': 'Revue', 'year': 2026, 'stage': 'published', 'visibility': 'public', 'link': ''}],
          'prototypes': [{'id': 'r1', 'title': 'Boîtier', 'stage': 'prototype', 'visibility': 'private', 'description': '', 'journal': [{'at': '2026-12-01T10:00:00Z', 'text': 'Premier essai'}]}],
          'expertise': [],
        },
      'teacher_partners_mine' => [{'id': 'c1', 'subject': _long, 'other': 'Chantiers SA', 'kind': 'company', 'status': 'proposed', 'message': '', 'can_answer': true}],
      'defenses_mine' => [{'id': 'd1', 'title': _long, 'status': 'planned', 'student': 'Eve', 'scheduled_at': '2026-12-20T14:30:00Z', 'place': '', 'preparation': 'Prévoir 20 minutes', 'as_organizer': true, 'my_invitation': null, 'jury': [{'role': 'president', 'name': 'Pia', 'status': 'invited'}]}],
      'teacher_missions_mine' => [{'id': 'm1', 'offer_id': 'o1', 'title': 'Mentorat', 'other': 'Eve', 'progress': 'todo', 'as_teacher': true, 'tracking': []}],
      'teacher_sessions_list' => [{'id': 's1', 'starts_at': '2026-12-20T14:30:00Z', 'place': 'En ligne', 'registered': 1, 'capacity': 10, 'status': 'open', 'joined': false, 'members': ['Eve']}],
      'teacher_note_detail' => {'title': 'Antenne pliable', 'owner': 'Paul', 'body': 'Version deux', 'mine': true, 'versions': [{'version': 1, 'title': 'Antenne', 'body': 'Un', 'saved_at': '2026-12-01T10:00:00Z', 'fingerprint': 'abc123'}], 'proofs': [], 'coauthors': []},
      'teacher_public' => {'grade': 'Docteur', 'department': 'Génie informatique', 'institution': 'Université Essai', 'field': 'Réseaux', 'bio': 'Bio', 'specialties': ['Réseaux'], 'verified': true, 'works': [], 'supervised': [], 'events': []},
      'teacher_profile_extras' => {'name': 'Paul Prof', 'publications': [{'title': _long, 'kind': 'article', 'authors': '', 'venue': '', 'year': 2026, 'abstract': '', 'link': ''}], 'prototypes': [], 'expertise': [], 'facts': {}},
      'dept_search' => [],
      _ => const [],
    };

void main() {
  setUpAll(loadAppFonts);
  tearDown(() => Backend.ready = false);

  Future<void> monter(WidgetTester t, Widget ecran, double largeur) async {
    Backend.ready = true;
    t.view.physicalSize = Size(largeur, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(ProviderScope(
      overrides: [deptCallProvider.overrideWith((ref, c) async => _reponse(c))],
      child: MaterialApp(home: ecran),
    ));
    await t.pumpAndSettle();
    ProviderScope.containerOf(t.element(find.byWidget(ecran))).read(authProvider.notifier).login(demoAccount);
    await t.pumpAndSettle();
  }

  final ecrans = <(String, Widget, String)>[
    ('tableau de bord', const TeacherHomeScreen(), 'À traiter'),
    ('recherche et laboratoire', const TeacherResearchLabScreen(), 'Publications scientifiques'),
    ('collaborations', const TeacherPartnersScreen(), 'Chantiers SA'),
    ('soutenances', const DefensesScreen(), 'Inviter au jury'),
    ('prestations', const MissionsScreen(), 'Démarrer'),
    ('carnet', const NoteDetailScreen(id: 'n1'), 'Antenne pliable'),
    ('profil académique', const TeacherAcademicProfileScreen(id: 't1'), 'Paul Prof'),
  ];
  for (final e in ecrans) {
    for (final largeur in <double>[360, 820, 1400]) {
      testWidgets('${e.$1} à $largeur px : affiché sans débordement', (t) async {
        await monter(t, e.$2, largeur);
        expect(t.takeException(), isNull);
        expect(find.textContaining(e.$3), findsWidgets);
      });
    }
  }

  testWidgets('profil académique : les onglets changent le contenu', (t) async {
    await monter(t, const TeacherAcademicProfileScreen(id: 't1'), 820);
    await t.tap(find.widgetWithText(ChoiceChip, 'Publications'));
    await t.pumpAndSettle();
    expect(find.text(_long), findsOneWidget);
  });

  testWidgets('départements et universités : listes vides sans erreur', (t) async {
    for (final w in <Widget>[const DepartmentSearchScreen(), const UniversiteAnnuaireScreen()]) {
      await monter(t, w, 360);
      expect(t.takeException(), isNull);
    }
  });
}
