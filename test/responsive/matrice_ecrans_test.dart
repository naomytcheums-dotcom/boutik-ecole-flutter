import 'dart:io';

import 'package:boutik_ecole/app.dart';
import 'package:boutik_ecole/core/router/app_router.dart' show screensById;
import 'package:boutik_ecole/core/router/screen_entry.dart';
import 'package:boutik_ecole/figma/gen.dart' show GAnim, GScreen;
import 'package:boutik_ecole/figma/live/auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/render.dart' show loadAppFonts;

/// Matrice de suivi : chaque écran du registre et chaque route écrite à la main, sur cinq formats (téléphone, petite tablette, tablette
/// portrait, tablette paysage, ordinateur). Contrôle automatique : aucune exception de rendu (débordement, contrainte), écran affiché,
/// pas de défilement horizontal de page. N'établit ni la fidélité visuelle ni le fonctionnement : voir les captures.
/// Sur demande : $env:MATRICE='1' (compte : $env:MATRICE_ROLE = admin | etudiant | organisation) → build/matrice/<compte>.csv
const _formats = [Size(390, 844), Size(700, 1000), Size(820, 1180), Size(1180, 820), Size(1536, 864)];

const _routes = [
  '/marche', '/marche/panier', '/marche/vendeur', '/marche/ma-boutique', '/marche/mes-boutiques', '/marche/projets', '/marche/appels', '/marche/comparer', '/marche/livraison',
  '/marche/moderation', '/marche/promotions', '/marche/suivies', '/marche/telechargements', '/marche/ventes-flash', '/marche/produit/x', '/marche/boutique/x',
  '/entreprise/profil', '/entreprise/equipe', '/entreprise/besoins', '/entreprise/vivier', '/entreprise/suivi-missions', '/entreprise/achats', '/entreprise/contacts', '/entreprise/evaluations', '/entreprise/partenariats',
  '/departement', '/departement/etudiants', '/departement/validations', '/departement/statistiques', '/departement/productions', '/departement/projets', '/departement/mentors', '/departement/rapports',
  '/departement/annonces', '/departement/certificats', '/departement/competences', '/departement/identite', '/departement/opportunites', '/departement/partenariats', '/departement/rattachements',
  '/direction/partenariats', '/direction/validations', '/admin/classement', '/admin/diplomes', '/admin/entreprises', '/admin/evaluations', '/admin/evaluations/validation', '/admin/forfaits', '/admin/sequestre',
  '/top100', '/top100/national', '/top100/mon-score', '/top100/regles', '/top100/historique', '/top100/verification', '/top100/progression', '/top100/nouveaux', '/top100/plus-consultes', '/top100/etablissements',
  '/opportunites', '/opportunites/publier', '/opportunites/mes', '/concours', '/concours/mes', '/concours/publier', '/mentors', '/mentors/demandes', '/mentors/profil',
  '/communautes', '/evenements/mes', '/evenements/gerer', '/innovations', '/innovations/defis', '/innovations/points', '/innovations/sos', '/innovations/victoires', '/innovations/competences',
  '/passeport', '/diplomes', '/verifier', '/replays', '/mes-replays', '/mes-besoins', '/mes-avis', '/mes-entreprises', '/litiges', '/offres', '/notif', '/espace', '/paiements', '/paiement',
  '/parametres/informations', '/parametres/paiement', '/aide/contact', '/aide/demandes', '/support/boite', '/commandes/suivi', '/discovery', '/discovery/favoris', '/createur/statistiques', '/createurs-a-suivre',
  '/atelier', '/campagnes', '/dossiers', '/evaluations', '/accompagnement', '/vendeur/conditions', '/moderation/reseau', '/integrations/api',
];

Account _compte(String role) => switch (role) {
      'etudiant' => const Account(name: 'Compte Essai', phone: '690000002', email: 'etu.test@example.test', password: '', role: 1, serverId: 'u-etu'),
      'organisation' => const Account(name: 'Compte Essai', phone: '690000001', email: 'essai.test@example.test', password: '', role: 2, serverId: 'u-org'),
      _ => seedAccounts.last,
    };

void main() {
  if (Platform.environment['MATRICE'] != '1') {
    test('matrice : variable MATRICE absente', () {}, skip: 'à la demande seulement');
    return;
  }
  final role = Platform.environment['MATRICE_ROLE'] ?? 'admin';
  final toutes = <String>[for (final s in screensById.values) '/s/${s.id}', ..._routes];
  final debut = int.tryParse(Platform.environment['MATRICE_DEBUT'] ?? '') ?? 0, nombre = int.tryParse(Platform.environment['MATRICE_N'] ?? '') ?? toutes.length;
  final cibles = toutes.skip(debut).take(nombre).toList();
  final lignes = <String>[];
  final fichier = File('build/matrice/$role.csv');
  setUpAll(loadAppFonts);
  setUp(() {
    GScreen.mockupFrame = false;
    GAnim.enabled = false;
  });
  tearDown(() => GScreen.mockupFrame = true);

  for (final cible in cibles) {
    testWidgets('matrice $role $cible', (t) async {
      for (final taille in _formats) {
        t.view.physicalSize = taille;
        t.view.devicePixelRatio = 1;
        var res = 'ok', detail = '';
        try {
          await t.pumpWidget(ProviderScope(overrides: [initialAccountProvider.overrideWithValue(_compte(role))], child: BoutikEcoleApp(initialLocation: cible)));
          for (var i = 0; i < 3; i++) {
            await t.pump(const Duration(milliseconds: 250));
          }
          final e = t.takeException();
          if (e != null) {
            res = 'erreur';
            detail = '$e'.split('\n').first.replaceAll(';', ',');
            if (detail.length > 160) detail = detail.substring(0, 160);
          } else {
            // largeur occupée par les textes visibles : une page qui garde la largeur d'un téléphone reste étroite sur grand écran
            var gauche = double.infinity, droite = 0.0;
            for (final el in find.byType(RichText).evaluate()) {
              final ro = el.renderObject;
              if (ro is! RenderBox || !ro.attached || !ro.hasSize) continue;
              final r = ro.localToGlobal(Offset.zero) & ro.size;
              if (r.right <= 0 || r.left >= taille.width || r.bottom <= 0 || r.top >= taille.height) continue;
              gauche = gauche < r.left ? gauche : r.left;
              droite = droite > r.right ? droite : r.right;
            }
            final emprise = droite > gauche ? (droite - gauche) / taille.width : 0.0;
            detail = 'emprise ${(emprise * 100).round()}%';
            if (taille.width >= 600 && emprise > 0 && emprise < (taille.width >= 1100 ? 0.5 : 0.62)) res = 'etroit';
            final horiz = find.byWidgetPredicate((w) => w is SingleChildScrollView && w.scrollDirection == Axis.horizontal && w.child is! SizedBox);
            if (horiz.evaluate().isNotEmpty && taille.width >= 600) {
              res = 'defilement-horizontal';
            }
          }
        } catch (e) {
          res = 'exception';
          detail = '$e'.split('\n').first.replaceAll(';', ',');
        }
        lignes.add('$cible;${taille.width.toInt()}x${taille.height.toInt()};$res;$detail');
        await t.pumpWidget(const SizedBox());
        await t.pump(const Duration(seconds: 61));
        t.view.reset();
      }
      fichier.createSync(recursive: true);
      fichier.writeAsStringSync('${lignes.join("\n")}\n', mode: FileMode.append);
      lignes.clear();
    });
  }
}
