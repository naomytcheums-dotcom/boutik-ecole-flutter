# Rapport responsive (30 novembre 2026)

Commit publié : a59e3ee7 (branches correctifs-ui, cursor-travail et main au même point, avance rapide, sans force).

Largeurs contrôlées : 320, 375, 430, 768, 1024, 1280, 1332, 1440, 1920, 2560 px, sur les 315 écrans : aucun débordement détecté (compte étudiant d'essai, listes vides ; le texte coupé par des points de suspension et les fenêtres non ouvertes ne sont pas contrôlés).

Build publié : main.dart.js 0030b424b28350f5, identique à la version servie.

Vus en production : 02, 03, 240 (lots précédents) ; 148-1 Paramètres en deux colonnes à 1280 px (ce lot) ; 156 et 27 vus partiellement (capture rognée par l'outil).
Tous les autres écrans sont adaptés mais non vérifiés en production (tests et rendus locaux avec des données d'essai).

Le numéro est l'adresse de l'écran : https://boutik-ecole.vercel.app/#/s/<numéro>

## 1. Page dédiée tablette et ordinateur (16)
03, 06, 10, 100, 11, 12, 231, 240, 244, 244b, 28, 45, 50, 52, 74, 78

## 2. Répartis en colonnes sur ordinateur (32) — ajoutés dans ce lot
07, 08, 102, 103, 148-1, 148-2, 149, 150-1, 156, 170, 173, 175, 176, 177, 178, 182, 184, 186, 202, 236, 243, 247, 249, 253, 253b, 273, 274, 36, 42, 49, 56, A2

## 3. Panneau élargi sur ordinateur (54) — ajoutés dans ce lot
101, 104, 105, 107, 146-1, 146-2, 153, 154, 155, 157, 158, 160, 162, 164, 166, 183, 185, 211, 212, 214, 215, 216, 217, 219, 220, 221, 225, 226, 227, 228, 229, 238, 241, 242, 248, 254, 255, 256, 27, 272, 276, 277, 281, 284, 31, 51, 70, 76, 87, 88, 95, 96, 98, 99

## 4. Dessinés en grand format dès l'origine (administration, bornes) (68)
108, 109, 110, 111, 112, 113, 114, 115, 117, 118, 119, 120, 121, 122, 123, 124, 125, 126, 127, 128, 129, 130, 131, 132, 133, 134, 135, 136, 137, 138, 139, 140, 141, 142, 143, 144, 145, 147-1, 147-2, 147-3, 168, 180, 181, 187, 188, 189, 190, 198, 199, 200, 206, 207, 208, 209, 210, 237, 239, 262, 263, 264, 265, 266, 267, 268, 269, 287, 288, D1
Ils sont mis à l'échelle de la fenêtre ; pas revus un par un.

## 5. Pages souples, formulaires centrés et pages d'état (88) — non revues une par une
02, 04, 05, 09, 116, 151, 163, 167, 169, 19, 192, 193, 194, 195, 196, 197, 20, 201, 203, 205, 21, 213, 22, 22c, 22d, 23, 233, 234, 235, 25, 250, 250b, 257, 258, 259, 25b, 26, 260, 271, 275, 278, 279, 280, 282, 283, 29, 30, 32, 33, 34, 35, 40, 43, 44, 46, 47, 48, 57, 58, 59, 60, 61, 62, 63, 64, 65, 66, 67, 69, 72, 73, 75, 77, 79, 80, 81, 82, 83, 84, 84b, 85, 86, 89, 90, 91, P3, P4, P5

## Mise à jour du même jour (commit 406c8267)
Ajoutés en présentation ordinateur : conversation à deux volets (53, 54) ; connexion et inscription avec volet de marque (11, 12, 13, 14, 15, 16, 17, 18 ; 18b et 18c quand le compte y a accès) ; présentation en deux volets (02) ; formulaires longs sur deux colonnes (165, 191, 218, 224, 39, 95b).
Les 315 écrans passent de nouveau aux 10 largeurs, sans débordement.

Restent en une colonne, contenu centré (écrans d'état ou vides, c'est acceptable) : 150-2, 150-3, 150-4, 159, 171, 172, 38, 93b, 94, 285.
Restent à adapter : 01 et S1 (démarrage), 106, 152, 161, 174, 179, 204, 22b, 222, 223, 230, 232, 24, 245, 246, 251, 252, 261, 270, 286, 41, 55, 93, 97, A1, A3, L1, P1, P2.

## 6. Liste avant cette mise à jour : en colonne de téléphone (57)
01, 106, 13, 14, 15, 150-2, 150-3, 150-4, 152, 159, 16, 161, 165, 17, 171, 172, 174, 179, 18, 18b, 18c, 191, 204, 218, 222, 223, 224, 22b, 230, 232, 24, 245, 246, 251, 252, 261, 270, 285, 286, 38, 39, 41, 53, 54, 55, 93, 93b, 94, 95b, 97, A1, A3, L1, P1, P2, S1, V1
- Démarrage et connexion (volontaire) : 01, 13, 14, 15, 16, 17, 18, 18b, 18c, S1
- Formulaires (une colonne volontaire) : 165, 191, 218, 224, 39, 41, 95b, L1
- À adapter : conversation (53, 54, 55), Kéla vocal et dictée (230, 232, A1, A3), directs et reels (222, 223, 245, 246, 252), profils et espace (24, 38, 261, 285, 286), listes et fiches restantes (106, 152, 159, 161, 171, 172, 174, 179, 204, 22b, 251, 270, 93, 93b, 94, 97, P1, P2, V1, 150-2, 150-3, 150-4)

## Parcours vérifiés (tests automatiques à 1280 px, faux serveur, pas en production)
Panier : quantité, puis « Passer la commande » vers la livraison. Barre latérale vers 6 pages. Filtres des notifications et événements, retour depuis les réglages. Partage du Talent Passport, lien de parrainage, « Contacts ». Profil d'une autre personne : « Écrire », « Portfolio », retour. Écran en colonnes : un bouton ouvre bien sa page.

Non vérifiés : détail d'une commande réelle, paiement réel, accueil d'organisation en ligne, envoi de formulaires, et l'ensemble des boutons des 315 écrans.

## Performance
En production, le code de parrainage répond en environ 0,3 s ; aucune requête répétée de façon notable (profil lu deux fois). La lenteur vient du démarrage : environ 5 s avant la première requête (moteur d'affichage et code de 15 Mo). Ajoutés : indicateur de chargement et connexions ouvertes à l'avance. Réduire ce délai demanderait de découper le code en morceaux chargés à la demande (non fait).

## Git
Avant fusion, `main` et `cursor-travail` n'avaient aucun commit absent de `correctifs-ui`. Avance rapide des trois branches (locales et distantes) sur a59e3ee7, sans conflit ni push forcé. Commits de ce chantier : 6d31f1d5, 22c1f6ac, 2a71ba9f, a59e3ee7.

## Limites visuelles connues
Quelques panneaux élargis gardent leur contenu étroit aligné à gauche (par exemple 27, 225, 226, 227). Écran 149 : un texte d'explication touche le titre « Accessibilité ».

## Mise à jour : commit 0dba90cf (publié, version servie ba1e84a3d2646d92)
Ajoutés en présentation ordinateur (17) : 01, S1 (fond), 22b, 41, 174, 179, 223, 230, 232, 245, 246, 251, 252, 261, 270, A1, A3.
Vus en production à 1280 px ce jour (5) : 22b, 174, 246, 261, 270 (compte de test, listes surtout vides). Les autres ne sont pas vus en production.
Validation fonctionnelle avec vrai serveur : aucune ; tous les écrans adaptés restent à valider.
Reste à adapter (13) : 24, 55, 93, 97, 106, 152, 161, 204, 222, 286, L1, P1, P2.
Centrés volontairement (10) : 38, 93b, 94, 150-2, 150-3, 150-4, 159, 171, 172, 285.
V1, présent dans la liste initiale, n'a pas été reclassé : à contrôler.
Le responsive n'est donc pas terminé.

## Mise à jour : commit f26d6e80 (publié, version servie 862ae3222e4fbbf6)
Adaptés (14) : 24, 55, 93, 97, 106, 152, 161, 204, 222, 286, L1, P1, P2, V1. Pour 222 et L1, un direct déjà ouvert garde la composition du téléphone avec un volet à droite.
Vus en production à 1280 px : 106, 152, 161, V1, P1 (et 204, capture rognée). Les autres : tests locaux avec faux serveur seulement.
Il ne reste plus d'écran de la liste initiale à adapter. Centrés volontairement (10) : 38, 93b, 94, 150-2, 150-3, 150-4, 159, 171, 172, 285.
Limite du contrôle des 315 écrans : il se fait avec un compte étudiant, donc les écrans réservés (organisation, département, administration, finance) n'y montrent que la page d'accès refusé. 93, 97 et 286 ont en plus été contrôlés avec le bon compte à 768, 1280 et 2560 px ; les autres écrans réservés non.
Validation fonctionnelle avec vrai serveur : toujours aucune.
Écran 286 : le nom fictif « Département MMI » n'apparaît plus en mode connecté (remplacé par « Fiches du département », qui est le lien).

## Contrôle des écrans réservés (test/responsive/ecrans_reserves_test.dart)
99 écrans (organisation, département, direction, équipes internes, administrateur, vendeur), 219 couples écran et rôle, 10 largeurs : 0 débordement, 0 écran resté sur une page de refus ou d'attente.
33 couples affichent une page réelle à la place de la maquette (108 à 116, 169, 213, 280, 283).
Réglages d'essai : faux serveur, listes vides, toutes les permissions d'équipe accordées, département rattaché fictif, vendeur autorisé.
Non couvert : agents avec permissions partielles, listes remplies (textes longs, beaucoup de lignes), fenêtres de dialogue, qualité visuelle (aucune revue à l'œil).
