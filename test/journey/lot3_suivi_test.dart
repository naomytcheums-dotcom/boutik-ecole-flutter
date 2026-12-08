import 'package:boutik_ecole/figma/gsound.dart';
import 'package:boutik_ecole/figma/live/auth.dart';
import 'package:boutik_ecole/figma/live/backend.dart';
import 'package:boutik_ecole/figma/live/teachers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_supabase.dart';

/// Lot 3 : suivi d'un encadrement par étapes (serveur d'essai).
void main() {
  late FakeSupabase srv;
  const compte = Account(name: 'Prof Essai', phone: '', email: 'prof@example.test', password: '', role: 0, serverId: FakeSupabase.userId);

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

  Map<String, dynamic> suivi({required bool prof, String statut = 'accepted'}) => {
        'as_teacher': prof,
        'status': statut,
        'topic': 'Antenne solaire',
        'other': 'Awa Essai',
        'steps': [
          {'id': 's1', 'title': 'Plan de l’antenne', 'due_on': '2026-12-20', 'status': 'done', 'work_note': 'Plan dessiné et mesuré.', 'review_note': ''},
        ],
      };

  Future<void> ouvrir(WidgetTester t, {Size taille = const Size(390, 1400)}) async {
    t.view.physicalSize = taille;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(ProviderScope(overrides: [initialAccountProvider.overrideWithValue(compte)], child: const MaterialApp(home: SupervisionStepsScreen(id: 'e1'))));
    await settleReal(t);
  }

  Future<void> fermer(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 60));
  }

  Future<void> toucher(WidgetTester t, Finder f) async {
    await t.ensureVisible(f);
    await t.pump();
    await t.tap(f);
    await settleReal(t);
  }

  Map<String, dynamic> args(String nom) => Map<String, dynamic>.from(srv.calls.lastWhere((c) => c.name == nom).args as Map);

  for (final taille in const [Size(390, 1400), Size(820, 1400), Size(1536, 1000)]) {
    testWidgets('enseignant ${taille.width.toInt()} : valider, renvoyer, ajouter une étape', (t) async {
      srv.rpc['supervision_steps_list'] = (_) => suivi(prof: true);
      srv.rpc['supervision_step_update'] = (_) => 'validated';
      srv.rpc['supervision_step_add'] = (_) => 's2';
      await ouvrir(t, taille: taille);
      expect(find.text('Réalisé : Plan dessiné et mesuré.'), findsOneWidget);
      expect(find.text('0 étape(s) validée(s) sur 1'), findsOneWidget);
      await toucher(t, find.byKey(const Key('step-validate-s1')));
      expect(args('supervision_step_update'), {'p_step': 's1', 'p_action': 'validate'});
      await toucher(t, find.byKey(const Key('step-redo-s1')));
      await t.enterText(find.byType(TextField).last, 'Ajoutez les cotes');
      await t.pump();
      await toucher(t, find.text('Envoyer'));
      expect(args('supervision_step_update')['p_action'], 'redo');
      await t.enterText(find.byKey(const Key('step-title')), 'Monter le prototype');
      await toucher(t, find.text('Ajouter l’étape'));
      expect(args('supervision_step_add'), {'p_supervision': 'e1', 'p_title': 'Monter le prototype', 'p_due': null});
      expect(t.takeException(), isNull);
      await fermer(t);
    });
  }

  testWidgets('étudiant : pas de validation ; encadrement terminé : lecture seule', (t) async {
    srv.rpc['supervision_steps_list'] = (_) => suivi(prof: false);
    await ouvrir(t);
    expect(find.byKey(const Key('step-validate-s1')), findsNothing);
    expect(find.byKey(const Key('step-done-s1')), findsOneWidget);
    await fermer(t);
    srv.rpc['supervision_steps_list'] = (_) => suivi(prof: false, statut: 'ended');
    await ouvrir(t);
    expect(find.byKey(const Key('step-done-s1')), findsNothing);
    expect(find.byKey(const Key('step-title')), findsNothing);
    expect(t.takeException(), isNull);
    await fermer(t);
  });
}
