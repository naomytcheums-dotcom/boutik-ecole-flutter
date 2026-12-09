import 'dart:typed_data';

import 'package:boutik_ecole/figma/gsound.dart';
import 'package:boutik_ecole/figma/live/auth.dart';
import 'package:boutik_ecole/figma/live/backend.dart';
import 'package:boutik_ecole/figma/live/investors.dart';
import 'package:cross_file/cross_file.dart' show XFile;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_supabase.dart';

final class _Doc extends PlatformFile {
  @override
  String get name => 'plan.pdf';
  @override
  Uri get uri => Uri.parse('memory:plan.pdf');
  @override
  XFile get xFile => throw UnimplementedError();
  @override
  int? lengthSync() => 3;
  @override
  Future<int?> length() async => 3;
  @override
  Future<Uint8List> readAsBytes() async => Uint8List.fromList([1, 2, 3]);
  @override
  Stream<Uint8List> readAsByteStream() => Stream.value(Uint8List.fromList([1, 2, 3]));
}

/// Lot 4 : profil complet, tableau de bord, proposition de projet, documents confidentiels (serveur d'essai).
void main() {
  late FakeSupabase srv;
  const personne = Account(name: 'Ines Essai', phone: '', email: 'ines@example.test', password: '', role: 0, serverId: FakeSupabase.userId);
  const entreprise = Account(name: 'Boite Essai', phone: '', email: 'boite@example.test', password: '', role: 2, serverId: FakeSupabase.userId);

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

  Future<void> ouvrir(WidgetTester t, Widget ecran, {Account compte = personne, Size taille = const Size(390, 2600)}) async {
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

  Future<void> toucher(WidgetTester t, Finder f) async {
    await t.ensureVisible(f);
    await t.pump();
    await t.tap(f);
    await settleReal(t);
  }

  Map<String, dynamic> args(String nom) => Map<String, dynamic>.from(srv.calls.lastWhere((c) => c.name == nom).args as Map);
  bool appele(String nom) => srv.calls.any((c) => c.name == nom);

  testWidgets('entreprise : demande à son nom avec zones et fourchette ; fourchette incohérente refusée', (t) async {
    srv.rpc['investor_me'] = (_) => null;
    srv.rpc['investor_apply'] = (_) => {'status': 'pending'};
    await ouvrir(t, const InvestorSpaceScreen(), compte: entreprise);
    expect(find.text('Particulier'), findsNothing);
    await t.enterText(find.byKey(const Key('investor-org')), 'Boite Essai');
    await t.enterText(find.byKey(const Key('investor-bio')), 'Nous accompagnons des projets de construction locale.');
    await toucher(t, find.byKey(const Key('support-technical')));
    await toucher(t, find.byKey(const Key('funding-grant')));
    await t.enterText(find.byKey(const Key('ticket-min')), '500000');
    await t.enterText(find.byKey(const Key('ticket-max')), '100000');
    await toucher(t, find.text('Envoyer ma demande'));
    expect(appele('investor_apply'), isFalse);
    await t.pump(const Duration(seconds: 10));
    await t.enterText(find.byKey(const Key('ticket-max')), '900 000');
    await toucher(t, find.text('Envoyer ma demande'));
    final p = Map<String, dynamic>.from(args('investor_apply')['p'] as Map);
    expect(p['kind'], 'company');
    expect(p['ticket_min'], '500000');
    expect(p['ticket_max'], '900000');
    expect(p['funding_types'], ['grant']);
    expect(p['support_types'], ['technical']);
    expect(t.takeException(), isNull);
    await fermer(t);
  });

  for (final taille in const [Size(390, 2600), Size(820, 2600), Size(1536, 2000)]) {
    testWidgets('tableau de bord ${taille.width.toInt()} : compteurs, rendez-vous, engagements', (t) async {
      srv.rpc['investor_me'] = (_) => {'status': 'approved', 'kind': 'individual', 'organisation': '', 'title': '', 'bio': 'Bio', 'support_types': ['funding'], 'sectors': []};
      srv.rpc['investor_dashboard'] = (_) => {
            'matching': 3,
            'received': 1,
            'interests': 2,
            'waiting': 0,
            'portfolio': 1,
            'favorites': 4,
            'meetings': [
              {'deal': 'd1', 'title': 'Four solaire', 'other': 'Eve E.', 'at': '2026-12-20T10:00:00Z', 'place': 'En ligne', 'state': 'accepted'},
            ],
            'engagements': [
              {'deal': 'd1', 'title': 'Four solaire', 'other': 'Eve E.', 'support_type': 'mentoring', 'state': 'proposed'},
            ],
          };
      await ouvrir(t, const InvestorSpaceScreen(), taille: taille);
      await settleReal(t); // le tableau de bord se charge après le profil
      expect(find.text('Projets correspondant à vos critères'), findsOneWidget);
      expect(find.text('Rendez-vous à venir'), findsOneWidget);
      expect(find.text('Four solaire · Mentorat'), findsOneWidget);
      expect(find.text('Messages'), findsOneWidget);
      expect(find.text('Notifications'), findsOneWidget);
      expect(t.takeException(), isNull);
      await fermer(t);
    });
  }

  testWidgets('page publique : fourchette déclarée et proposition de son projet', (t) async {
    srv.rpc['investor_public'] = (_) => {'verified': true, 'kind': 'fund', 'organisation': 'Fonds Essai', 'title': '', 'bio': 'Bio', 'support_types': ['funding'], 'sectors': [], 'zones': ['Douala'], 'funding_types': ['equity'], 'ticket_min': 100000, 'ticket_max': 2500000, 'contact': 'contact@fonds.test', 'portfolio': []};
    srv.rpc['pitchable_projects'] = (_) => [
          {'id': 'pr1', 'title': 'Four solaire'},
        ];
    srv.rpc['deal_pitch'] = (_) => 'd9';
    await ouvrir(t, const Scaffold(body: SingleChildScrollView(child: InvestorSection(userId: 'inv-1', tab: 'apercu'))));
    expect(find.text('de 100 000 FCFA à 2 500 000 FCFA'), findsOneWidget);
    expect(find.text('Prise de participation'), findsOneWidget);
    await settleReal(t);
    await t.pump();
    await toucher(t, find.text('Proposer mon projet'));
    await t.enterText(find.byType(TextField).last, 'Nous cherchons un financement.');
    await t.pump();
    await toucher(t, find.text('Envoyer'));
    expect(args('deal_pitch'), {'p_investor': 'inv-1', 'p_project': 'pr1', 'p_message': 'Nous cherchons un financement.'});
    expect(t.takeException(), isNull);
    await fermer(t);
  });

  testWidgets('page d’entreprise non investisseuse : aucune rubrique', (t) async {
    srv.rpc['investor_public'] = (_) => null;
    await ouvrir(t, const Scaffold(body: InvestorSection(userId: 'e1', tab: 'apercu', quiet: true)));
    expect(find.text('Aussi investisseur'), findsNothing);
    expect(find.textContaining('n’est pas visible'), findsNothing);
    await fermer(t);
  });

  testWidgets('suivi côté porteur : ouvrir ses documents à cet investisseur', (t) async {
    srv.rpc['deal_get'] = (_) => {'id': 'd1', 'status': 'open', 'as_investor': false, 'docs_granted': false, 'project': 'pr1', 'title': 'Four solaire', 'other_id': 'u2', 'other': 'Ines', 'items': []};
    srv.rpc['deal_documents_access'] = (_) => true;
    await ouvrir(t, const DealScreen(dealId: 'd1'));
    await toucher(t, find.byKey(const Key('docs-access')));
    expect(args('deal_documents_access'), {'p_deal': 'd1', 'p_on': true});
    expect(t.takeException(), isNull);
    await fermer(t);
  });

  testWidgets('documents : le porteur dépose et retire ; l’investisseur lit seulement', (t) async {
    var porteur = true;
    srv.rpc['confidential_list'] = (_) => {
          'owner': porteur,
          'title': 'Four solaire',
          'documents': [
            {'id': 'c1', 'name': 'Budget.pdf', 'path': '${FakeSupabase.userId}/1.pdf'},
          ],
        };
    srv.rpc['confidential_add'] = (_) => 'c2';
    srv.rpc['confidential_remove'] = (_) => '${FakeSupabase.userId}/1.pdf';
    confidentialPickFile = () async => _Doc();
    await ouvrir(t, const ConfidentialDocsScreen(projectId: 'pr1'));
    await toucher(t, find.text('Ajouter un document'));
    expect(args('confidential_add')['p_name'], 'plan.pdf');
    expect(args('confidential_add')['p_path'], startsWith('${FakeSupabase.userId}/'));
    expect(srv.calls.any((c) => c.name.contains('project-confidential')), isTrue);
    await toucher(t, find.byKey(const Key('doc-remove-c1')));
    await toucher(t, find.text('Retirer').last);
    expect(args('confidential_remove'), {'p_id': 'c1'});
    expect(t.takeException(), isNull);
    await fermer(t);
    porteur = false;
    await ouvrir(t, const ConfidentialDocsScreen(projectId: 'pr1'));
    expect(find.byKey(const Key('doc-open-c1')), findsOneWidget);
    expect(find.byKey(const Key('doc-remove-c1')), findsNothing);
    expect(find.text('Ajouter un document'), findsNothing);
    await fermer(t);
  });
}
