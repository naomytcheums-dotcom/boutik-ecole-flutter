import 'package:cross_file/cross_file.dart' show XFile;
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:boutik_ecole/figma/gsound.dart';
import 'package:boutik_ecole/figma/live/auth.dart';
import 'package:boutik_ecole/figma/live/backend.dart';
import 'package:boutik_ecole/figma/live/concours_screens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_supabase.dart';

/// Publication d'une annonce par une organisation : organisateur prérempli, récapitulatif avant l'envoi, aucun paiement à l'envoi.
/// Fichier choisi simulé.
final class _Affiche extends PlatformFile {
  @override
  String get name => 'affiche.png';
  @override
  Uri get uri => Uri.parse('memory:affiche.png');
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
    srv.rpc['company_get'] = (_) => {'company_name': 'Atelier du Wouri'};
    srv.rpc['ann_publish'] = (_) => 'a1';
    annPickMedia = (video) async => _Affiche();
  });
  tearDown(() => Backend.ready = false);

  testWidgets('organisateur affiché, dates sur deux colonnes, envoi seulement après confirmation', (t) async {
    t.view.physicalSize = const Size(390, 3200);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(ProviderScope(overrides: [initialAccountProvider.overrideWithValue(compte)], child: const MaterialApp(home: AnnouncementEditScreen())));
    await settleReal(t);

    expect(find.text('Atelier du Wouri'), findsOneWidget);
    expect(find.text('Type d’organisateur'), findsNothing);
    expect(t.getTopLeft(find.text('Ouverture')).dy, t.getTopLeft(find.text('Date limite')).dy);
    expect(find.text('Documents à fournir'), findsOneWidget);

    await t.enterText(find.widgetWithText(TextField, 'Titre'), 'Défi solaire');
    await t.enterText(find.widgetWithText(TextField, 'Lien officiel'), 'https://exemple.cm/defi');
    // sans image ni vidéo, rien ne part
    await t.tap(find.text('Envoyer pour validation'));
    await settleReal(t);
    expect(find.text('Vérifiez avant d’envoyer'), findsNothing);
    await t.pump(const Duration(seconds: 10));
    await t.tap(find.text('Choisir une image ou une vidéo'));
    await settleReal(t);
    expect(find.text('affiche.png'), findsOneWidget);

    await t.tap(find.text('Envoyer pour validation'));
    await settleReal(t);
    expect(find.text('Vérifiez avant d’envoyer'), findsOneWidget);

    await t.tap(find.text('Corriger'));
    await settleReal(t);
    expect(srv.calls.where((c) => c.name == 'ann_publish'), isEmpty);

    await t.tap(find.text('Envoyer pour validation'));
    await settleReal(t);
    await t.tap(find.text('Envoyer à l’équipe'));
    await settleReal(t);
    expect(srv.calls.where((c) => c.name == 'ann_publish'), hasLength(1));
    expect(srv.calls.where((c) => c.kind == 'storage'), isNotEmpty);
    expect(srv.calls.firstWhere((c) => c.name == 'ann_publish').args['p_kind'], 'image');
    expect(srv.calls.where((c) => c.name == 'ann_prize_checkout'), isEmpty);

    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 60));
  });
}
