# E9 · Université, département, enseignant (09/12/2026)

Rédigé d'après le code et les fonctions serveur (migrations `20261209110000`, `20261209120000`, `20261209130000`).
Les droits sont toujours contrôlés par le serveur : cacher un bouton ne suffit jamais, et modifier un identifiant dans une requête ne donne accès à rien.
Non vérifié sur un appareil avec un compte réel (saisie de mot de passe impossible pour l'assistant).

## 1. Université (`/universite`, `/universites`, `/universites/:id`, `/admin/universites`)

| Écran / bouton | Acteur | Conditions | Comportement | Résultat | Limites |
|---|---|---|---|---|---|
| Mon université | Tout compte connecté | Connexion | Sans rattachement : explique la procédure et propose « Inscrire mon université ». | Voir le statut de ma demande. | Un seul dossier en cours à la fois. |
| Inscrire mon université | Responsable demandeur | Connexion, nom officiel et fonction renseignés | Enregistre la demande (statut « En attente de vérification »). | L'équipe d'administration est saisie ; rien n'est « vérifié » à ce stade. | Les justificatifs (pièces jointes) ne sont pas encore reliés au stockage. |
| Demandes des universités (`/admin/universites`) | Équipe d'administration | Droit d'administration (vérifié par le serveur) | Commencer la vérification, valider, refuser (motif obligatoire). | À la validation : l'université est créée vérifiée, le demandeur devient administrateur, il est notifié. | — |
| Modifier les informations | Administrateur, responsable | Université vérifiée | Présentation, adresse, site, contacts. | Enregistré et inscrit au journal. | Logo : champ prévu, envoi de fichier non relié. |
| Activer / masquer la page publique | Administrateur, responsable | Université vérifiée | Rend visible la présentation, les départements, les publications « publiées » et les collaborations actives. | Page `/universites/:id`. | Aucune donnée inventée : une page vide reste vide. |
| Départements | Administrateur, responsable, gestionnaire | Université vérifiée | Ajoute un département de CETTE université. | Département vérifié. | Pas de facultés/écoles imbriquées dans l'écran (le modèle serveur les prévoit : `level`, `parent_id`). |
| Rôles (retirer) | Administrateur, responsable, gestionnaire | Rang supérieur au rôle retiré | Retire un rôle ; il doit rester un administrateur. | Journal tenu. | L'attribution d'un rôle à une personne choisie n'a pas encore d'écran de recherche de compte (la fonction serveur existe). |
| Publications | Selon le rôle | Université vérifiée | Responsables : publient directement. Chef de département : publie ses contenus ordinaires, jamais « officiel ». Autres : en attente. | Statuts : brouillon, en attente, publiée, refusée, archivée. En attente = jamais public. | — |
| Collaborations | Administrateur, responsable | Université vérifiée | Propose ; l'AUTRE université (ou l'administration si elle n'a pas de compte) accepte. | Active = visible sur la page publique. | — |
| Journal des actions | Administrateur | — | Liste qui a fait quoi. | — | — |

## 2. Département (`/departement/page`, `/departements/:id`)

| Écran / bouton | Acteur | Conditions | Comportement | Résultat | Limites |
|---|---|---|---|---|---|
| En attente de rattachement | Compte Département non rattaché | — | Explique les 3 étapes et propose d'écrire à l'administrateur. | À son rattachement, tous les onglets s'ouvrent. | Pas de lecture partielle avant rattachement (volontaire : aucune donnée d'un département n'est montrée sans rattachement). |
| Mon profil (chef de département) | Chef de département | — | Profil de responsable : personne, fonction, département, accès à son espace. | — | Pas de compétences/portfolio/CV étudiants. |
| Modifier la présentation | Responsable de CE département | Rattachement valide | Présentation, mission, e-mail, site. | Journal tenu. | — |
| Activer la page publique | Responsable | Département vérifié | Rend la page visible. | `/departements/:id`. | — |
| Nouvelle publication | Responsable ou contributeur | — | Responsable : publiée tout de suite sauf « Information officielle ». Contributeur : en attente. | Le responsable valide ou refuse (motif). | Information officielle : validation par un responsable de l'université. |
| Contributeurs | Responsable | Personne rattachée à CE département | Ajoute / retire ; la personne est notifiée. | Peut proposer des publications. | Pas d'autre droit (ni validation, ni page). |

## 3. Enseignant (`/enseignant/travail`)

| Bloc | Acteur | Conditions | Comportement | Limites |
|---|---|---|---|---|
| Sujets proposés | Enseignant validé | Profil approuvé | Crée, ferme, rouvre ses sujets ; les étudiants voient les sujets ouverts. | La demande d'encadrement passe par l'écran existant. |
| Ressources pédagogiques | Enseignant validé | — | Privée, étudiants encadrés ou publique ; suppression. | Lien seulement (pas de dépôt de fichier). |
| Projets de recherche | Enseignant validé | — | Privé par défaut ; public sur choix. | Pas de liste de co-auteurs. |
| Réunions | Enseignant et étudiant d'un encadrement accepté | — | Proposition, puis confirmation par l'AUTRE partie. | Pas de rappel automatique par e-mail. |
| Documents et commentaires | Mêmes parties | — | Même titre = nouvelle version ; commentaires de correction. | Liens seulement. |

Non couvert : mentorat entrepreneurial, prestations d'expertise rémunérées, formations et masterclass, relations investisseurs, carnet d'invention, assistant IA d'accompagnement.
