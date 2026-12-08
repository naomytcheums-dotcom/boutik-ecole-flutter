import 'package:boutik_ecole/figma/gsound.dart';
import 'package:boutik_ecole/figma/live/auth.dart';
import 'package:boutik_ecole/figma/live/avatars.dart';
import 'package:boutik_ecole/figma/live/backend.dart';
import 'package:boutik_ecole/figma/live/company_team.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_supabase.dart';

/// Photos à côté des noms : l'équipe demande les photos au serveur ; sans photo, les initiales.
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
    srv.failRpc.clear();
  });
  tearDown(() => Backend.ready = false);

  test('initiales : deux mots, un mot, vide', () {
    expect(initialsOf('Awa Nkono'), 'AN');
    expect(initialsOf('  awa  '), 'A');
    expect(initialsOf(''), '?');
  });

  testWidgets('équipe : un rond par personne, avec les initiales quand il n’y a pas de photo', (t) async {
    t.view.physicalSize = const Size(390, 2000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    srv.rpc['company_members_list'] = (_) => {
          'my_role': 'owner',
          'owner': {'user_id': 'o1', 'name': 'Atelier Wouri'},
          'members': [
            {'user_id': 'm1', 'name': 'Awa Nkono', 'role': 'viewer', 'status': 'active'},
          ],
        };
    srv.rpc['company_team_avatars'] = (_) => <String, dynamic>{};
    await t.pumpWidget(ProviderScope(overrides: [initialAccountProvider.overrideWithValue(compte)], child: const MaterialApp(home: CompanyMembersScreen())));
    await settleReal(t);
    // La demande de photos part après la liste : sur une machine chargée, un seul passage ne suffit pas toujours.
    for (var i = 0; i < 20 && !srv.calls.any((c) => c.name == 'company_team_avatars'); i++) {
      await settleReal(t, rounds: 2);
    }
    expect(find.byType(PersonPhoto), findsNWidgets(2));
    expect(find.text('AN'), findsOneWidget);
    expect(find.text('AW'), findsOneWidget);
    expect(srv.calls.where((c) => c.name == 'company_team_avatars'), isNotEmpty);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 60));
  });
}
