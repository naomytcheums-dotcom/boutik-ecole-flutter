import 'dart:io';
import 'dart:ui' as ui;

import 'package:boutik_ecole/figma/gen.dart' show GAnim;
import 'package:boutik_ecole/figma/live/assistance.dart';
import 'package:boutik_ecole/figma/live/auth.dart';
import 'package:boutik_ecole/figma/live/backend.dart';
import 'package:boutik_ecole/figma/live/coorganisation.dart';
import 'package:boutik_ecole/figma/live/interests.dart';
import 'package:boutik_ecole/figma/live/investors.dart';
import 'package:boutik_ecole/figma/live/profile_public.dart';
import 'package:boutik_ecole/figma/live/social_profile.dart';
import 'package:boutik_ecole/figma/live/teachers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_supabase.dart';
import '../helpers/render.dart' show loadAppFonts;

/// Captures des écrans des lots 2 à 6, à la demande : $env:CAPTURE_LOTS='1'. Données du serveur d'essai seulement.
void main() {
  if (Platform.environment['CAPTURE_LOTS'] != '1') {
    test('captures des lots : variable absente', () {}, skip: 'à la demande seulement');
    return;
  }
  late FakeSupabase srv;
  const compte = Account(name: 'Compte Essai', phone: '', email: 'essai@example.test', password: '', role: 0, serverId: FakeSupabase.userId);
  const personne = SocialProfile(id: '55555555-5555-4555-8555-555555555555', name: 'Personne Essai', role: 'teacher', city: 'Douala', institution: 'IUT de Douala', department: 'Génie civil', bio: '', skills: '', avatarUrl: '', certified: false, postsCount: 3, followersCount: 12, followingCount: 5, rating: 0, ratingCount: 0);

  setUpAll(() async {
    await loadAppFonts();
    srv = await FakeSupabase.start();
    await srv.initSupabase();
    final prof = {'status': 'approved', 'verified': true, 'grade': 'Chargé de cours', 'institution': 'IUT de Douala', 'department': 'Génie civil', 'field': 'BTP', 'specialties': ['Béton armé', 'Topographie'], 'bio': 'Enseigne la résistance des matériaux et encadre des projets de construction.', 'review_note': '', 'works': [{'id': 'w1', 'kind': 'publication', 'title': 'Étude des sols latéritiques', 'summary': '', 'link': '', 'year': 2025}], 'supervised': [], 'events': []};
    srv.rpc['teacher_public'] = (_) => prof;
    srv.rpc['teacher_me'] = (_) => prof;
    srv.rpc['supervision_list'] = (_) => [{'id': 's1', 'as_teacher': true, 'other_id': 'u2', 'other': 'Étudiante Essai', 'topic': 'Pont en bambou', 'message': 'Bonjour, accepteriez-vous de m’encadrer ?', 'status': 'pending', 'answer': ''}];
    srv.rpc['investor_me'] = (_) => {'status': 'approved', 'kind': 'incubator', 'organisation': 'Incubateur Essai', 'title': 'Responsable', 'bio': 'Nous accompagnons des prototypes étudiants.', 'support_types': ['incubation'], 'sectors': ['Énergie'], 'criteria': '', 'review_note': ''};
    srv.rpc['investor_projects'] = (_) => [{'id': 'p1', 'title': 'Four solaire', 'summary': 'Un four pour les petites boulangeries, fait avec des matériaux locaux.', 'domain': 'Énergie', 'progress': 'Prototype', 'owner': 'Étudiant Essai', 'match': true, 'favorite': true, 'deal': null}];
    srv.rpc['deal_get'] = (_) => {'id': 'd1', 'status': 'open', 'as_investor': false, 'project': 'p1', 'title': 'Four solaire', 'other_id': 'u1', 'other': 'Incubateur Essai', 'items': [{'id': 1, 'mine': false, 'kind': 'message', 'body': 'Bonjour, quel est l’état du prototype ?', 'state': 'info', 'place': '', 'answer': ''}, {'id': 2, 'mine': false, 'kind': 'support', 'body': 'Deux heures de suivi par mois pendant six mois.', 'support_type': 'mentoring', 'state': 'proposed', 'place': '', 'answer': ''}]};
    srv.rpc['ann_participation'] = (_) => {'open': true, 'enabled': true, 'capacity': 20, 'taken': 3, 'mine': null, 'can_manage': true, 'is_main': true};
    srv.rpc['ann_participants_list'] = (_) => [{'user_id': 'u1', 'name': 'Étudiante Essai', 'team': 'Bâtisseurs', 'motivation': 'Nous voulons construire une passerelle.', 'status': 'applied'}];
    srv.rpc['ann_partners_list'] = (_) => [{'org_id': 'o2', 'name': 'Chantiers Essai', 'responsibility': 'Fournit le jury', 'status': 'accepted', 'can_manage': true}];
    srv.rpc['interests_get'] = (_) => {'sectors': ['BTP'], 'fields': ['Génie civil'], 'skills': ['AutoCAD'], 'interests': [], 'notify_matches': true};
    srv.rpc['support_chat_get'] = (_) => {'name': 'Boutik-École', 'messages': [{'id': 1, 'body': 'Ma commande est bloquée.', 'mine': true, 'from_support': false, 'created_at': '2026-12-08T10:00:00Z'}, {'id': 2, 'body': 'Nous regardons et revenons vers vous.', 'mine': false, 'from_support': true, 'created_at': '2026-12-08T11:00:00Z'}]};
    srv.rpc['profile_badges'] = (_) => [{'code': 'encadrant', 'label': 'Encadrant', 'criterion': 'Encadrements d’étudiants menés à leur terme', 'count': 2, 'since': '2026-11-01T00:00:00Z'}];
  });
  tearDownAll(() => srv.close());

  final ecrans = <String, Widget Function()>{
    'profil_enseignant': () => PublicProfileView(profile: personne, onMessage: () {}),
    'espace_enseignant': () => const TeacherSpaceScreen(),
    'espace_investisseur': () => const InvestorSpaceScreen(),
    'projets_investisseur': () => const InvestorProjectsScreen(),
    'suivi_projet': () => const DealScreen(dealId: 'd1'),
    'organisation_annonce': () => const AnnouncementOrganiseScreen(id: 'a1'),
    'interets': () => const InterestsScreen(),
    'assistance': () => const SupportChatScreen(),
  };

  for (final e in ecrans.entries) {
    for (final taille in const [Size(390, 844), Size(820, 1180), Size(1536, 864)]) {
      testWidgets('${e.key} ${taille.width.toInt()}', (t) async {
        GAnim.enabled = false;
        Backend.ready = true;
        t.view.physicalSize = taille;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        await t.pumpWidget(ProviderScope(
          overrides: [initialAccountProvider.overrideWithValue(compte)],
          child: MaterialApp(debugShowCheckedModeBanner: false, theme: ThemeData(fontFamily: 'PlusJakartaSans', colorSchemeSeed: const Color(0xFF5A3FE0)), home: e.value()),
        ));
        await settleReal(t);
        await settleReal(t);
        final vue = t.binding.renderViews.first;
        await t.runAsync(() async {
          final ui.Image img = await (vue.debugLayer! as OffsetLayer).toImage(Offset.zero & taille);
          final png = await img.toByteData(format: ui.ImageByteFormat.png);
          File('build/captures/lots/${e.key}_${taille.width.toInt()}.png')
            ..createSync(recursive: true)
            ..writeAsBytesSync(png!.buffer.asUint8List());
        });
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
        await t.pump(const Duration(seconds: 60));
        Backend.ready = false;
      });
    }
  }
}
