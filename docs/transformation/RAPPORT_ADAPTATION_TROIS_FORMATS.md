# Adaptation téléphone / tablette / ordinateur — état au 6 décembre 2026

Document de suivi. Tous les contrôles ci-dessous utilisent un serveur factice et des comptes de test : ils ne prouvent rien sur un compte ou un serveur réels.
Rien n'est publié : les changements sont locaux sur la branche `cursor-travail`.

## Inventaire
- 431 cibles : les écrans du registre (`/s/<id>`) et les routes écrites à la main.
- 5 formats : 390×844, 700×1000, 820×1180 (tablette portrait), 1180×820 (tablette paysage), 1536×864 (ordinateur).
- Comptes : administrateur, étudiant, organisation (3 passages, 2 155 cas chacun).
- Détail par cible : `matrice_ecrans.csv` (meilleur résultat des trois comptes, puis détail par compte).

## Résultats automatiques (rendu, pas d'exception, emprise horizontale, défilement horizontal de page)
| Mesure | Résultat |
|---|---|
| Exceptions de rendu (débordement, contrainte) | 0 sur 6 465 cas |
| Cellules cible×format « ok » (meilleur compte) | 2 083 sur 2 155 |
| Cellules « étroit » | 68 |
| Cellules « défilement horizontal » | 4 (`/atelier`) |

Les 29 cibles qui ont au moins une cellule signalée :
- Formulaires et écrans d'attente volontairement centrés (colonne étroite sur fond dégradé) : ouverture (01, S1), inscription et connexion (02, 11 à 18c), A1, A3, L1, 41, bornes (206 à 210), 287. Revus visuellement en tablette portrait : composition correcte, non modifiés.
- `/atelier` : rangée d'onglets qui défile ; la page ne défile pas horizontalement.
- `/offres`, `/campagnes`, `/paiements` : recomposées depuis (cartes en colonnes, colonne élargie) ; la matrice n'a pas été relancée après cette correction.
- `/notif`, `/paiement` : lanceur et fil de paiement, étroits par conception.

## Corrections faites dans cette série
- Seuil tablette à 600 px ; menu latéral replié en icônes sur tablette, déployé à partir de 800 px.
- Tableau de bord organisation composé comme la maquette 187, avec les données réelles (vides si absentes) ; pas de colonne « Compatibilité » (aucune donnée de correspondance besoin/proposition).
- Menus des consoles du personnel : Administration (finances intégrées + groupe « Outils » pour les outils d'administration écrits à la main), Direction (groupe « Outils »), Support, Département ; rôle Finance conservé tel quel, aucun rôle recréé.
- Grilles de cartes et colonne élargie sur tablette et ordinateur pour les pages « réelles ».

## Tests lancés (données de test)
- Suite complète hors captures de référence : 13 318 réussis, 2 ignorés, 0 échec (avant les dernières retouches de pages).
- Mise en page, navigation et parcours : 12 665 réussis, 1 ignoré, 0 échec (après les dernières retouches).
- Captures de référence : 322 sur 322.
- Analyse : aucune erreur, 145 infos.

## Non vérifié
- Aucun contrôle sur le vrai site ni sur un vrai compte.
- Les cartes en colonnes et les graphiques n'ont pas été vus avec de vraies données.
- Comparaison à la maquette Figma : structure, menus et composition des consoles 127, 139, 145, 108 vérifiées par captures ; les blocs de données (courbes, objectifs, assistante) restent vides sans données, par choix (aucune valeur inventée).
- Les revues visuelles par écran et par format portent sur un échantillon, pas sur les 431 cibles.
- Aucun essai sur appareil ou navigateur réel de l'utilisateur.
