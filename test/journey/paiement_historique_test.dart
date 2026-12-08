import 'package:boutik_ecole/figma/gsound.dart';
import 'package:boutik_ecole/figma/live/auth.dart';
import 'package:boutik_ecole/figma/live/backend.dart';
import 'package:boutik_ecole/figma/live/paiement_messagerie.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../helpers/fake_supabase.dart';

/// Paiements (§12) : historique filtrable, récapitulatif, échec expliqué (serveur d'essai).
void main() {
  late FakeSupabase srv;
  const compte = Account(name: 'Moi Test', phone: '', email: 'moi@example.test', password: '', role: 0, serverId: FakeSupabase.userId);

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
    srv.rpc['my_payments'] = (_) => [
          {'id': 'a', 'reference': 'PAY-1', 'amount': 2500, 'status': 'failed', 'subject': 'Commande C1', 'created_at': '2026-11-02T10:00:00Z'},
          {'id': 'b', 'reference': 'PAY-2', 'amount': 5000, 'status': 'confirmed', 'subject': 'Forfait', 'created_at': '2026-11-03T10:00:00Z'},
        ];
    srv.rpc['payment_thread'] = (_) => {
          'id': 'a', 'reference': 'PAY-1', 'amount': 2500, 'status': 'failed', 'provider': 'manual', 'subject': 'Commande C1', 'provider_ref': 'SMS123',
          'messages': [{'sender': 'system', 'body': 'Demande de paiement PAY-1', 'created_at': '2026-11-02T10:00:00Z'}],
        };
  });
  tearDown(() => Backend.ready = false);

  Future<void> ouvrir(WidgetTester t, double largeur) async {
    t.view.physicalSize = Size(largeur, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final routeur = GoRouter(initialLocation: '/paiements', routes: [
      GoRoute(path: '/paiements', builder: (_, _) => const MyPaymentsScreen()),
      GoRoute(path: '/paiement', builder: (_, _) => const PaymentChatScreen()),
      GoRoute(path: '/assistance', builder: (_, _) => const Scaffold(body: Text('ecran assistance'))),
    ]);
    await t.pumpWidget(ProviderScope(overrides: [initialAccountProvider.overrideWithValue(compte)], child: MaterialApp.router(routerConfig: routeur)));
    await settleReal(t);
    await settleReal(t);
  }

  Future<void> fermer(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 60));
  }

  for (final largeur in [390.0, 820.0, 1536.0]) {
    testWidgets('historique : filtre, récapitulatif, échec puis assistance ($largeur)', (t) async {
      await ouvrir(t, largeur);
      expect(find.textContaining('PAY-1'), findsOneWidget);
      await t.tap(find.text('Confirmés'));
      await settleReal(t);
      expect(find.textContaining('PAY-1'), findsNothing);
      expect(find.textContaining('PAY-2'), findsOneWidget);
      await t.tap(find.text('En attente'));
      await settleReal(t);
      expect(find.text('Aucun paiement dans cette catégorie.'), findsOneWidget);
      await t.tap(find.text('Non aboutis'));
      await settleReal(t);
      await t.tap(find.textContaining('PAY-1'));
      await settleReal(t);
      await settleReal(t);
      expect(find.textContaining('Vérifiez la référence du SMS'), findsOneWidget);
      await t.tap(find.byTooltip('Récapitulatif'));
      await settleReal(t);
      expect(find.text('SMS123'), findsOneWidget);
      expect(find.textContaining('n’ajoute aucun frais'), findsOneWidget);
      await t.tap(find.text('Fermer'));
      await settleReal(t);
      await t.tap(find.text('Assistance'));
      await settleReal(t);
      expect(find.text('ecran assistance'), findsOneWidget);
      expect(t.takeException(), isNull);
      await fermer(t);
    });
  }
}
