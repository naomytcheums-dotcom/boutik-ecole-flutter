import 'package:boutik_ecole/figma/live/access.dart' show allowedRoles;
import 'package:boutik_ecole/figma/live/account_menu.dart';
import 'package:boutik_ecole/figma/live/seller_capability.dart' show SellerCapability;
import 'package:flutter_test/flutter_test.dart';

/// H14b · menu « trois points » : les cinq familles d'acteurs ont la même rubrique « Mon compte » (mêmes entrées, même ordre), aucun doublon,
/// aucune entrée vers un écran refusé au rôle, rien de personnel pour un visiteur.
const _commun = [
  'Informations personnelles', 'Paramètres', 'Langue et affichage', 'Mes données et confidentialité', 'Centre de sécurité', 'Vérification en 2 étapes',
  'Canaux et notifications', 'Préférences d’alertes', 'Mes centres d’intérêt', 'Économie de données', 'Personnes bloquées', 'Aide et support', 'Guide d’utilisation', 'Centre de confiance',
  'Conditions générales', 'Se déconnecter',
];
const _roles = ['client', 'student', 'company', 'dept', 'direction', 'finance', 'support', 'admin'];

void main() {
  for (final role in _roles) {
    test('$role : la rubrique commune termine le menu, identique et dans le même ordre', () {
      final labels = accountMenuLabels(role);
      expect(labels.sublist(labels.length - _commun.length), _commun);
    });

    test('$role : aucune entrée en double', () {
      final labels = accountMenuLabels(role);
      final seen = <String>{};
      expect([for (final l in labels) if (!seen.add(l)) l], isEmpty);
    });

    test('$role : chaque écran proposé est ouvert à ce rôle', () {
      final refused = [
        for (final (label, screen) in accountMenuEntries(role))
          if (screen != null && !(allowedRoles(screen.replaceAll('_', '-'))?.contains(role) ?? true)) '$label ($screen)',
      ];
      expect(refused, isEmpty);
    });
  }

  test('visiteur : seulement la connexion et les pages publiques, rien de personnel', () {
    final labels = accountMenuLabels('visitor');
    expect(labels.take(2), ['Se connecter', 'Créer un compte']);
    for (final l in ['Se déconnecter', 'Informations personnelles', 'Paramètres', 'Mon QR personnel', 'Personnes bloquées', 'Mes besoins publiés', 'Dossiers de mission', 'Mes diplômes', 'Contrôle des diplômes', 'Comptes de test (administrateur)']) {
      expect(labels, isNot(contains(l)), reason: l);
    }
    expect(labels, containsAll(['Aide et support', 'Guide d’utilisation', 'Conditions générales']));
  });

  test('rangement par acteur : passeport et diplômes avec le parcours personnel, outils réservés à leurs rôles', () {
    final student = accountMenuLabels('student', cap: const SellerCapability(canSell: false, canPublish: false, role: 'student', conditions: []));
    expect(student, containsAll(['Mon passeport Talent 360°', 'Mes diplômes', 'Devenir vendeur (conditions)']));
    expect(student, isNot(contains('Fiche de l’organisation et vérification')));
    final company = accountMenuLabels('company');
    expect(company, contains('Mes organisations (invitations et espaces partagés)'));
    expect(company, isNot(contains('Mes organisations (équipes)')));
    expect(accountMenuLabels('client'), contains('Mes organisations (équipes)'));
    for (final r in _roles.where((r) => r != 'admin')) {
      expect(accountMenuLabels(r), isNot(contains('Comptes de test (administrateur)')), reason: r);
    }
  });
}
