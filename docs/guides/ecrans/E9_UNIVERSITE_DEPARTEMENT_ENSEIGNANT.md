# E9 · Université, département, enseignant (10/12/2026)

Rédigé d'après le code et les fonctions serveur. Les droits sont toujours contrôlés par le serveur : cacher un bouton ne suffit
jamais, et modifier un identifiant dans une requête ne donne accès à rien.

> **Pas encore en ligne.** Les nouveautés du 10/12 (migrations `20261210010000`, `20261210020000`, `20261210030000`) sont testées
> sur une base jetable, mais ne seront disponibles sur le site qu'après votre accord. Non vérifié sur un appareil avec un compte réel.

## 1. Université

Accès par le menu : « Universités », « Mon université (inscription et gestion) », et « Universités : demandes et suspensions »
(administration).

| Écran / bouton | Acteur | Comportement | Limites |
|---|---|---|---|
| Inscrire mon université (`/universite`) | Compte connecté | Demande « En attente de vérification » ; on peut joindre jusqu'à 5 justificatifs (privés). | Un seul dossier en cours. |
| Demandes (`/admin/universites`) | Administration | Ouvrir les justificatifs, vérifier, valider ou refuser (motif obligatoire). | — |
| Suspendre / rétablir | Administration | Suspension motivée : la page publique et les droits des responsables sont retirés. | — |
| Modifier les informations, changer le logo | Administrateur, responsable | Présentation, mission, historique, adresse, contacts, logo (image, 2 Mo). | — |
| Départements et filières | Administrateur, responsable, gestionnaire | Ajoute, modifie, supprime les filières rattachées à un département. | — |
| Publications | Selon le rôle | Actualité, annonce, communiqué, événement, projet, innovation, appel à projets, opportunité. En attente = jamais public. | — |
| Communiqués officiels des départements | Administrateur, responsable | Valider ou refuser (motif) les « Informations officielles » proposées par les départements. | — |
| Collaborations | Administrateur, responsable | Choisir une université inscrite ; l'AUTRE accepte ou refuse ; on peut mettre fin. | — |
| Statistiques et journal | Administrateur, responsable | Chiffres calculés sur les données ; journal des actions. | — |
| Page publique (`/universites/:id`) | Tous | Présentation, mission, historique, structure, filières, publications par rubrique, collaborations, contact. | Une rubrique vide ne s'affiche pas. |
| Attribuer un rôle | Administrateur, responsable | Recherche par e-mail exact, ou par nom parmi les seuls comptes rattachés à l'université. | — |

## 2. Département

Accès : « Pages des départements » (`/departements`, avec recherche), « Projets d'innovation » (`/projets-innovation`).

| Écran / bouton | Acteur | Comportement | Limites |
|---|---|---|---|
| Nouvelle publication | Responsable, contributeur autorisé | Type, public visé (tous, université, département), images et vidéos (public), documents (selon le public visé), brouillon ou envoi. | Les images et vidéos ne sont possibles que pour une publication publique. |
| Réseau social | — | Une publication publique publiée apparaît dans le fil commun avec « Publié par » et « Validé par » ; elle en sort si elle est archivée ou refusée. | — |
| Information officielle | Responsable de l'université | Reste en attente jusqu'à la validation de l'université. | Le département ne peut pas se valider lui-même. |
| Droits des contributeurs | Responsable | Choisir les types autorisés et le droit de joindre des fichiers. | Un contributeur ne valide rien. |
| Page publique (`/departements/:id`) | Selon le public visé | Onglets Présentation, Actualités, Filières, Enseignants, Projets, Événements, Réalisations, Collaborations ; bouton Suivre. | — |
| Projets d'innovation | Étudiant → responsable → direction | Proposer, examiner (retenir, demander des corrections, refuser), transmettre à la direction, qui décide. | La direction ne voit un projet qu'après transmission. |

## 3. Enseignant

Accès : « Espace enseignant » puis « Tableau de bord et agenda » (`/enseignant/tableau`).

| Écran | Acteur | Comportement | Limites |
|---|---|---|---|
| Tableau de bord et agenda | Enseignant | Ce qui attend une réponse, chiffres constatés, prochaines dates. | Pas de rappel par e-mail. |
| Espace de travail (`/enseignant/travail`) | Enseignant validé | Sujets, ressources (privée, étudiants encadrés, publique), recherche, offres, carnet, encadrements (réunions, documents, fichiers, corrections, évaluations). | — |
| Publications, laboratoire, expertise (`/enseignant/recherche`) | Enseignant validé | Publications scientifiques détaillées, prototypes avec journal, domaines d'expertise. | L'expertise est « déclarée par l'enseignant », pas certifiée. |
| Entreprises et investisseurs (`/collaborations-enseignants`) | Enseignant validé, entreprise ou investisseur validé | Proposer ; l'autre partie accepte ou refuse ; terminer. | — |
| Soutenances et jurys (`/soutenances`) | Encadrant, jurés, étudiant | Programmer, préparer, inviter, accepter, noter sur 20, publier le résultat. | L'étudiant ne voit notes et moyenne qu'après publication. |
| Prestations et séances (`/prestations`) | Enseignant et demandeur | Séances avec places et inscriptions ; suivi à démarrer, en cours, livrée, clôturée. | Aucun paiement géré ici. Pour le mentorat et l'expertise, l'inscription suit l'acceptation de la demande. |
| Carnet d'invention (`/carnet/:id`) | Auteur, coauteurs | Versions datées avec empreinte, preuves (privées), coauteurs par e-mail exact. | Ce n'est pas un dépôt de brevet ni une preuve légale. |
| Profil académique (`/enseignants/:id/profil`) | Tous (selon visibilité) | Parcours, sujets, publications, travaux, innovations, expertise, encadrements, offres, événements, activité. | Seuls les éléments publics sont montrés. |

## 4. Côté étudiant

| Où | Ce qui est possible | Limites |
|---|---|---|
| Page d'un enseignant | Voir ses sujets ouverts et ressources autorisées, demander un sujet. | Les ressources réservées s'ouvrent après acceptation de l'encadrement. |
| Suivi d'un encadrement | Étapes, réunions, documents, fichiers, corrections, évaluations partagées. | Seulement ses propres encadrements. |
| `/soutenances`, `/prestations` (depuis « Enseignants ») | Ses soutenances, ses inscriptions et prestations. | — |

Non couvert : assistant IA d'accompagnement et paiements (réservés au ou à la propriétaire).
