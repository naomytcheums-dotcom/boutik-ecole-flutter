import 'dart:convert';

import 'package:boutik_ecole/figma/gen.dart' show GAnim;
import 'package:boutik_ecole/figma/live/auth.dart';
import 'package:boutik_ecole/figma/live/backend.dart';
import 'package:boutik_ecole/figma/live/verification_equipe.dart' show accountDeletionsDialog;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../helpers/fake_supabase.dart';

/// Suppressions de compte : après l'anonymisation, les fichiers personnels sont effacés par « storage-purge » ; un échec est annoncé.
void main() {
  late FakeSupabase srv;
  setUpAll(() async {
    srv = await FakeSupabase.start();
    await srv.initSupabase();
    final exp = DateTime.now().add(const Duration(hours: 2)).millisecondsSinceEpoch ~/ 1000;
    String b64(Map m) => base64Url.encode(utf8.encode(jsonEncode(m))).replaceAll('=', '');
    await Supabase.instance.client.auth.recoverSession(jsonEncode({
      'access_token': '${b64({'alg': 'HS256', 'typ': 'JWT'})}.${b64({'sub': FakeSupabase.userId, 'role': 'authenticated', 'exp': exp})}.signature',
      'token_type': 'bearer', 'expires_in': 7200, 'expires_at': exp, 'refresh_token': 'r',
      'user': {'id': FakeSupabase.userId, 'aud': 'authenticated', 'role': 'authenticated', 'email': 'admin@example.test', 'app_metadata': <String, dynamic>{}, 'user_metadata': <String, dynamic>{}, 'created_at': '2026-01-01T00:00:00Z'},
    }));
  });
  tearDownAll(() => srv.close());
  setUp(() {
    GAnim.enabled = false;
    Backend.ready = true;
    srv.calls.clear();
    srv.rpc
      ..clear()
      ..['account_deletions_pending'] = ((_) => [])
      ..['admin_process_account_deletions'] = ((_) => {'processed': 1, 'blocked': []});
    srv.functions.clear();
  });

  Future<void> executer(WidgetTester t) async {
    const admin = Account(name: 'Admin Essai', phone: '', email: 'admin@example.test', password: '', role: 2, staff: 'Admin global', serverId: FakeSupabase.userId);
    await t.pumpWidget(ProviderScope(
      overrides: [initialAccountProvider.overrideWithValue(admin)],
      child: MaterialApp(home: Scaffold(body: Consumer(builder: (c, ref, _) => TextButton(onPressed: () => accountDeletionsDialog(c, ref, canExecute: true), child: const Text('ouvrir'))))),
    ));
    await t.tap(find.text('ouvrir'));
    await settleReal(t);
    await t.tap(find.text('Exécuter les suppressions échues'));
    await settleReal(t);
    // la réponse de la fonction est décodée hors du fil de test : on attend la relecture de la liste qui suit
    for (var i = 0; i < 60 && srv.callsOf('account_deletions_pending').length < 2; i++) {
      await settleReal(t, rounds: 2, ms: 100);
    }
    await t.pump(const Duration(milliseconds: 300));
  }

  Future<void> fin(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 61));
  }

  testWidgets('la purge des fichiers est demandée après l’anonymisation', (t) async {
    srv.functions['storage-purge'] = (_) => (status: 200, body: {'removed': 2, 'failed': 0});
    await executer(t);
    expect(srv.callsOf('admin_process_account_deletions'), hasLength(1));
    expect(find.textContaining('1 compte(s) anonymisé(s)'), findsOneWidget);
    expect(find.text('Fichiers à effacer'), findsNothing);
    await fin(t);
  });

  testWidgets('fonction absente ou en échec : annoncé, jamais présenté comme effacé', (t) async {
    await executer(t);
    expect(find.text('Fichiers à effacer'), findsOneWidget);
    expect(find.textContaining('ne sont pas encore tous effacés'), findsOneWidget);
    await fin(t);
  });
}
