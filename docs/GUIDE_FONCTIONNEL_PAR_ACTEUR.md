# Boutik-École : guide fonctionnel par acteur

> Résumé ancien. Les guides à jour, par acteur, sont dans [`guides/`](guides/00_PRESENTATION_ET_PARCOURS.md).

État au 08/12/2026. Rien de ce qui est décrit comme nouveau (lots 2 à 6) n'est en ligne : le site publié et sa base
n'ont pas ces ajouts tant que la mise en ligne n'est pas autorisée.

## Comment lire les états
| État | Ce que cela veut dire |
|---|---|
| Testé en essai | L'écran et le serveur ont été vérifiés par des tests automatiques (serveur d'essai et base jetable). Pas encore essayé sur le vrai serveur. |
| Dépend d'un service externe | Le code est là, mais il faut un compte, une clé ou un fournisseur configuré. |
| Partiel | Une partie seulement répond à la demande ; la limite est dite. |
| Indisponible | Pas proposé. |

## Les comptes
- **Visiteur** (sans compte) : consulte la boutique, les annonces, les profils publics. Un compte est demandé au moment d'agir.
- **Client** : achète, suit ses commandes. Peut demander un profil **enseignant** ou **investisseur**.
- **Étudiant** : achète et, après les conditions vendeur, vend ; projets, candidatures, passeport, diplômes.
- **Organisation (entreprise)** : besoins, offres, concours, recrutement, co-organisation, équipe.
- **Département**, **Direction**, **Administration** : validations et suivi, chacun dans son périmètre.
- **Support** et **Finance** : membres de l'équipe de la plateforme, selon leurs permissions (la finance est intégrée à l'administration).

## Parcours ajoutés par les lots 2 à 6

### Tout compte connecté
| Où | Ce qu'on fait | État |
|---|---|---|
| Profil d'une personne | Page publique unique à rubriques : suivre, écrire, partager, site, bloquer ; badges avec leur critère | Testé en essai |
| Mes centres d'intérêt | Secteurs, filières, compétences ; alerte facultative (une par demi-journée au plus) | Testé en essai |
| Publier sur le réseau | « À qui s'adresse-t-elle ? » : propose la publication aux personnes concernées, sans la cacher aux autres | Testé en essai |
| Cercle, onglet « Mon domaine » | Publications qui correspondent à mes centres d'intérêt | Testé en essai |
| Messages | « Assistance Boutik-École » épinglée en tête ; archiver une conversation (pour soi, elle revient au message suivant) | Testé en essai |

### Enseignant (compte client ou département)
1. Menu « Espace enseignant » : grade, établissement, département, filière, spécialités, présentation, puis « Envoyer ma demande ».
2. Le chef du département concerné, la direction ou l'administration valide (« Valider les enseignants »). Aucun droit d'administration n'est donné.
3. Une fois validé : publications, travaux et collaborations (ajouter, modifier, supprimer), demandes d'encadrement
   (accepter, refuser avec un mot, terminer), « Mes ateliers et conférences » (gratuits), page publique.
- État : testé en essai.

### Étudiant et enseignant
Menu « Enseignants » (annuaire), page de l'enseignant, « Demander un encadrement », suivi dans « Mes encadrements ». Testé en essai.

### Investisseur (compte client)
1. Menu « Espace investisseur » : type, structure, présentation, types de soutien, secteurs, critères.
2. L'administration valide (« Valider les investisseurs »).
3. « Découvrir les projets » (publiés après examen, sans les contacts du porteur), favoris, « Demander des informations ».
4. « Suivis de projets » : messages, rendez-vous (accepté ou refusé par l'autre), proposition de soutien que le porteur
   accepte ou refuse, clôture motivée. Le porteur choisit si le soutien apparaît sur la page de l'investisseur.
- **Aucune somme ne transite** : un soutien est une intention écrite. Aucun paiement, aucune levée de fonds.
- État : testé en essai.

### Organisation : co-organiser et recevoir des inscriptions
1. Ouvrir son annonce, « Organiser : partenaires et inscrits ».
2. « Inviter une organisation » avec sa responsabilité et, si voulu, le droit de gérer les inscriptions. Elle accepte ou
   refuse dans « Co-organisations (invitations) ».
3. « Ouvrir les inscriptions » (annonces gratuites : concours, hackathons, appels à projets, formations), nombre de places.
4. Accepter ou ne pas retenir (motif) chaque inscrit ; l'étudiant est prévenu et peut se retirer.
- État : testé en essai. Les annonces payantes passent toujours par le site officiel de l'organisateur.

### Équipe d'assistance
La ligne « Assistance Boutik-École » ouvre la boîte de l'équipe (personnes en attente en premier). Une réponse prévient la
personne. Les « demandes d'aide » existantes restent inchangées. Testé en essai.

## Ce qui dépend d'un service externe
| Fonction | Ce qu'il faut | État |
|---|---|---|
| Paiements Mobile Money (MTN, Notch Pay, Tara) | Comptes prestataires et clés côté serveur ; rappels vérifiés par signature ou secret | Dépend d'un service externe ; aucun paiement réel essayé |
| Évaluations de compétences | Fournisseur d'évaluation configuré et actif (30 familles de métiers prévues) | Dépend d'un service externe |
| Lives et enregistrements | Service vidéo configuré | Dépend d'un service externe |
| Assistant Kéla, traduction | Service d'IA configuré | Dépend d'un service externe |
| Notifications sur le téléphone, SMS, e-mail | Service d'envoi configuré | Dépend d'un service externe |
| Ancrage blockchain des diplômes | Déployé mais jamais déclenché | Indisponible tant qu'il n'est pas essayé |

## Limites connues
- Événements officiels : créés par le département, la direction, l'administration et les enseignants validés (gratuits).
  Une organisation passe par ses annonces (concours, hackathon, appel à projets, formation). **Partiel** si l'on attend
  qu'une organisation crée elle-même un événement officiel.
- Concours notés avec jury : réservés au département et à l'administration.
- Diplômes : une personne autorisée contrôle le document ; Boutik-École ne remplace pas l'établissement.

## Menu de chaque compte
Liste tirée du code de l'application. « (vendeur) » : visible après avoir rempli les conditions vendeur.
« (selon permission) » : un agent support ou finance ne le voit que s'il a la permission.


### Client

- **Pages de base** : Marketplace · Revoir la présentation
- **Mes achats** : Mes commandes · Suivi détaillé de mes commandes · Mes téléchargements · Mes favoris · Mes collections · Mes adresses · Mes avis · Mes devis · Mes réclamations · Comparer des offres · Mes litiges · Mes organisations (équipes)
- **Découvrir et participer** : Mentors · Enseignants · Espace enseignant · Espace investisseur · Suivis de projets (intérêts et soutiens) · Concours, bourses et hackathons · Innovations (SOS, défis, victoires) · Événements · Mes événements (inscriptions et reçus) · Hackathons et concours · Opportunités pour moi · Communauté et vitrine · Départements · Marché des vœux · Duels de talents · Résultats des duels · Lancer un duel · Atelier en direct · Reels et lives · Statistiques de créateur · Mon profil créateur : rubriques et épingles · Mes abonnés · Mes abonnements · Créateurs à suivre · Replays des lives · Mes replays (hôte) · TOP 100 national des talents · Défis et récompenses · Parrainer et gagner · J’ai un code de parrainage · Évaluations de compétences · Missions sur mesure · Impact de Boutik-École
- **Communication** : Messages · Notifications · Alertes et opportunités
- **Espace vendeur** : Devenir vendeur (conditions)
- **Projets et création** : Publier un vœu · Mes vœux
- **Mon parcours** : Mon espace · Premiers pas · Mes diplômes · Mes certificats · Mon QR personnel · Mes besoins publiés · Dossiers de mission
- **Mon compte** : Informations personnelles · Paramètres · Langue et affichage · Mes données et confidentialité · Centre de sécurité · Vérification en 2 étapes · Canaux et notifications · Préférences d’alertes · Mes centres d’intérêt · Économie de données · Personnes bloquées · Aide et support · Guide d’utilisation · Centre de confiance · Conditions générales · Se déconnecter

### Étudiant

- **Pages de base** : Marketplace · Revoir la présentation
- **Mes achats** : Mes commandes · Suivi détaillé de mes commandes · Mes téléchargements · Mes favoris · Mes collections · Mes adresses · Mes avis · Mes devis · Mes réclamations · Comparer des offres · Mes litiges · Mes organisations (équipes)
- **Découvrir et participer** : Mentors · Enseignants · Mes encadrements · Suivis de projets (intérêts et soutiens) · Concours, bourses et hackathons · Innovations (SOS, défis, victoires) · Événements · Mes événements (inscriptions et reçus) · Hackathons et concours · Opportunités pour moi · Communauté et vitrine · Départements · Marché des vœux · Duels de talents · Résultats des duels · Atelier en direct · Reels et lives · Statistiques de créateur · Mon profil créateur : rubriques et épingles · Mes abonnés · Mes abonnements · Créateurs à suivre · Replays des lives · Mes replays (hôte) · TOP 100 national des talents · Mon score de talent · Défis et récompenses · Parrainer et gagner · J’ai un code de parrainage · Évaluations de compétences · Missions sur mesure · Impact de Boutik-École
- **Communication** : Messages · Notifications · Alertes et opportunités
- **Espace vendeur** : Devenir vendeur (conditions) · Mes boutiques (vendeur) · Tableau de bord (vendeur) · Mes annonces (vendeur) · Commandes reçues (vendeur) · Mes tarifs de livraison (vendeur) · Devis reçus (vendeur) · Relevé de ventes et de missions (PDF) (vendeur) · Stocks (vendeur) · Revenus (vendeur) · Statistiques (vendeur) · Publier un service (vendeur) · Conformité du compte (vendeur) · Offres classées pour vous · Mon dossier · Besoins à pourvoir
- **Projets et création** : Mes documents · Mon CV vivant · Tableau de bord du studio · Connecter mes outils · Aller en direct · Programmer un live · Lancer une campagne de financement · Publier un vœu · Mes vœux · Registre des innovations · Kit à partager · Mes missions et jalons · Soumettre mon projet · Accompagnement de mes projets · Journal du projet
- **Mon parcours** : Mon espace · Mon passeport Talent 360° · Mes diplômes · Mes certificats · Mon QR personnel · Mes besoins publiés · Dossiers de mission
- **Mon compte** : Informations personnelles · Paramètres · Langue et affichage · Mes données et confidentialité · Centre de sécurité · Vérification en 2 étapes · Canaux et notifications · Préférences d’alertes · Mes centres d’intérêt · Économie de données · Personnes bloquées · Aide et support · Guide d’utilisation · Centre de confiance · Conditions générales · Se déconnecter

### Organisation

- **Pages de base** : Marketplace · Revoir la présentation
- **Mes achats** : Mes commandes · Suivi détaillé de mes commandes · Mes téléchargements · Mes favoris · Mes collections · Mes adresses · Mes avis · Mes devis · Mes réclamations · Comparer des offres · Mes litiges
- **Découvrir et participer** : Mentors · Enseignants · Co-organisations (invitations) · Concours, bourses et hackathons · Innovations (SOS, défis, victoires) · Événements · Mes événements (inscriptions et reçus) · Hackathons et concours · Opportunités pour moi · Communauté et vitrine · Départements · Marché des vœux · Duels de talents · Résultats des duels · Lancer un duel · Atelier en direct · Reels et lives · Statistiques de créateur · Mon profil créateur : rubriques et épingles · Mes abonnés · Mes abonnements · Créateurs à suivre · Replays des lives · Mes replays (hôte) · TOP 100 national des talents · Défis et récompenses · Parrainer et gagner · J’ai un code de parrainage · Missions sur mesure · Impact de Boutik-École
- **Communication** : Messages · Notifications · Alertes et opportunités
- **Espace organisation** : Fiche de l’organisation et vérification · Équipe de l’organisation · Campagnes d’évaluation · Vivier de talents de l’organisation · Demandes aux talents et réponses · Suivi des missions de l’organisation · Partenariats avec l’établissement · Forfaits de l’organisation · Mes organisations (invitations et espaces partagés) · Tableau de bord de l’organisation · Publier un besoin · Historique des besoins · Propositions reçues · Publier une offre (stage, emploi, mission) · Mes offres et candidatures · Publier un concours ou un hackathon · Mes concours · Rechercher des talents · Découvrir des talents classés · Défis d’innovation · Espace projet · Accueil B2B · Achats de l’organisation
- **Mon parcours** : Mon espace · Mes certificats · Mon QR personnel · Mes besoins publiés · Dossiers de mission
- **Mon compte** : Informations personnelles · Paramètres · Langue et affichage · Mes données et confidentialité · Centre de sécurité · Vérification en 2 étapes · Canaux et notifications · Préférences d’alertes · Mes centres d’intérêt · Économie de données · Personnes bloquées · Aide et support · Guide d’utilisation · Centre de confiance · Conditions générales · Se déconnecter

### Département

- **Pages de base** : Marketplace · Revoir la présentation
- **Mes achats** : Mes commandes · Suivi détaillé de mes commandes · Mes téléchargements · Mes favoris · Mes collections · Mes adresses · Mes avis · Mes devis · Mes réclamations · Comparer des offres · Mes litiges · Mes organisations (équipes)
- **Découvrir et participer** : Mentors · Enseignants · Espace enseignant · Valider les enseignants · Concours, bourses et hackathons · Innovations (SOS, défis, victoires) · Événements · Mes événements (inscriptions et reçus) · Hackathons et concours · Opportunités pour moi · Communauté et vitrine · Départements · Marché des vœux · Duels de talents · Résultats des duels · Lancer un duel · Atelier en direct · Reels et lives · Statistiques de créateur · Mon profil créateur : rubriques et épingles · Mes abonnés · Mes abonnements · Créateurs à suivre · Replays des lives · Mes replays (hôte) · TOP 100 national des talents · Défis et récompenses · Parrainer et gagner · Missions sur mesure · Impact de Boutik-École
- **Communication** : Messages · Notifications · Alertes et opportunités
- **Projets et création** : Mes documents · Opportunités · Mon CV vivant · Tableau de bord du studio · Connecter mes outils · Aller en direct · Programmer un live · Lancer une campagne de financement · Publier un vœu · Mes vœux · Registre des innovations · Kit à partager · Mes missions et jalons · Soumettre mon projet · Accompagnement de mes projets · Journal du projet
- **Administration** : Classement et talents (administration) · Espace du département · Console du département · Modération du réseau social · Registre des certificats · Catalogue du département · Espace jury · Vœux à valider · Campagnes à valider · Jalons de campagne à valider · Attribuer un besoin · Émettre un certificat · Révoquer un certificat · Demandes de certification (badge) · Pièces justificatives à examiner · Inviter un membre du département · Gérer les événements officiels · Rapport sponsors · Partenariats institutionnels · Validations institutionnelles
- **Mon parcours** : Mon espace · Mes certificats · Mon QR personnel · Mes besoins publiés · Dossiers de mission
- **Mon compte** : Informations personnelles · Paramètres · Langue et affichage · Mes données et confidentialité · Centre de sécurité · Vérification en 2 étapes · Canaux et notifications · Préférences d’alertes · Mes centres d’intérêt · Économie de données · Personnes bloquées · Aide et support · Guide d’utilisation · Centre de confiance · Conditions générales · Se déconnecter

### Direction

- **Pages de base** : Marketplace · Revoir la présentation
- **Mes achats** : Mes commandes · Suivi détaillé de mes commandes · Mes téléchargements · Mes favoris · Mes collections · Mes adresses · Mes avis · Mes devis · Mes réclamations · Comparer des offres · Mes litiges · Mes organisations (équipes)
- **Découvrir et participer** : Mentors · Enseignants · Valider les enseignants · Concours, bourses et hackathons · Innovations (SOS, défis, victoires) · Événements · Mes événements (inscriptions et reçus) · Hackathons et concours · Opportunités pour moi · Communauté et vitrine · Départements · Marché des vœux · Duels de talents · Résultats des duels · Lancer un duel · Atelier en direct · Reels et lives · Statistiques de créateur · Mon profil créateur : rubriques et épingles · Mes abonnés · Mes abonnements · Créateurs à suivre · Replays des lives · Mes replays (hôte) · TOP 100 national des talents · Défis et récompenses · Parrainer et gagner · Missions sur mesure · Impact de Boutik-École
- **Communication** : Messages · Notifications · Alertes et opportunités
- **Administration** : Classement et talents (administration) · Espace du département · Établissement et identité visuelle · Gérer les événements officiels · Rapport sponsors · Administration institutionnelle · Départements et filières · Partenariats institutionnels · Validations institutionnelles · Rapports consolidés · Finance · Registre financier
- **Mon parcours** : Mon espace · Mes certificats · Mon QR personnel · Mes besoins publiés · Dossiers de mission
- **Mon compte** : Informations personnelles · Paramètres · Langue et affichage · Mes données et confidentialité · Centre de sécurité · Vérification en 2 étapes · Canaux et notifications · Préférences d’alertes · Mes centres d’intérêt · Économie de données · Personnes bloquées · Aide et support · Guide d’utilisation · Centre de confiance · Conditions générales · Se déconnecter

### Administration

- **Pages de base** : Marketplace · Revoir la présentation
- **Mes achats** : Mes commandes · Suivi détaillé de mes commandes · Mes téléchargements · Mes favoris · Mes collections · Mes adresses · Mes avis · Mes devis · Mes réclamations · Comparer des offres · Mes litiges
- **Découvrir et participer** : Mentors · Enseignants · Valider les investisseurs · Valider les enseignants · Concours, bourses et hackathons · Innovations (SOS, défis, victoires) · Événements · Mes événements (inscriptions et reçus) · Hackathons et concours · Opportunités pour moi · Communauté et vitrine · Départements · Marché des vœux · Duels de talents · Résultats des duels · Lancer un duel · Atelier en direct · Reels et lives · Statistiques de créateur · Mon profil créateur : rubriques et épingles · Mes abonnés · Mes abonnements · Créateurs à suivre · Replays des lives · Mes replays (hôte) · TOP 100 national des talents · Défis et récompenses · Parrainer et gagner · Missions sur mesure · Impact de Boutik-École
- **Communication** : Messages · Notifications · Alertes et opportunités
- **Projets et création** : Mes documents · Opportunités · Mon CV vivant · Tableau de bord du studio · Connecter mes outils · Aller en direct · Programmer un live · Lancer une campagne de financement · Publier un vœu · Mes vœux · Registre des innovations · Kit à partager · Mes missions et jalons · Soumettre mon projet · Accompagnement de mes projets · Journal du projet
- **Espace organisation** : Fiche de l’organisation et vérification · Équipe de l’organisation · Campagnes d’évaluation · Vivier de talents de l’organisation · Demandes aux talents et réponses · Suivi des missions de l’organisation · Partenariats avec l’établissement · Forfaits de l’organisation · Mes organisations (invitations et espaces partagés) · Tableau de bord de l’organisation · Publier un besoin · Historique des besoins · Propositions reçues · Publier une offre (stage, emploi, mission) · Mes offres et candidatures · Publier un concours ou un hackathon · Mes concours · Rechercher des talents · Découvrir des talents classés · Défis d’innovation · Espace projet · Accueil B2B · Achats de l’organisation
- **Administration** : Centre d’administration · Classement et talents (administration) · Espace du département · Rattachement des comptes Département · Console du département · Modération du réseau social · Contrôle des diplômes · Registre des certificats · Catalogue du département · Espace jury · Vœux à valider · Campagnes à valider · Jalons de campagne à valider · Projets à examiner · Attribuer un besoin · Émettre un certificat · Révoquer un certificat · Demandes de certification (badge) · Pièces justificatives à examiner · Établissements et départements proposés · Suppressions de compte · Réinitialiser une double authentification · Organisations à vérifier · Forfaits des organisations · Séquestre et règle de répartition · Journal des incidents des bornes · Remettre une commande (code de retrait) · Établissement et identité visuelle · Modèles de notifications · Inviter un membre du département · Gérer les événements officiels · Rapport sponsors · Administration institutionnelle · Départements et filières · Partenariats institutionnels · Validations institutionnelles · Rapports consolidés · Administration globale · Rôles et permissions · Équipes et permissions · Rôles et périmètres · Intégrations · Fournisseurs d’évaluation · Validation des évaluations · Pages éditoriales · Innovation Radar · Finance · Registre financier · Kiosques et support · Livraison à domicile (réglage) · Promotions de la plateforme · Tarifs de livraison de la plateforme · Supervision des bornes · Comptes de test (administrateur)
- **Mon parcours** : Mon espace · Mes certificats · Mon QR personnel · Mes besoins publiés · Dossiers de mission
- **Mon compte** : Informations personnelles · Paramètres · Langue et affichage · Mes données et confidentialité · Centre de sécurité · Vérification en 2 étapes · Canaux et notifications · Préférences d’alertes · Mes centres d’intérêt · Économie de données · Personnes bloquées · Aide et support · Guide d’utilisation · Centre de confiance · Conditions générales · Se déconnecter

### Support

- **Pages de base** : Marketplace · Revoir la présentation
- **Mes achats** : Mes commandes · Suivi détaillé de mes commandes · Mes téléchargements · Mes favoris · Mes collections · Mes adresses · Mes avis · Mes devis · Mes réclamations · Comparer des offres · Mes litiges · Mes organisations (équipes)
- **Découvrir et participer** : Mentors · Enseignants · Concours, bourses et hackathons · Innovations (SOS, défis, victoires) · Événements · Mes événements (inscriptions et reçus) · Hackathons et concours · Opportunités pour moi · Communauté et vitrine · Départements · Marché des vœux · Duels de talents · Résultats des duels · Atelier en direct · Reels et lives · Statistiques de créateur · Mon profil créateur : rubriques et épingles · Mes abonnés · Mes abonnements · Créateurs à suivre · Replays des lives · Mes replays (hôte) · TOP 100 national des talents · Défis et récompenses · Parrainer et gagner · Missions sur mesure · Impact de Boutik-École
- **Communication** : Messages · Notifications · Alertes et opportunités
- **Administration** : Centre d’administration · Classement et talents (administration) (selon permission) · Modération du réseau social (selon permission) · Pièces justificatives à examiner (selon permission) · Établissements et départements proposés (selon permission) · Suppressions de compte (selon permission) · Réinitialiser une double authentification (selon permission) · Séquestre et règle de répartition (selon permission) · Journal des incidents des bornes (selon permission) · Remettre une commande (code de retrait) (selon permission) · Modèles de notifications (selon permission) · Intégrations (selon permission) · Fournisseurs d’évaluation (selon permission) · Validation des évaluations (selon permission) · Pages éditoriales (selon permission) · Finance (selon permission) · Registre financier (selon permission) · Kiosques et support (selon permission) · Supervision des bornes (selon permission)
- **Mon parcours** : Mon espace · Mes certificats · Mon QR personnel · Mes besoins publiés · Dossiers de mission
- **Mon compte** : Informations personnelles · Paramètres · Langue et affichage · Mes données et confidentialité · Centre de sécurité · Vérification en 2 étapes · Canaux et notifications · Préférences d’alertes · Mes centres d’intérêt · Économie de données · Personnes bloquées · Aide et support · Guide d’utilisation · Centre de confiance · Conditions générales · Se déconnecter

### Finance

- **Pages de base** : Marketplace · Revoir la présentation
- **Mes achats** : Mes commandes · Suivi détaillé de mes commandes · Mes téléchargements · Mes favoris · Mes collections · Mes adresses · Mes avis · Mes devis · Mes réclamations · Comparer des offres · Mes litiges · Mes organisations (équipes)
- **Découvrir et participer** : Mentors · Enseignants · Concours, bourses et hackathons · Innovations (SOS, défis, victoires) · Événements · Mes événements (inscriptions et reçus) · Hackathons et concours · Opportunités pour moi · Communauté et vitrine · Départements · Marché des vœux · Duels de talents · Résultats des duels · Atelier en direct · Reels et lives · Statistiques de créateur · Mon profil créateur : rubriques et épingles · Mes abonnés · Mes abonnements · Créateurs à suivre · Replays des lives · Mes replays (hôte) · TOP 100 national des talents · Défis et récompenses · Parrainer et gagner · Missions sur mesure · Impact de Boutik-École
- **Communication** : Messages · Notifications · Alertes et opportunités
- **Administration** : Centre d’administration · Classement et talents (administration) (selon permission) · Modération du réseau social (selon permission) · Pièces justificatives à examiner (selon permission) · Établissements et départements proposés (selon permission) · Suppressions de compte (selon permission) · Réinitialiser une double authentification (selon permission) · Séquestre et règle de répartition (selon permission) · Journal des incidents des bornes (selon permission) · Remettre une commande (code de retrait) (selon permission) · Modèles de notifications (selon permission) · Gérer les événements officiels (selon permission) · Intégrations (selon permission) · Fournisseurs d’évaluation (selon permission) · Validation des évaluations (selon permission) · Pages éditoriales (selon permission) · Finance (selon permission) · Registre financier (selon permission) · Kiosques et support (selon permission) · Supervision des bornes (selon permission)
- **Mon parcours** : Mon espace · Mes certificats · Mon QR personnel · Mes besoins publiés · Dossiers de mission
- **Mon compte** : Informations personnelles · Paramètres · Langue et affichage · Mes données et confidentialité · Centre de sécurité · Vérification en 2 étapes · Canaux et notifications · Préférences d’alertes · Mes centres d’intérêt · Économie de données · Personnes bloquées · Aide et support · Guide d’utilisation · Centre de confiance · Conditions générales · Se déconnecter
