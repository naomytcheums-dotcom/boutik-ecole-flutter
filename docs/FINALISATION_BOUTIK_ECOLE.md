# Finalisation de Boutik-École : suivi des 7 lots

À relire à chaque reprise : continuer à partir de « Prochaine tâche ». Ce fichier ne contient ni secret ni donnée personnelle.

## Règles de la mission
- Les 7 lots sont terminés et validés avant toute mise en ligne. Aucun déploiement, aucune fusion vers `main`,
  aucune migration en production sans autorisation explicite.
- Migrations additives ; les migrations déjà appliquées ne sont ni modifiées ni rejouées.
- Aucune donnée, statistique, paiement ou validation inventés. Droits vérifiés côté serveur.
- « Terminé » = code présent, interface accessible, action effective, données relues, droits respectés,
  erreurs gérées, tests exécutés, résultat noté ici.

## Niveaux de preuve utilisés ci-dessous
- **T** : tests automatisés avec faux serveur (ne prouve pas le comportement avec le vrai serveur).
- **B** : règle serveur vérifiée sur une base jetable reconstruite avec toutes les migrations.
- **C** : capture d'écran relue.
- **R** : essayé sur le vrai service avec un vrai compte. *Rien n'a encore ce niveau.*

## État des lots
| Lot | Contenu | État |
|---|---|---|
| 1 | Retours sur captures, espace entreprise | en cours |
| 2 | Profil unique, réseau social, segmentation | pas commencé |
| 3 | Espace enseignant | pas commencé |
| 4 | Espace investisseur | pas commencé |
| 5 | Événements, co-organisation, besoins, recrutement avancé | pas commencé (existant corrigé en lot 1) |
| 6 | Messagerie d'assistance, paiements, badges, passeport | pas commencé |
| 7 | Validation complète et documentation par acteur | pas commencé |

## Lot 1
### Fait
| Point | Preuve | En ligne |
|---|---|---|
| Espace entreprise : en-tête, menu, rond de profil, logo en double | T, C | oui |
| « Poser une question » ouvre la messagerie ; doublon de messagerie retiré | T | oui |
| L'entreprise ne voit plus les actions de candidat (« Nos offres ») | C | oui |
| Image ou vidéo obligatoire pour publier un **besoin** (contrôle dans l'application seulement) | T | oui |
| Talents visibles par un visiteur (`talents_public`) | B, T | oui |
| Création d'annonce : organisateur prérempli, listes à cocher, récapitulatif | T, C | oui |
| Annonce avec récompense : validation de l'équipe avant paiement | B, T | oui |
| Recrutement : sans cadre ni bouton en double sur grand écran | T, C | non |
| Hackathons et défis : mise en page large, création depuis la page | T, C | non |
| Fiche organisation : fiche incomplète refusée ; barre des menus masquée | T | non |
| « Inviter à postuler » expliqué, retiré si l'offre n'est pas publiée | T | non |
| Équipe : formulaire court, « Voir le profil », envoi du lien d'inscription | T | non |
| Suppression réelle d'un besoin sans proposition ni contrat (`need_delete`) | B, T | non |
| Photos de profil à côté des noms : conversations, candidats, équipe (initiales sans photo) | B, T | non |
| Choix de l'opérateur de paiement avec un repère MTN MoMo / Orange Money (pas les logos officiels) | T | non |
| Premier écran sur ordinateur : photo nette dans un volet, visages visibles | T, C | non |
| Connexion et inscription sur ordinateur et tablette : sans photo ni cadre | T, C | non |
| Ouverture : 2 s au lieu de 6,4 s ; préparations menées ensemble ; script principal préchargé | T | non |
| Boutons : appui commun, respiration de l'action principale, coupée si l'appareil limite les animations | T | non |
| Profil : plus de cadre autour des trois médias ni de titre en double ; bio longue coupée puis lisible en entier | T, C | non |

### Reste à faire
- [ ] Image ou vidéo obligatoire sur les **annonces** (aucun champ média côté serveur aujourd'hui).
- [ ] Image obligatoire d'un besoin : la faire respecter aussi par le serveur.
- [ ] Cadres et champs encore trop grands (espace projet notamment).
- [ ] Fiche organisation, « rester sur la page après une action » : non reproduit à ce jour.
- [ ] Relecture de tous les retours un par un avant de déclarer le lot terminé.

## Lots 2 à 6
Première tâche de chaque lot : inventaire de l'existant (écrans, tables, fonctions) pour ne rien créer en double,
puis liste des manques ici avant de développer.

## Migrations
| Fichier | Appliquée en production |
|---|---|
| `20261207010000_campagne_inviter_depuis_vivier.sql` | oui (08/12/2026) |
| `20261207020000_talents_visiteur.sql` | oui (08/12/2026) |
| `20261207030000_annonce_validation_avant_paiement.sql` | oui (08/12/2026) |
| `20261208010000_besoin_suppression.sql` | **non** |
| `20261208020000_photos_a_cote_des_noms.sql` | **non** |

## Tests exécutés
- 07/12 : suite complète (236 échecs dus à un débordement de 2 px, corrigé, relancés avec succès) ; 322 images de référence.
- 08/12 : 6 111 tests ciblés et 322 images de référence réussis après les corrections recrutement/défis/équipe.

## Dépendances externes connues
- Logos officiels MTN MoMo et Orange Money : fichiers à obtenir auprès des opérateurs.
- Temps de chargement : le fichier principal pèse environ 4 Mo compressé ; sur un réseau lent, le téléchargement
  seul peut dépasser 5 s. Non mesuré sur le site (rien n'est publié).
- Paiements : dépendent des comptes prestataires et de leurs clés côté serveur ; aucun paiement réel essayé.
- Ancrage blockchain des diplômes et purge du stockage : déployés mais jamais déclenchés.

## Problèmes rencontrés
- La suite complète dure environ 2 h 20 : des tests ciblés sont lancés après chaque groupe de corrections,
  la suite complète à la fin de chaque lot.

## Prochaine tâche
Lot 1 : image ou vidéo obligatoire sur les annonces (migration additive) et contrôle serveur pour les besoins,
puis cadres trop grands (espace projet) et relecture des retours un par un.
