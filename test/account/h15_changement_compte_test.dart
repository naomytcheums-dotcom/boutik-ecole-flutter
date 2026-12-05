import 'package:boutik_ecole/app.dart';
import 'package:boutik_ecole/figma/gen.dart' show GAnim;
import 'package:boutik_ecole/figma/live/auth.dart';
import 'package:boutik_ecole/main.dart' show AppRoot;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Chaque acteur arrive dans son propre espace ; passer directement d'un compte à un autre jette tout l'état du précédent.
void main() {
  const base = Account(name: 'Essai', phone: '690000001', email: 'e@t.cm', password: '', role: 1, serverId: 'a');
  Account compte(int role, [String staff = '']) => Account(name: base.name, phone: base.phone, email: base.email, password: '', role: role, staff: staff, serverId: 'a');

  test('page d’arrivée par acteur', () {
    expect(homeScreenFor(null), '03');
    expect(homeScreenFor(compte(0)), '03', reason: 'client');
    expect(homeScreenFor(compte(1)), '10', reason: 'étudiant : son profil étudiant, pas le réseau social');
    expect(homeScreenFor(compte(2)), '03', reason: 'organisation : accueil = tableau de bord de l’organisation');
    expect(homeScreenFor(compte(3, 'Resp. département')), '108');
    expect(homeScreenFor(compte(3, 'Direction')), '117');
    expect(homeScreenFor(compte(3, 'Finance')), '300');
    expect(homeScreenFor(compte(3, 'Support')), '300');
    expect(homeScreenFor(compte(3, 'Admin global')), '300');
  });

  testWidgets('passage direct d’un compte à un autre : l’application repart de zéro avec le nouveau compte', (t) async {
    SharedPreferences.setMockInitialValues({});
    GAnim.enabled = false;
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    const premier = Account(name: 'Premier', phone: '690000001', email: 'premier@t.cm', password: '', role: 0, serverId: 'compte-1');
    const second = Account(name: 'Second', phone: '690000002', email: 'second@t.cm', password: '', role: 1, serverId: 'compte-2');
    await t.pumpWidget(const AppRoot(remembered: premier, firstRun: false));
    await t.pump(const Duration(seconds: 1));
    ProviderContainer etat() => ProviderScope.containerOf(t.element(find.byType(BoutikEcoleApp)));
    final avant = etat();
    expect(avant.read(authProvider).current!.serverId, 'compte-1');
    avant.read(authProvider.notifier).login(second);
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    final apres = etat();
    expect(identical(avant, apres), isFalse, reason: 'tous les états en mémoire sont jetés');
    expect(apres.read(authProvider).current!.serverId, 'compte-2');
    expect(t.widget<BoutikEcoleApp>(find.byType(BoutikEcoleApp)).initialLocation, '/s/10');
    // la déconnexion qui suit ne revient pas sur le premier compte
    apres.read(authProvider.notifier).logout();
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(etat().read(authProvider).current, isNull);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 61));
    t.takeException();
  });
}
