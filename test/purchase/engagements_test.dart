import 'package:boutik_ecole/figma/g/g_101.dart';
import 'package:boutik_ecole/figma/g/g_156.dart';
import 'package:boutik_ecole/figma/g/g_236.dart';
import 'package:boutik_ecole/figma/gen.dart';
import 'package:boutik_ecole/figma/live/backend.dart';
import 'package:boutik_ecole/figma/live/engage.dart';
import 'package:boutik_ecole/figma/live/store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/render.dart';

/// Engagements réversibles (inscription, candidature, suivi…) et préférences enregistrées (156, 236).
void main() {
  setUpAll(loadAppFonts);
  setUp(() => Backend.ready = false);

  Future<ProviderContainer> pump(WidgetTester tester, Widget screen, {List overrides = const []}) async {
    GAnim.enabled = false;
    tester.view.physicalSize = const Size(390, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final c = ProviderContainer(overrides: overrides.cast());
    addTearDown(c.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(container: c, child: MaterialApp(home: Scaffold(body: screen))));
    await tester.pumpAndSettle();
    return c;
  }

  test('hors connexion : aucun engagement lu ni inventé', () async {
    expect(await Backend.myEngagements(), isEmpty);
    expect(await Backend.myEngagement('event_registration', 'event:101'), isNull);
    final c = ProviderContainer();
    addTearDown(c.dispose);
    expect(await c.read(engagementProvider('event_registration|event:101').future), isNull);
  });

  test('date d’enregistrement lisible', () {
    expect(engagementDate('2026-10-30T09:15:00Z').length, 10);
    expect(engagementDate(null), '');
    expect(engagementDate('pas une date'), '');
  });

  test('prix et vendeur du produit consulté (écran 39)', () {
    expect(productPriceAndSeller(liveCatalog.first), '25 000 FCFA · Yannick M.');
  });

  testWidgets('événement 101 : le bouton reflète l’inscription enregistrée sur le serveur', (tester) async {
    await pump(tester, const G_101());
    expect(find.text('S’inscrire'), findsOneWidget);
    expect(find.textContaining('Gérer mon inscription'), findsNothing);

    await pump(tester, const G_101(), overrides: [
      engagementProvider.overrideWith((ref, key) async => key == 'event_registration|event:101' ? {'status': 'active', 'created_at': '2026-10-30T09:15:00Z'} : null),
    ]);
    expect(find.textContaining('Gérer mon inscription'), findsOneWidget);
    expect(find.text('S’inscrire'), findsNothing);
  });

  testWidgets('événement 101 : une inscription annulée n’apparaît plus comme active', (tester) async {
    await pump(tester, const G_101(), overrides: [
      engagementProvider.overrideWith((ref, key) async => {'status': 'cancelled'}),
    ]);
    expect(find.text('S’inscrire'), findsOneWidget);
  });

  testWidgets('préférences d’alertes 156 : l’application et WhatsApp sont actifs par défaut ; les interrupteurs alimentent l’état enregistré', (tester) async {
    final c = await pump(tester, const G_156());
    expect(c.read(alertPrefsProvider), alertPrefsDefaults);
    expect(alertPrefsDefaults['app'], isTrue);
    expect(alertPrefsDefaults['whatsapp'], isTrue);
    expect(alertPrefsDefaults['sms'], isFalse);
    await tester.tap(find.byType(GToggle).at(1)); // SMS (consentement explicite : désactivé par défaut)
    await tester.pump();
    expect(c.read(alertPrefsProvider)['sms'], isTrue);
    expect(c.read(alertPrefsProvider.notifier).touched, {'sms'});
    await tester.tap(find.byType(GToggle).at(2)); // WhatsApp (actif par défaut : se coupe)
    await tester.pump();
    expect(c.read(alertPrefsProvider)['whatsapp'], isFalse);
  });

  testWidgets('canaux 236 : application et WhatsApp actifs par défaut, SMS et e-mail désactivés ; chacun s’active ou se désactive, l’enregistrement hors connexion ne simule rien', (tester) async {
    final c = await pump(tester, const G_236());
    expect(find.text('Activé'), findsNWidgets(2)); // mode démonstration (hors connexion) : WhatsApp et application affichés actifs par défaut
    expect(find.text('Désactivé'), findsNWidgets(2));
    expect(c.read(channelPrefsProvider)['whatsapp'], isTrue);
    expect(c.read(channelPrefsProvider)['app'], isTrue);
    await tester.tap(find.text('Désactivé').at(1), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(c.read(channelPrefsProvider)['email'], isTrue);
    expect(c.read(channelPrefsProvider.notifier).touched, {'email'});
    expect(find.text('Activé'), findsNWidgets(3));
    await tester.tap(find.text('Activé').last, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(c.read(channelPrefsProvider)['email'], isFalse);
    await tester.tap(find.text('Enregistrer'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.text('Hors connexion'), findsOneWidget);
    expect(find.text('Préférences enregistrées.'), findsNothing);
  });
}
