# Audit responsive (29 novembre 2026)

L'application est en **Flutter** : il n'y a ni CSS, ni Tailwind, ni balises `img`. Les consignes `clamp()`, Grid, Flexbox, `sm:`/`md:` se traduisent par `LayoutBuilder`, `MediaQuery`, `Flex`, `Wrap` et des grilles calculées selon la largeur.

## Ce qui existe

| Élément | Mesure |
|---|---|
| Écrans de format mobile (dessinés sur 390 px) | 244 |
| Écrans larges (consoles web, bornes, tablettes : 720 à 1500 px) | 71 |
| Positions fixes (`gP`) dans les écrans issus de la maquette | environ 25 600 |
| Fichiers « réels » utilisant `LayoutBuilder` | 8 sur 264 (comptage par fichier) |
| Fenêtres `AlertDialog` | 160 |
| Largeurs en dur de 320 px ou plus dans les écrans réels | 60 |

## Comportement actuel (lu dans `lib/figma/gen.dart` et `tp_ui.dart`)

- Téléphone : plein écran, la maquette de 390 px est mise à l'échelle.
- Tablette et ordinateur : un écran mobile s'affiche dans **une colonne centrée de 480 px**. Rien n'est cassé par construction, mais l'espace n'est pas exploité.
- Consoles (1272–1500 px) sur écran étroit : barre d'application, menu en tiroir, contenu réduit.
- Écrans 720–999 px : réduits à la largeur disponible.

Cet audit vient de la lecture du code. **Aucune validation écran par écran entre 320 et 2560 px n'a été faite.**

## Points de rupture proposés

Mobile < 768 ; tablette 768–1023 ; bureau 1024–1439 ; grand ≥ 1440. Un seul fichier (`lib/figma/live/breakpoints.dart`) à créer et à utiliser partout.

## Plan par étapes

| Étape | Contenu | Fichiers principaux | Résultat attendu |
|---|---|---|---|
| 1 | Points de rupture et coquille commune : barre latérale à partir de 1024 px, menu du bas en dessous, largeur de contenu selon l'appareil | `breakpoints.dart` (nouveau), `gen.dart`, `tp_ui.dart` | Toute l'application profite de la barre latérale et d'une meilleure largeur |
| 2 | Listes en grilles (1, 2, 3 ou 4 colonnes) : accueil, marketplace, services, talents, projets, opportunités | `marche/*`, `services.dart`, `project_cards.dart`, `opportunites_screens.dart` | Les catalogues utilisent l'espace |
| 3 | Formulaires en deux colonnes à partir de la tablette ; fenêtres et feuilles limitées à 480–640 px | `tp_ui.dart` et les formulaires | Formulaires lisibles |
| 4 | Remplacer, écran par écran, la mise en page à positions fixes par une mise en page souple, en commençant par les écrans les plus utilisés (comme l'écran 58 et l'écran 02 refaits le 29 novembre) | `lib/figma/g/*` | Vraie adaptation ; le gros du travail |
| 5 | Tests de débordement à 320, 390, 768, 1024, 1440 et 2560 px sur chaque écran | `test/responsive/` (nouveau) | La validation demandée |

L'étape 4 porte sur 244 écrans : elle ne se fait pas en une fois. Les étapes 1, 2, 3 et 5 donnent le gain visible le plus rapide.

## Fait le 29 novembre (branche `correctifs-ui`)

| Fichier | Changement |
|---|---|
| `lib/figma/live/responsive.dart` (nouveau) | Points de rupture 768 / 1024 / 1440, barre latérale à partir de 1024 px, largeurs et colonnes |
| `lib/app.dart` | Coquille adaptative autour de toute l'application |
| `lib/figma/gen.dart`, `menu_global.dart` | Menu du bas retiré quand la barre latérale est visible |
| `lib/figma/live/tp_ui.dart` | Formulaires : largeur naturelle et centrée (720 à 880 px) à partir de 768 px |
| `marche/marche_widgets.dart`, `marche_catalogue.dart` | Grilles de 2 à 6 colonnes, contenu limité à 1600 px |
| `lib/core/theme/app_theme.dart` | Fenêtres limitées à 560 px, feuilles du bas à 640 px |
| `test/responsive/tous_les_ecrans_test.dart` (nouveau) | 315 écrans aux largeurs 320, 390, 768, 1024, 1440 et 2560 px |

**Résultat du contrôle :** aucun débordement détecté. Limites : compte étudiant seulement, listes vides, fenêtres et formulaires non remplis, texte tronqué par des points de suspension non signalé.

## Fait ensuite : pages principales en vraie version tablette et ordinateur

À partir de 768 px, ces écrans ne sont plus l'écran de téléphone centré (`lib/figma/live/desktop_pages.dart`) : accueil (03), profil personnel (10), mon catalogue (61), projets (78), messages (52), réseau social (244), Kéla (231) et mes collections (25b). Barre latérale à partir de 1024 px, menu du bas sur tablette, grilles de 2 à 4 colonnes (les grilles de produits vont jusqu'à 6), texte qui grandit avec la largeur.

Deuxième série (`desktop_more.dart`) : explorer, résultats et favoris (toute la largeur), notifications (50), commandes (45), événements (100), panier (06), Talent Passport (74), parrainage (240), profil d'une autre personne et accueil d'une organisation.

Gardent la présentation de téléphone : le profil d'une organisation (écran 10) et les autres écrans issus de la maquette.

## Reste à faire

- Les autres écrans issus de la maquette (positions fixes) restent une colonne de 480 px au plus : les passer en mise en page souple, écran par écran.
- Contrôler avec des données réelles et les autres profils.
- Taille des textes selon l'appareil (non modifiée).
