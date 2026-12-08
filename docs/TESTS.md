# Résultats des tests (08 et 09/12/2026)

Aucun de ces tests n'a touché le site en ligne ni sa base. « Serveur d'essai » et « base jetable » ne prouvent pas le
comportement avec le vrai service.

## Réussis
| Famille | Résultat | Ce que cela prouve |
|---|---|---|
| Application Flutter, suite complète | 13 422 réussis, 0 échec | écrans et parcours avec un serveur d'essai |
| Images de référence | 322 réussies | l'apparence n'a pas changé sans le vouloir |
| Accès aux pages récentes depuis le menu (ajouté après la suite complète) | 44 réussis | chaque page s'ouvre pour l'acteur prévu |
| Base de données | 140 suites réussies (marketplace) et 4 autres suites (18, 65, 57, 23 vérifications) | règles et droits, sur base jetable |
| Dont cloisonnement des départements | 25 vérifications | un département n'agit pas sur un autre |
| Fonctions serveur (contrats et paiements, prestataire simulé) | 26 réussis | refus, signatures, rejeu, montants, pannes |
| Session partagée des fonctions, garde-fous des outils | 9 et 12 réussis | |
| Construction du site (`flutter build web --release`) | réussie | |
| `flutter analyze` | 0 erreur ; 154 remarques dont 25 avertissements | ménage non fait |

Les échecs rencontrés pendant ces passages venaient de tests qui attendaient d'anciennes règles (image obligatoire d'un
besoin, virements réservés à la finance, lives réservés) ou d'un chemin du lanceur ; ils ont été corrigés puis relancés.

## Ignorés (3, volontairement)
Captures d'écran et matrice d'écrans : lancées seulement à la demande.

## Non exécutés
| Tests | Raison |
|---|---|
| `h12_stock_concurrence` | demande un vrai serveur PostgreSQL |
| `supabase/tests/*_local.sql`, `*_rest.py`, `run_all_local.py` | demandent une base Supabase locale (Docker), non montée |
| `_shared/shared_test.ts`, `webhook_e2e.py`, `pay_e2e.py`, `mcp_e2e.py` | demandent Deno, non installé |
| Playwright (`e2e/`) et `supabase/tests/live/` | visent le site ou le service en ligne : interdits sans votre accord |

## Impossibles sans service externe ou action du ou de la propriétaire
Paiement réel (Notch Pay, Tara, MTN, Orange), SMS et e-mails réels, notification sur un appareil, live et enregistrement,
connexion aux réseaux sociaux, évaluations par un fournisseur, application Android ou iOS sur appareil.
