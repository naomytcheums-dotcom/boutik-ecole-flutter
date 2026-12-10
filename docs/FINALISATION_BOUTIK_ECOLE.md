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

## Correctif de sécurité (historique : appliqué depuis, voir le suivi de reprise)
`20261207030000` (appliquée le 08/12) a recréé `ann_decide` en écrasant ses protections : un responsable de département peut
décider l'annonce d'un autre département, et la décision n'est plus journalisée. Correctif écrit et vérifié (base jetable, 4/4) :
`20261209000000_correctif_annonce_departement.sql`. **Non appliqué** : attend l'accord explicite.

**Règle à suivre désormais** : ne jamais recréer une fonction existante en copiant un ancien fichier. Des gardes sont ajoutées
« sur place » par d'autres migrations (enveloppes `_au_`/`_rl_`, `pg_get_functiondef`). Modifier la définition en vigueur
(voir `_lot2_patch_fn`), puis contrôler qu'aucune garde ne disparaît (`C:\tmp\h14b\bench_orga\scen_enveloppes.mjs` et `rp2.mjs`).

## État des lots
| Lot | Contenu | État |
|---|---|---|
| 1 | Retours sur captures, espace entreprise | développé, tests complets réussis ; essai sur un vrai serveur à faire |
| 2 | Profil unique, réseau social, segmentation | développé et testé (serveur d'essai), captures relues ; vrai serveur à faire |
| 3 | Espace enseignant | développé et testé (serveur d'essai), captures relues ; vrai serveur à faire |
| 4 | Espace investisseur | développé et testé (serveur d'essai), captures relues ; vrai serveur à faire |
| 5 | Événements, co-organisation, besoins, recrutement avancé | développé et testé (serveur d'essai), captures relues ; vrai serveur à faire |
| 6 | Messagerie d'assistance, paiements, badges, passeport | développé et testé (serveur d'essai) ; paiements dépendants des prestataires |
| 7 | Validation complète et documentation par acteur | tests, captures et guide faits ; essai sur un vrai serveur à faire |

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
- [x] Suite complète de fin de lot (08/12) : 13 336 réussis, 2 ignorés, 1 échec dû au test (vérification trop tôt), relancé avec succès.
- [x] Image obligatoire d'un besoin : aussi contrôlée par la base à la première mise en ligne (`20261209090000`, `besoin_media.mjs`).
- [x] « Créer une publication » ajouté sur son propre profil public (personne et organisation).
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

Manques relevés à l'inventaire (traités, voir l'avancement ci-dessous) :
- [x] Une seule page publique à onglets.
- [x] Rubriques adaptées à l'organisation (offres, défis et concours, besoins, publications).
- [x] Gestion privée séparée de la vue publique.
- [x] Réseau social (titre, médias plein cadre, accès à son profil ; la lecture automatique sans son existait déjà).
- [x] Centres d'intérêt, public visé, alertes ciblées.

### Avancement du lot 2 (08/12)
| Point | Preuve |
|---|---|
| Une seule page publique à rubriques (téléphone, tablette, ordinateur), avec s'abonner, écrire, bloquer | T |
| `/profil-createur/:id` d'une autre personne renvoie vers cette page ; « moi » reste la gestion privée | T (existants) |
| Page organisation : s'abonner, écrire, rubrique Publications | T partiel |
| Centres d'intérêt privés (`/mes-interets`, menu du compte) | B, T |
| Public visé d'une publication (pas pour une publication programmée) ; fil « Mon domaine » | B, T partiel |
| Alertes aux abonnés et aux personnes visées | B |
| Réseau social : accès à son profil, titre retiré sur ordinateur, images plein cadre | T partiel |

Reste : essai sur un vrai serveur.

## Lot 3 : inventaire (08/12, lecture du code)
- Il n'existe pas de compte « enseignant » : seulement un champ « Enseignant encadrant » sur les annonces, les mentors
  (`mentor_profiles`, `mentor_requests`) et une table `mentors` tenue par le département.
- Réutilisable : `projects`/`project_members`, `posts`, `events`, `mentor_requests`, messagerie, `user_badges`.
- Choix : un profil enseignant demandé par la personne et validé par un chef de département ou l'administration
  (table additive, aucun droit d'administration accordé).

### Avancement du lot 3 (08/12)
- Serveur écrit et vérifié sur base jetable (**B**, 36/36 ; suites événements et social existantes réussies) :
  `20261209020000_lot3_enseignants.sql` (demande et validation, page publique, publications et travaux, encadrements,
  annuaire, ateliers gratuits, aucun droit d'administration).
- [x] Écrans (`lib/figma/live/teachers.dart`) : « Espace enseignant » (demande, travaux, encadrements), validation,
      annuaire, « Mes encadrements », rubriques de la page publique, notifications, ateliers gratuits (`/enseignant/evenements`).
      7 tests de parcours + 863 tests voisins réussis (**W**).
- Corrigé en passant : le formulaire ne se pré-remplit plus avec les valeurs par défaut d'un compte (établissement jamais choisi).

## Lot 4 : investisseur
- Inventaire : aucun acteur investisseur n'existait ; existants réutilisés : `projects` (approuvés et publics), `public_project_get`
  (sans les contacts du porteur), blocages, messagerie, page publique unique.
- Serveur `20261209030000_lot4_investisseurs.sql` (**B** 40/40) : profil validé par l'administration, découverte, favoris,
  suivi (messages, rendez-vous, engagement accepté par le porteur), portefeuille public seulement avec son accord. Aucune somme ne transite.
- [x] Écrans (`lib/figma/live/investors.dart`) : espace, découverte, favoris, suivis (les deux côtés), validation, page publique.
      8 tests de parcours (**W**). Corrigé en passant : retour au toucher invisible sur les cartes (enseignant et investisseur).

## Lot 5 : inventaire
- Existent déjà : besoins (créer, modifier, archiver, supprimer), offres et candidatures, entretiens, propositions, vivier,
  recherche de talents, plus de 30 familles d'évaluation couvrant les filières (BTP, architecture, mécanique…) ;
  les évaluations elles-mêmes dépendent d'un fournisseur externe à configurer. Concours notés : réservés au département.
- Manquaient : co-organisation entre organisations et gestion des participants des annonces.
- Serveur `20261209040000_lot5_coorganisation.sql` (**B** 28/28) : invitations acceptées ou refusées, responsabilité de chacun,
  droit de gestion, inscriptions des étudiants (annonces gratuites), capacité, acceptation motivée.
- [x] Écrans (`lib/figma/live/coorganisation.dart`) : bloc dans la fiche d'annonce, « Organiser : partenaires et inscrits »,
      « Co-organisations (invitations) », notifications. Tests de parcours + 775 tests voisins réussis (**T**).

## Lot 6
- Serveur `20261209050000_lot6_assistance_badges.sql` (**B** 20/20) : fil « Assistance Boutik-École » tenu par les personnes ayant
  la permission `support.tickets`, archivage d'une conversation pour soi, badges calculés sur des faits enregistrés.
- [x] Écrans (`lib/figma/live/assistance.dart`) : ligne épinglée dans Messages, fil, boîte de l'équipe, badges sur le profil.
      156 tests voisins réussis (**T**).
- Paiements relus (secret ou signature, montant, rejeu) : laissés tels quels, dépendent des comptes prestataires.
- Passeport et diplômes : existaient déjà, rien recréé.

## Lot 7
- [x] `docs/GUIDE_FONCTIONNEL_PAR_ACTEUR.md` : parcours, états, dépendances, menu de chaque compte.
- [x] 24 captures (8 écrans × 390, 820, 1536 px) relues : mise en page correcte (**C**). Les icônes y apparaissent en carrés
      vides parce que l'environnement de test ne charge pas leur police : non vérifié dans un vrai navigateur.
      Commande : `CAPTURE_LOTS=1` puis `test/captures/lots_captures_test.dart`.
- [x] Titres de rubrique réalignés avec les cartes sur les nouveaux écrans (28 tests de parcours réussis ensuite).
- [x] Suite complète Flutter (08/12) : 13 381 réussis, 3 ignorés, 0 échec (**T**).
- [x] 322 images de référence réussies ; `flutter analyze` : 0 erreur, 150 avis (dont 25 avertissements, aucun dans les
      nouveaux fichiers ; ménage non fait).
- [x] Les 132 fichiers de tests de la base passés, puis les échecs triés et les suites concernées relancées avec succès (08/12) :
      anciennes attentes remplacées par les règles en vigueur (validation des projets par l'administration, paiement après
      validation, mentorat réservé aux anciens, vérification publique des diplômes) ; erreurs de chemin du lanceur corrigées.
      Défaut réel trouvé et corrigé : 8 index de clés étrangères manquaient aux tables des lots 4 à 6.
      Non exécuté : `h12_stock_concurrence` (demande un vrai PostgreSQL). `h132_orgs_fixture` est un jeu de données, pas une suite.

## Écarts avec la demande complète (relecture du 08/12 : les lots 2 à 7 ne sont PAS complets)
Aucun nouveau projet ou serveur (consigne du propriétaire) : tout se prépare dans ce dépôt, la mise à jour du site existant
se fera sur accord explicite. « § » renvoie à la demande « Mission globale ».

À construire (cocher seulement avec une preuve) :
- [x] §10 Entreprise : concours/hackathons notés (équipes, dépôt, jury, résultats), validés par l'administration.
      `20261209060000`, `lib/figma/live/org_contests.dart` ; **B** 29/29, **T** 6.
- [x] §10 Public d'un événement : étudiants, enseignants, organisations, institutions (`participantKinds`) ; **B**, **T**.
- [x] §13 Assistance : joindre une capture ou un document (stockage privé) ; **B**, **T**.
- [x] §7 Investisseur : entreprise vérifiée, zones, fourchettes, 9 formes de soutien, documents confidentiels, tableau de
      bord, présentation d'un projet par son porteur ; **B** 66/66, **T** 8.
- [x] §6 Enseignant : étapes de suivi d'un encadrement, tableau de bord et raccourcis ; **B** 45/45, **T**.
- [x] §5 Secteurs demandés à l'inscription, diffusion par secteur, alerte « besoin dans votre domaine » ; **B** 28/28, **T**.
- [x] §8.3 Sept types d'annonce ajoutés ; §8.7 demande de corrections, renvoi et historique ; **B** 18/18, **T**.
- [x] §17 Badges par famille d'acteur, calculés sur des faits ; §18 mise en relation expliquée (points communs écrits,
      sans score) ; §19 passeport d'activité des autres acteurs ; §4 page d'établissement (`/etablissements`).
      **B** 19/19, **T**.
- [x] §12 Paiements : historique filtrable dans le menu, récapitulatif, frais, statut, échec expliqué ; **T** 3.
- [ ] §23 Parcours joués sur le vrai service : seulement après la mise à jour autorisée du site.
- [x] §25 Guides par acteur dans `docs/guides/` : présentation et parcours, 7 guides, 194 entrées de menu expliquées.
- [x] §25 Explications écran par écran (champs, boutons, résultats) : `docs/guides/ecrans/` (8 documents rédigés d'après
      le code ; pas relus bouton par bouton sur un appareil).
- [x] §3.2 Le lien de l'application ouvre l'accueil public pour une organisation connectée (`main.dart`, `_startLocation`).
- [x] 1 042 appels de l'application comparés aux fonctions de la base : aucune fonction ni paramètre inconnu.
- [x] `flutter build web --release` réussi (08/12).
- [x] Suites complètes (09/12) : détail et classement dans `docs/TESTS.md` (13 422 Flutter, 322 images, 44 accès,
      140 + 4 suites base, 26 tests des fonctions serveur).
- [x] Paiements : parcours, échecs et retours prestataires vérifiés avec prestataire simulé (`docs/PAIEMENTS.md`).
- [x] Passeport : dépôt, contrôle, refus, révocation et badges (`f037_diplomes`, `lot6_assistance_badges`).

Limites connues, dites telles quelles :
- Logos MTN MoMo et Orange Money : monogrammes aux couleurs des opérateurs, pas les logos officiels.
- Toutes les annonces, quel que soit leur type, comptent dans le quota « concours » du forfait (règle existante).

## Migrations
| Fichier | Appliquée en production |
|---|---|
| `20261207010000_campagne_inviter_depuis_vivier.sql` | oui (08/12/2026) |
| `20261207020000_talents_visiteur.sql` | oui (08/12/2026) |
| `20261207030000_annonce_validation_avant_paiement.sql` | oui (08/12/2026) |
| `20261208010000_besoin_suppression.sql` | **non** |
| `20261208020000_photos_a_cote_des_noms.sql` | **non** |
| `20261208030000_annonce_media_obligatoire.sql` | **non** (à appliquer en même temps que la mise en ligne : l'ancienne application ne pourrait plus déposer d'annonce) |
| `20261209000000_correctif_annonce_departement.sql` | **non** (correctif de sécurité, voir en tête) |
| `20261209010000_lot2_interets_diffusion.sql` | **non** |
| `20261209020000_lot3_enseignants.sql` | **non** |
| `20261209030000_lot4_investisseurs.sql` | **non** |
| `20261209040000_lot5_coorganisation.sql` | **non** |
| `20261209050000_lot6_assistance_badges.sql` | **non** |
| `20261209060000_lot5_concours_entreprise.sql` | **non** |
| `20261209070000_annonces_types_corrections.sql` | **non** |
| `20261209080000_etablissements_passeport_suggestions.sql` | **non** |
| `20261209090000_besoin_media_obligatoire.sql` | **non** (à appliquer en même temps que la mise en ligne) |

## Tests exécutés
- 07/12 : suite complète (236 échecs dus à un débordement de 2 px, corrigé, relancés avec succès) ; 322 images de référence.
- 08/12 : 6 111 tests ciblés et 322 images de référence réussis après les corrections recrutement/défis/équipe.

- 08/12 (soir) : 322 images de référence réussies ; 4 suites base de données touchées par `ann_publish` : 76/76, 28/28, 197/197, 24/24.

- 08/12 (lot 2) : 34 fichiers de tests touchant le réseau et les menus (559 réussis, 8 attentes de menu mises à jour puis réussies) ;
  base de données : lot 2 21/21, lot 3 36/36, événements 167/167, réseau 136/136, 141/141, 88/88, 67/67, concours 28/28.
- 08/12 (lot 7) : base de données triée (voir Lot 7).

## Dépendances externes connues
- Vérification sur le vrai service : sur le site existant, après la mise à jour autorisée.
- Logos officiels MTN MoMo et Orange Money : fichiers à obtenir auprès des opérateurs.
- Temps de chargement : le fichier principal pèse environ 4 Mo compressé ; sur un réseau lent, le téléchargement
  seul peut dépasser 5 s. Non mesuré sur le site (rien n'est publié).
- Paiements : dépendent des comptes prestataires et de leurs clés côté serveur ; aucun paiement réel essayé.
- Ancrage blockchain des diplômes et purge du stockage : déployés mais jamais déclenchés.

## Problèmes rencontrés
- La suite complète dure environ 2 h 20 : des tests ciblés sont lancés après chaque groupe de corrections,
  la suite complète à la fin de chaque lot.

## Mise à jour du site existant (09/12/2026, avec l'accord du propriétaire)
- Sauvegarde avant : `%USERPROFILE%outik_backupsvant_maj_20261209` (hors dépôt ; 367 tables, 26 comptes, 40 fichiers de stockage, empreintes SHA-256).
- 13 migrations appliquées (essai préalable dans une transaction annulée sur les vraies données) ; aucune ligne existante modifiée.
- Fonctions `pay` (v25) et `tara-webhook` (v10) redéployées, vérification JWT inchangée (désactivée).
- Site déployé sur https://boutik-ecole.vercel.app (empreinte de `main.dart.js` identique au fichier construit).
- Retour arrière du site : déploiement précédent `boutik-ecole-d35w6hj0n` dans Vercel.
- Correctif des départements actif en production (5 fonctions contrôlées) ; nouvelles tables et fonctions d'administration refusées à un visiteur.
- Non joué sur le vrai service : inscription et connexion par moi (saisie de mots de passe interdite), paiements, SMS et e-mails.

## Mission de finalisation institutionnelle (09/12/2026) : état réel
Règle de la mission : rien n'est déployé, poussé ni appliqué en production sans accord explicite.

### Acteur « Université » (nouveau cahier des charges)
- **Développé, pas encore en ligne** : migration `20261209110000_universites_comptes_institutionnels.sql` (colonnes ajoutées à `institutions`, tables `inst_requests`, `inst_members`, `inst_posts`, `inst_partnerships`, `inst_audit`, 19 fonctions serveur). Essai à blanc dans une transaction annulée : 19 fonctions créées, rien conservé.
- Droits vérifiés côté serveur (jamais seulement par l'interface) : une université n'est « vérifiée » que par décision de l'équipe d'administration ; rôles `admin`, `head`, `manager`, `faculty_head`, `dept_head`, `program_head`, `teacher` ; on n'accorde pas un rôle égal ou supérieur au sien ; un chef de département ne publie que pour son département ; une publication « officielle » exige un responsable ; une publication en attente n'est jamais publique ; journal des actions réservé aux administrateurs.
- Écrans : `lib/figma/live/universite_space.dart` (espace privé, annuaire public, page publique, demandes à valider). Statut : code écrit, pas encore branché aux routes ni analysé.
- Limites connues : l'attribution d'un rôle à une personne précise n'a pas encore d'écran de recherche de compte (la fonction serveur existe) ; justificatifs (pièces jointes) à relier au stockage ; rattachement automatique des enseignants, étudiants et départements existants non fait.

### Département (cahier des charges) : état au 09/12/2026
- **En ligne (base)** : migration `20261209120000_departement_page_publique.sql` appliquée : page officielle (`departments.public_page`, présentation, mission, contacts), publications `dept_posts` (brouillon, en attente, publiée, refusée, archivée), contributeurs, journal. Droits côté serveur : seul le responsable rattaché à CE département agit ; un contributeur propose, le responsable valide ; un contenu « officiel » ne se valide que par un responsable de l'université ; une publication en attente n'est jamais publique.
- **Écrans** : `/departement/page` (gestion), `/departements/:id` (page publique), entrée « Page officielle et publications » dans l'espace département. Profil du chef de département distinct du profil étudiant. Page « En attente de rattachement » avec la procédure.
- Non fait : événements et projets propres au département (les écrans existants restent), statistiques de publications, notification à l'administrateur au changement de rattachement.

### Enseignant (cahier des charges) : état au 09/12/2026
- **En ligne (base)** : migration `20261209130000_enseignant_espace_travail.sql` appliquée : sujets proposés, ressources (privée / étudiants encadrés / publique), projets de recherche, réunions d'encadrement (proposition puis confirmation par l'autre partie), documents versionnés avec commentaires. Accès aux encadrements réservé à l'enseignant et à l'étudiant concernés (encadrement accepté).
- **Écran** : `/enseignant/travail`, bouton « Mon espace de travail » dans l'espace enseignant (profil validé).
- Non fait : dépôt de fichiers (les documents sont des liens), mentorat entrepreneurial, prestations d'expertise, formations/masterclass, relations investisseurs, carnet d'invention, assistant IA, notifications par e-mail.

### Test de sécurité des universités (09/12/2026)
- Script rejouable : `supabase/tests_securite/universites_droits_refuses.sql` (transaction annulée sur la vraie base, université et partenariat de test créés puis effacés, utilisateur réel simulé sans aucun rôle).
- Résultat : le test a **révélé une faille** (un compte sans rôle passait les contrôles « rôle parmi … » de 5 fonctions : modification des informations, page publique, ajout de département, proposition et acceptation de partenariat). Corrigée par `20261209140000_universites_correctif_droits.sql`, appliquée. Après correction : 8 actions interdites sur 8 refusées (modifier, activer la page, ajouter un département, proposer ou accepter un partenariat, s'attribuer un rôle, publier, lire le journal) ; page non activée = introuvable.
- Aussi refusés (essai précédent) : auto-validation d'une demande d'université, liste des demandes par un non-administrateur, publication et lecture de gestion dans un département étranger, ajout de contributeur, lecture de documents d'un encadrement étranger, sujet par un non-enseignant.

### Corrections d'interface de la session
- Fait dans le code (non vérifié dans un navigateur) : chargement retiré, moitié image / moitié formulaire sur ordinateur, hamburger retiré, pastille de profil, message de bienvenue d'une ligne, bouton « Publier un besoin », cartes talents, palette (#F7F5FB, #6D4AFF, #6B7280, #E5E7EB, #111827).
- Non fait : pages Propositions et Devis (maquettes), cahiers des charges département et enseignant (intégration complète), flèches de retour dessinées dans les images des écrans d'inscription.

### Page « En attente de rattachement »
- Comportement actuel (lu dans le code) : tout compte Département sans rattachement voit cette page sur tous ses onglets. À reprendre : lecture partielle avant rattachement, explication de la procédure, notification à l'administrateur.

## Lot complémentaire : offres de l'enseignant, carnet, statistiques du département

- Migration `20261209150000_enseignant_offres_departement_stats.sql` (appliquée) : `dept_posts_stats`, offres de l'enseignant (mentorat entrepreneurial, prestations d'expertise, formations) avec demandes acceptées ou refusées, carnet privé d'idées et d'inventions.
- Écrans : « Mes offres » et « Carnet » dans `/enseignant/travail`, page `/enseignants/offres` (liste et envoi de demande), carte de statistiques dans `/departement/page`.
- Essai de sécurité `supabase/tests_securite/enseignant_offres_droits_refuses.sql` : 14 contrôles sur 14 réussis (autre enseignant, étudiant simple, lecture directe des tables, double demande).
- Tests : suite complète relancée ; tests anciens alignés sur le nouveau design, images de référence régénérées.
- Les événements et projets du département passent par les types « Événement » et « Projet étudiant » des publications.
- Suite (migrations 160000, 170000, 180000, appliquées) : notifications quand un département est vérifié ou qu'un rattachement est retiré ; université : recherche d'un compte (3 caractères, e-mail masqué) et attribution de rôle par écran, facultés/écoles/instituts rattachés ; encadrement : envoi de fichiers (PDF, Word, texte, image, 15 Mo) dans un compartiment privé réservé aux deux personnes de l'encadrement ; flèches de retour dessinées retirées sur ordinateur dans les pages 12 à 18c.
- Essais de sécurité : `universite_recherche_structure_refuses.sql` (6 contrôles réussis).
- Non fait : assistant IA de l'enseignant (le propriétaire règle le fournisseur plus tard), relations investisseurs côté enseignant, parcours avec de vrais comptes (à tester par le propriétaire), dépôt du logo et du justificatif d'université.

## SUIVI DE REPRISE (à lire en premier ; remplace les états antérieurs de ce document)

**Règles du 10/12/2026.** Réservé au ou à la propriétaire : assistant IA, tests utilisateurs, paiements (rien développé).
Aucune migration en production, aucun déploiement, aucune publication sans accord explicite. Point de départ : `cursor-travail`
`9a299662` (en ligne ; 372 migrations appliquées, dernière `20261209180000`). Production au 10/12 : 0 département, 0 université.

**Mise en ligne du 10/12/2026 (accord du ou de la propriétaire).** Sauvegarde dans `%USERPROFILE%\boutik_backups\avant_maj_20261210`
(structure, données, rôles ; les fichiers du stockage ne sont pas recopiés, la mise à jour n'y touche pas) ; répétition à blanc ;
migrations `202612100…` appliquées (376 au total) ; site publié et fichier servi identique ; `/#/universites` et `/#/departements`
vus en ligne sans connexion. Le dépôt distant (GitHub) n'a pas été mis à jour. Les mentions « non appliqué » et « pas encore
en ligne » plus bas et dans les guides datent d'avant cette mise en ligne.

(C) code écrit · (T) test automatique de l'application · (B) testé sur base jetable. Rien n'est « testé sur le vrai service ».

### 1. Sécurité et accès
- [x] `inst_user_find` : e-mail exact, ou nom limité aux comptes de l'université (C, B)
- [x] Demandes d'université et justificatifs réservés à la permission « établissements » (C, B). Avant le 10/12,
      la liste et la décision des demandes d'université étaient ouvertes à tout agent d'administration : corrigé en ligne.
- [x] Accès Université dans les menus (C, T)
- [x] Étudiants : sujets, ressources, demande d'encadrement, réunions, documents, fichiers, corrections (C, B)
- [x] Validation des publications officielles d'un département par l'université (C, B)
- [x] Collaborations entre universités : choisir, accepter, suivre (C, B)
- [x] Permissions départements, encadrements, universités, documents, publications en attente (B : 83 vérifications)
- [x] Fonctions recréées par les nouvelles migrations : aucune protection retirée, aucun droit modifié (comparaison avant/après)
- [ ] À décider : `dept_page_mine` (déjà en ligne) laisse tout agent d'administration lire la présentation d'un département

### 2. Université
- [x] Logo, justificatifs, filières, historique, mission, rubriques publiques, projets, innovations, opportunités, suspension,
      statistiques et journal (C, B ; envoi réel de fichiers non essayé sur le vrai service)

### 3. Département
- [x] Réseau social général, images, vidéos, documents, « Publié par / Validé par » (C, B)
- [x] Circuit des projets d'innovation, transmission à la direction (C, B)
- [x] Onglets publics, suivi, portées de visibilité, droits des contributeurs, recherche (C, B)

### 4. Enseignant (sans assistant IA)
- [x] Profil académique, tableau de bord, agenda, évaluations, soutenances, jurys, laboratoire, publications, expertise,
      entreprises et investisseurs, séances et inscriptions, prestations, carnet (versions, preuves, coauteurs) (C, T, B)
- Limites : pas de paiement, pas de rappel par e-mail, expertise déclarative, le carnet n'est pas un dépôt de brevet.

### 5. Propositions, devis, vérifications, documentation
- [x] Cartes lisibles sur tablette ; écrans testés à 390, 620, 820 et 1 400 px (T)
- [x] Parcours besoin, proposition, devis, mission côté serveur (B : `etu_devis`, `devis_litige`, `besoin_media`)
- [x] Message de réussite avec l'icône 3D « cible » (C). La troisième icône (« roue ») n'est utilisée nulle part.
- [x] Contrastes mesurés : tout passe le seuil 4,5 sauf le gris `#6B7280` sur le fond `#F7F5FB` (4,47). Couleur non changée
      (c'est la palette demandée).
- [x] Nouveaux écrans relus sur captures (rendu de test, données d'essai)
- [x] Guides des acteurs et E9 mis à jour
- [x] Sept lots initiaux rejoués : suite complète et scénarios serveur (voir ci-dessous)
- [ ] Écrans connectés essayés dans le navigateur avec de vrais comptes (impossible : mot de passe)

### Tests du 10/12
- Application : analyse sans erreur ; 13 522 tests réussis (3 ignorés) ; 322 images de référence réussies.
- Base jetable : `bash supabase/tests/docker_essai/replay.sh tests/docker_essai/droits_institutions.sql` (83 vérifications)
  puis `node supabase/tests/docker_essai/scenarios.mjs` (scénarios existants, sans PGlite).
- Scénarios serveur sur la version finale : 11 443 vérifications réussies sur 140 scénarios, 2 échecs, tous deux dans
  `h131_validate_ecriture` (identiques sans les nouvelles migrations ; cause non établie, probablement l'adaptateur).
- Non exécuté : `h12_stock_concurrence` (module `pg` non installé).
