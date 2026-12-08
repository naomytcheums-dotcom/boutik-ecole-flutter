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
| Annonce : image ou vidéo obligatoire (refus côté serveur), affichée sur les cartes et la fiche | B, T | non |
| Besoin : mis en ligne seulement après l'arrivée de l'image ou de la vidéo | T | non |
| Espace projet vide : un seul bouton au lieu de deux | T | non |

### Reste à faire
- [ ] Suite complète de fin de lot (lancée, résultat à noter).
- [ ] Image obligatoire d'un besoin : contrôle dans l'application seulement, pas dans la base.
- [ ] « Rester sur la page après une action » (fiche organisation) : non reproduit, à préciser avec un exemple.
- [ ] « Bio répétée » : aucune répétition trouvée dans le code, à confirmer sur le site avec un vrai profil.
- [ ] Vérification avec de vrais comptes (rien n'a encore ce niveau de preuve).

## Lot 2 : inventaire (08/12, lecture du code ; rien de modifié)
Existant à réutiliser :
- Profil étudiant/personne : `/etudiant/:id` (trois cadres, compteurs, Talent Passport, dossier) ; « Mon profil » (écran 10).
- Profil créateur : `/profil-createur/:id`, onglets lives, publications, projets, produits, reposts, clips (`creator_tab_items`), abonnés, visites, épingles.
- Panneau réseau social (écrans P1, P2) : suivre, bloquer, publications.
- Page organisation : `CompanyPublicPage`.
- Base : `posts`, `post_comments`, `post_reactions`, `follow_set`, `followers_list`.

Manques :
- [ ] Une même personne a plusieurs pages (les trois premières ci-dessus) : une seule page publique à onglets, vers laquelle
      renvoient le réseau social et les listes d'abonnés.
- [ ] Onglets adaptés au rôle (organisation : publications, offres, besoins, concours).
- [ ] Gestion privée (visites, épingles, modification) séparée de la vue publique.
- [ ] Réseau social : retirer le titre, médias qui remplissent le cadre, lecture automatique, accès à son profil.
- [ ] Segmentation par secteur, filière, compétences, centres d'intérêt ; distribution et notifications ciblées.

### Avancement du lot 2 (08/12 après-midi)
- Serveur écrit et vérifié sur base jetable (**B**, 21/21) : `20261209010000_lot2_interets_diffusion.sql`
  (centres d'intérêt privés, public visé d'une publication, portée `foryou` du fil, alertes aux abonnés et aux personnes visées).
- Écrans écrits, **pas encore branchés ni testés** : `lib/figma/live/interests.dart` (centres d'intérêt, choix du public,
  fil « Pour mon domaine »), `lib/figma/live/profile_public.dart` (page publique unique à rubriques).
- Reste à brancher (après la suite de tests) :
  - [ ] `student_profile.dart` et `SocialProfilePanel` (autre personne) → `PublicProfileView` ;
  - [ ] `CreatorTabList` : paramètre `onOpen` et vignettes ; `/profil-createur/:id` d'une autre personne → `/etudiant/:id` ;
  - [ ] page organisation : s'abonner, écrire, rubrique Publications ;
  - [ ] route `/mes-interets` + entrée du menu ; public visé dans la publication (pas pour une publication programmée) ;
  - [ ] onglet du fil « Pour mon domaine », accès à son profil, titre « Réseau social » retiré, médias plein cadre ;
  - [ ] notifications `new_post` et `post_match` : ouvrir la publication.

## Lot 3 : inventaire (08/12, lecture du code)
- Il n'existe pas de compte « enseignant » : seulement un champ « Enseignant encadrant » sur les annonces, les mentors
  (`mentor_profiles`, `mentor_requests`) et une table `mentors` tenue par le département.
- Réutilisable : `projects`/`project_members`, `posts`, `events`, `mentor_requests`, messagerie, `user_badges`.
- Choix : un profil enseignant demandé par la personne et validé par un chef de département ou l'administration
  (table additive, aucun droit d'administration accordé).

## Lots 4 à 6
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
| `20261208030000_annonce_media_obligatoire.sql` | **non** (à appliquer en même temps que la mise en ligne : l'ancienne application ne pourrait plus déposer d'annonce) |
| `20261209010000_lot2_interets_diffusion.sql` | **non** |

## Tests exécutés
- 07/12 : suite complète (236 échecs dus à un débordement de 2 px, corrigé, relancés avec succès) ; 322 images de référence.
- 08/12 : 6 111 tests ciblés et 322 images de référence réussis après les corrections recrutement/défis/équipe.

- 08/12 (soir) : 322 images de référence réussies ; 4 suites base de données touchées par `ann_publish` : 76/76, 28/28, 197/197, 24/24.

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
1. Lire la fin de `C:	mp\h14bull.log` (suite complète du 08/12), relancer `test/journey/photos_noms_test.dart`
   (un échec : le test vérifiait trop tôt, corrigé), noter le résultat dans « Tests exécutés ».
2. Brancher le lot 2 (liste ci-dessus), tester.
