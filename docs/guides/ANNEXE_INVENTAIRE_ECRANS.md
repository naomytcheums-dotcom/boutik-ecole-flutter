# Annexe : inventaire des écrans, relevé automatiquement dans le code

Cette annexe liste ce que chaque fichier d’écran affiche : titres, rubriques, boutons, champs, icônes. Elle est **relevée
automatiquement** : elle ne dit pas le résultat de chaque action (voir les guides par acteur pour cela) et peut manquer
les libellés composés à l’exécution. Un « $… » désigne une valeur calculée (nom, montant, date).

## `lib/figma/live/access.dart`
- **Boutons** : Réessayer

## `lib/figma/live/accompagnement.dart`
Écrans : SupportRequestsScreen
- **Titres de page** : Accompagnement
- **Rubriques** : Mes demandes · Demandes à traiter
- **Boutons** : Nouvelle demande · Prendre en charge · Répondre · Refuser · Annuler

## `lib/figma/live/account_phones.dart`
- **Boutons** : Annuler · Garder · Retirer · Plus tard · Compléter
- **Champs** : Numéro de téléphone · Nom du numéro (facultatif)
- **Icônes (nom affiché au survol)** : Retirer ce numéro

## `lib/figma/live/account_security.dart`
- **Boutons** : Annuler

## `lib/figma/live/admin.dart`
- **Boutons** : Annuler
- **Interrupteurs et cases** : Compte suspendu

## `lib/figma/live/admin_consoles.dart`
- **Boutons** : Fermer

## `lib/figma/live/admin_equipes.dart`
Écrans : AdminTeamsScreen, SecurityFlagsScreen
- **Champs** : Nom ou e-mail · Nom ou e-mail (3 caractères au moins)
- **Icônes (nom affiché au survol)** : Rechercher

## `lib/figma/live/assistance.dart`
Écrans : SupportChatScreen, SupportChatInboxScreen
- **Titres de page** : Assistance : conversations
- **Rubriques** : Badges
- **Boutons** : Réessayer
- **Champs** : Votre message
- **Icônes (nom affiché au survol)** : Joindre un fichier · Envoyer

## `lib/figma/live/atelier.dart`
Écrans : AtelierScreen
- **Titres de page** : Atelier en direct
- **Boutons** : Réessayer · Regarder · S’inscrire à l’événement · Partager · Lancer un live · Programmer un live · Lancer · Modifier · Annuler · Ouvrir la régie · Statistiques · Statistiques de créateur · Garder le live · Annuler le live
- **Champs** : Titre, animateur ou #hashtag · Motif (facultatif)
- **Icônes (nom affiché au survol)** : Effacer la recherche · Fermer

## `lib/figma/live/atelier_action.dart`
- **Icônes (nom affiché au survol)** : Fermer

## `lib/figma/live/atelier_form.dart`
Écrans : LivePrepareScreen
- **Champs** : Rechercher une entreprise vérifiée
- **Icônes (nom affiché au survol)** : Moins de séances · Plus de séances

## `lib/figma/live/auth.dart`
- **Boutons** : Plus tard · Lire et accepter · Fermer · Renvoyer le lien · Code de secours · Annuler · Vérifier · Saisir à la main · Détecter · Se déconnecter · Changer ma photo
- **Champs** : Code à 6 chiffres

## `lib/figma/live/chat.dart`
- **Champs** : Écrire un message…

## `lib/figma/live/chat_server.dart`
- **Boutons** : Annuler · Signaler · Charger les messages précédents
- **Champs** : Que s’est-il passé ? · Écrire un message…
- **Icônes (nom affiché au survol)** : Plus

## `lib/figma/live/client_space.dart`
Écrans : MyReviewsScreen
- **Titres de page** : Mes avis
- **Boutons** : Retirer · Garder

## `lib/figma/live/coequipiers_screens.dart`
Écrans : TeammatesScreen, MateInvitesSheet, MateCategoriesAdminSheet, TeammateChatScreen
- **Boutons** : Annuler · Envoyer · Réinitialiser · Appliquer · Se connecter · Écrire à ${i[ · Refuser · Accepter · Ajouter une catégorie · Écrire · Enregistrer · Supprimer
- **Champs** : Message (facultatif) · Filière · Nom affiché · Mots-clés de compétence · Catégorie · Pourquoi vous l’invitez, pour quel projet… · Génie informatique, Gestion… · Compétence, filière, nom… · Juristes · droit, juridique, contrat · Votre message…
- **Icônes (nom affiché au survol)** : Mes invitations · Rechercher · Modifier · Supprimer · Envoyer

## `lib/figma/live/collections_screens.dart`
Écrans : CollectionSheet, SaveSheet, CollectionsPage
- **Titres de page** : Mes collections
- **Rubriques** : Ajouter depuis mes favoris
- **Boutons** : Annuler · Créer · Voir le produit · Créer une collection · Supprimer
- **Champs** : Nom · Visibilité · Cadeaux d’anniversaire · Nouvelle collection
- **Icônes (nom affiché au survol)** : Modifier · Supprimer · Retirer · Ajouter

## `lib/figma/live/communities_screens.dart`
Écrans : CommunityCreateScreen, CommunityScreen, CommunityPendingScreen
- **Boutons** : Se connecter · Ajouter une réponse
- **Champs** : Question · Réponse ${i + 1} · Nom de la personne · Écrire dans ${c.name}…
- **Icônes (nom affiché au survol)** : Joindre une photo, une vidéo ou un lien · Fond design · Sondage · Publier

## `lib/figma/live/community_exchanges.dart`
- **Boutons** : Se connecter · Publier la réponse · Publier la question · Le ${when.day} ${_mois[when.month - 1]} ${when.year} · À ${when.hour.toString().padLeft(2,  · Créer l’événement · Créer un événement · Supprimer · Partager
- **Champs** : Titre · Lieu ou lien (facultatif) · Détails (facultatif) · Écrire au groupe… · Aidez votre camarade… · Ex. Quelqu’un a déjà fait le TP de réseaux ? · Ex. Révision Réseaux : examen demain
- **Icônes (nom affiché au survol)** : Envoyer · Supprimer

## `lib/figma/live/community_explore.dart`
Écrans : CommunityExploreScreen
- **Titres de page** : Communautés
- **Rubriques** : Pour toi · Populaires cette semaine · Toutes les communautés
- **Champs** : Un groupe, une compétence, une filière, une promo
- **Icônes (nom affiché au survol)** : Effacer la recherche

## `lib/figma/live/community_media.dart`
- **Boutons** : Annuler · Ajouter
- **Champs** : https://…
- **Icônes (nom affiché au survol)** : Retirer la pièce jointe

## `lib/figma/live/community_moderation.dart`
- **Boutons** : Retirer · Garder · Rétablir

## `lib/figma/live/company_billing.dart`
- **Rubriques** : Facturation des achats
- **Boutons** : Enregistrer la facturation · Retirer

## `lib/figma/live/company_home.dart`
Écrans : CompanyHomeScreen, CompanyPlansSheet, CompanyPlansAdminScreen
- **Titres de page** : Forfaits des organisations
- **Rubriques** : Ce que fait l’organisation · Actions rapides · Explorer Boutik-École · Demandes à activer · Forfaits (prix et quotas)
- **Boutons** : Réessayer · Équipe de l’organisation · ${n( · Partenariats avec l’établissement${ref.watch(orgPartnershipsPendingProvider) > 0 ?  · Publier un besoin · Publier une offre (stage, emploi, mission) · Publier un concours ou un hackathon · Rechercher des talents · Payer par Mobile Money · Paiement reçu : activer · Fermer · Mes paiements · Payer autrement : demander l’activation à l’administrateur · Annuler · Remplacer quand même · Enregistrer
- **Champs** : Nom · Prix (FCFA) · Durée (jours) · Besoins actifs (999 = illimité) · Offres actives (999 = illimité) · Concours actifs · Description
- **Icônes (nom affiché au survol)** : Retour · Notifications · Menu du compte · Modifier

## `lib/figma/live/company_public_page.dart`
Écrans : CompanyPublicPage
- **Rubriques** : Notre mission · Offres en cours · Défis et concours · Besoins en cours
- **Boutons** : Réessayer · Visiter le site · Modifier la fiche · Créer une publication · Écrire
- **Icônes (nom affiché au survol)** : Partager la page de l’organisation

## `lib/figma/live/company_purchases.dart`
Écrans : CompanyPurchasesScreen
- **Titres de page** : Achats de l’organisation
- **Rubriques** : Commandes de l’organisation
- **Boutons** : Réessayer · Parcourir la marketplace · Voir plus · Facture (PDF)

## `lib/figma/live/company_screens.dart`
Écrans : CompanyProfileScreen, CompanyReviewScreen
- **Titres de page** : Organisations à vérifier
- **Rubriques** : Pièces justificatives
- **Boutons** : Ajouter une pièce · Enregistrer la fiche · Refuser · Valider · Annuler · Enregistrer quand même · Voir
- **Champs** : Type d’organisation · Type de pièce
- **Icônes (nom affiché au survol)** : Supprimer

## `lib/figma/live/company_team.dart`
Écrans : CompanyMembersScreen, MyCompaniesScreen, CompanySpaceScreen
- **Titres de page** : Espace organisation · Équipe de l’organisation · Mes organisations
- **Rubriques** : Inviter un collègue
- **Boutons** : Mes organisations · Retour à l’accueil · Voir les forfaits d’organisation · Voir les offres premium · Envoyer l’invitation · Pas encore de compte ? Envoyer le lien d’inscription · Décliner · Rejoindre · Ouvrir l’espace de l’organisation · Voir le profil · Missions · Vivier · Demandes aux talents
- **Champs** : E-mail du compte · Rôle · collegue@organisation.cm

## `lib/figma/live/compte.dart`
- **Boutons** : Annuler · Supprimer · Utiliser ma position actuelle
- **Champs** : Quartier
- **Icônes (nom affiché au survol)** : Modifier · Supprimer

## `lib/figma/live/concours_screens.dart`
Écrans : ContestAnnouncementsScreen, AnnouncementDetailScreen, MyAnnouncementsScreen, AnnouncementEditScreen
- **Titres de page** : Concours et bourses · Annonce · Publier une annonce
- **Rubriques** : Ils ont gagné · Victoires à valider
- **Boutons** : Annuler · Envoyer · Publier · Postuler sur le site officiel · WhatsApp · Partager · Copier le lien · Payer la récompense (${mFcfa(amount)}) · Attribuer la récompense · Rembourser l’organisateur (aucun gagnant) · Refuser · Vérifiée · Clôturer · Rester · Continuer · Attribuer · Historique · Corriger · Envoyer à l’équipe · Retirer · Renvoyer · Ajouter une image · Ajouter une vidéo · Changer l’image · Changer la vidéo
- **Champs** : E-mail du gagnant · Titre · Description · Date limite · Lien officiel · Type · Domaine · Coût · Lieu · Type d’organisateur · Pays ou zone · Devise · Filières concernées · Pays éligibles · Bourse, hackathon, appel à projets… · Pays (Cameroun, Canada…) · prenom.nom@…
- **Icônes (nom affiché au survol)** : Mes annonces
- **Interrupteurs et cases** : Réservé aux étudiants de l’IUT · Participation gratuite

## `lib/figma/live/contests.dart`
- **Boutons** : Fermer · Réessayer · Annuler · Je certifie et j’envoie · Publier
- **Champs** : Titre · Présentation, critères, conditions (30 caractères min.) · Thématique (facultatif, 200 caractères) · Règlement que les candidats acceptent (facultatif) · Lieu ou « En ligne » · Frais d’inscription en FCFA (0 = gratuit ; réglés à l’organisateur) · Début du concours (AAAA-MM-JJ, facultatif) · Fin du concours (AAAA-MM-JJ, facultatif) · Clôture des inscriptions (AAAA-MM-JJ) · Clôture des dépôts (AAAA-MM-JJ) · Places (équipes) · Dotation en FCFA (versée par l’organisateur)

## `lib/figma/live/coorganisation.dart`
Écrans : AnnouncementOrganiseScreen, CoorgListScreen
- **Titres de page** : Organisation · Co-organisations
- **Rubriques** : Inscriptions · Inscrits · Organisations partenaires
- **Boutons** : Réessayer · Retirer mon inscription · S’inscrire · Organiser : partenaires et inscrits · Fermer les inscriptions · Inviter une organisation · Voir le profil · Accepter · Ne pas retenir · Voir l’annonce · Gérer les inscrits · Annuler · Inviter
- **Icônes (nom affiché au survol)** : Retirer

## `lib/figma/live/creator_analytics.dart`
Écrans : CreatorAnalyticsScreen
- **Titres de page** : Statistiques de créateur
- **Boutons** : Réessayer

## `lib/figma/live/decisions.dart`
- **Boutons** : J’ai noté mes codes · Garder la protection · Désactiver · Créer le brouillon de besoin · Écrire mon besoin à Kéla · Voir mes briefs · Publier un besoin · Découvrir les talents · Voir la fiche du produit · Parcourir les produits
- **Champs** : Code à 6 chiffres

## `lib/figma/live/decouverte_screens.dart`
Écrans : DiscoPage, ExploreScreen, SearchHomeScreen, SearchResultsScreen, AdvancedSearchScreen, FiltersScreen, CatalogueScreen, TrendsScreen, ForYouScreen, FavoritesScreen
- **Rubriques** : Recherches récentes
- **Boutons** : Se connecter · Recherche avancée · Réinitialiser · Rechercher · Appliquer · Retirer des favoris · Effacer · Voir les innovations
- **Champs** : Type d’offre · Catégorie · Trier par
- **Icônes (nom affiché au survol)** : Effacer la recherche · Trier
- **Interrupteurs et cases** : Disponible uniquement · Vendeurs vérifiés

## `lib/figma/live/dept_space.dart`
Écrans : DepartmentHubScreen, DepartmentIdentityScreen, DepartmentStudentsScreen, DepartmentProjectsScreen, DepartmentSkillsScreen, DepartmentOpportunitiesScreen, DepartmentPartnershipsScreen, DepartmentValidationsScreen, DepartmentReportsScreen, DepartmentCertificatesScreen, DepartmentAttachScreen, DepartmentListingsScreen, DepartmentStatsScreen, DepartmentProductionsScreen, DepartmentMentorsScreen, DeptConsolePage
- **Boutons** : Annuler · Refuser
- **Champs** : Expliquez la raison à l’organisation

## `lib/figma/live/desktop_more.dart`
- **Icônes (nom affiché au survol)** : Retour

## `lib/figma/live/desktop_pages.dart`
Écrans : WidePage
- **Icônes (nom affiché au survol)** : Notifications · Tous les menus · Supprimer l’annonce · Actualiser

## `lib/figma/live/desktop_rest.dart`
- **Boutons** : Voir plus de créations · Modifier le panier · Chaque achat évite des déchets : retrouvez l’impact dans « Mon impact ».
- **Champs** : Rechercher dans le guide

## `lib/figma/live/digital_seller.dart`
Écrans : DigitalResourceScreen
- **Titres de page** : Ressource numérique
- **Boutons** : Réessayer · Enregistrer la licence · Ajouter un fichier · Envoyer en validation · Nouvelle version
- **Icônes (nom affiché au survol)** : Retirer le fichier

## `lib/figma/live/diplomes.dart`
Écrans : DiplomasPage, DiplomaPage
- **Boutons** : Annuler · Déposer

## `lib/figma/live/direction.dart`
Écrans : DirectionPartnershipsScreen, DirectionValidationsScreen
- **Boutons** : Réessayer · Annuler · Fermer · Envoyer
- **Champs** : Type · Objet · Détails · Nom du partenaire · Département concerné · Personne à contacter · E-mail du contact · Téléphone du contact · Objectif du partenariat · Domaines (séparés par des virgules, 8 au plus) · Début (AAAA-MM-JJ) · Fin (AAAA-MM-JJ) · Rechercher un nom ou un département
- **Icônes (nom affiché au survol)** : Retour

## `lib/figma/live/dossier.dart`
- **Boutons** : Réessayer

## `lib/figma/live/downloads.dart`
Écrans : DownloadsScreen
- **Titres de page** : Mes téléchargements
- **Boutons** : Réessayer · Télécharger

## `lib/figma/live/encadrement.dart`
- **Boutons** : Annuler · Ajouter
- **Champs** : Nom · Spécialité

## `lib/figma/live/engage.dart`
- **Boutons** : Garder la demande · Annuler la demande · Annuler · Envoyer la demande

## `lib/figma/live/ent_f3b.dart`
- **Boutons** : Effacer · Réessayer · Annuler
- **Champs** : Motif (facultatif, transmis au talent)

## `lib/figma/live/entreprise.dart`
- **Boutons** : Réessayer

## `lib/figma/live/espace.dart`
Écrans : EspaceScreen
- **Champs** : Rechercher une rubrique ou un écran

## `lib/figma/live/etablissements.dart`
Écrans : InstitutionsScreen, InstitutionScreen, SuggestionsScreen, ActorRecordScreen
- **Titres de page** : Établissements · Établissement · Suggestions pour moi · Passeport
- **Rubriques** : Départements · Filières · ${s[
- **Boutons** : Réessayer · Site officiel · Modifier la page · Mes centres d’intérêt · Annuler · Enregistrer
- **Champs** : Nom ou ville (puis Entrée) · Présentation · Site officiel (https://…)

## `lib/figma/live/evaluations.dart`
Écrans : AssessmentsScreen, AssessmentProvidersAdminScreen
- **Titres de page** : Évaluations · Fournisseurs d’évaluation
- **Rubriques** : Invitations des organisations · Mes demandes et résultats · Familles de métiers
- **Boutons** : Réessayer · Annuler · Demander · Commencer l’évaluation · Retirer le partage · Voir le résultat · Contester ce résultat · Passer l’évaluation · Partager une évaluation récente · Partager celle-ci · Fermer · Enregistrer un fournisseur · Journal d’envoi · Validation humaine et contestations · Enregistrer un test d’intégration · Activer · Suspendre · Envoyer · Retour · J’accepte · Confirmer
- **Champs** : Votre explication (10 caractères au minimum)

## `lib/figma/live/evaluations_etat.dart`
- **Boutons** : Fermer · Annuler · Enregistrer
- **Champs** : Code (a-z, 0-9, _) · Nom du fournisseur · Note (réponse du fournisseur, environnement)

## `lib/figma/live/evaluations_org.dart`
Écrans : AssessmentCampaignsOrgScreen
- **Titres de page** : Campagnes d’évaluation
- **Rubriques** : Mes campagnes
- **Boutons** : Créer une campagne · Résultats partagés · Inviter depuis mon vivier · Inviter un candidat · Clôturer la campagne · Annuler · Créer · Fermer · Inviter · Retour · Clôturer
- **Champs** : E-mail du candidat (étudiant ou client) · Titre de la campagne

## `lib/figma/live/evaluations_validateur.dart`
Écrans : AssessmentReviewScreen
- **Titres de page** : Validation des évaluations
- **Rubriques** : Résultats à valider · Contestations à traiter
- **Boutons** : Valider · Non vérifiable à distance · Prendre en examen · Clore avec une résolution motivée · Annuler · Confirmer

## `lib/figma/live/evenements.dart`
- **Boutons** : Fermer

## `lib/figma/live/evenements_gestion.dart`
Écrans : MyEventsScreen, EventsManageScreen
- **Titres de page** : Mes événements
- **Boutons** : Annuler mon inscription · Nouvel événement · Inscrits · Pointage · Modifier · Annuler · Remboursé · Retour · Annuler l’événement

## `lib/figma/live/feedback.dart`
- **Boutons** : Annuler
- **Champs** : Votre commentaire (facultatif)

## `lib/figma/live/finance.dart`
- **Boutons** : Fermer · Annuler · Enregistrer
- **Champs** : Référence du prestataire ou de l’opérateur · Source de la preuve · Note (facultatif)

## `lib/figma/live/form_options.dart`
- **Boutons** : Valider

## `lib/figma/live/guide_pages.dart`
Écrans : GuideTopicPage
- **Boutons** : Fermer

## `lib/figma/live/impact.dart`
- **Boutons** : Voir plus de créations

## `lib/figma/live/innovations_screens.dart`
Écrans : InnovationsScreen, PointsScreen, SosScreen, ChallengesScreen, SkillsScreen, VictoriesScreen
- **Titres de page** : Innovations · Points et badges · SOS Cours · Défis hebdomadaires · Marché des compétences · Mur des victoires
- **Rubriques** : Mes derniers points · Les plus aidants · Mes SOS · SOS de ma filière · Réussites masquées (modération)
- **Boutons** : Annuler · Lancer un SOS · Je peux aider · Pointer ma présence · Lancer un défi · Publier · Publier une annonce · Voir les réponses (${mInt(s[ · Clôturer mon annonce · Partager · Partager une réussite
- **Champs** : Type · Type d’annonce

## `lib/figma/live/integrations_momo.dart`
Écrans : MomoHubScreen, MomoSendScreen, MomoConfirmScreen, MomoHistoryScreen, MomoDetailScreen
- **Boutons** : Voir tout l’historique · Annuler · Ajouter · Enregistrer · Supprimer

## `lib/figma/live/integrations_ui.dart`
Écrans : IntegrationsHubScreen, ProviderSheet, ConnectedContentScreen, PublishScreen
- **Boutons** : Annuler · Déconnecter · Déconnecter et supprimer les contenus · Ouvrir · Publier · Voir
- **Icônes (nom affiché au survol)** : Changer la visibilité

## `lib/figma/live/interests.dart`
Écrans : InterestsScreen
- **Boutons** : Réessayer · Enregistrer · Plus tard · Annuler · Valider
- **Icônes (nom affiché au survol)** : Ajouter

## `lib/figma/live/investors.dart`
Écrans : InvestorSpaceScreen, InvestorProjectsScreen, DealsScreen, DealScreen, InvestorReviewScreen, ConfidentialDocsScreen
- **Titres de page** : Espace investisseur · Suivis de projets · Suivi du projet · Profils investisseurs · Documents confidentiels
- **Rubriques** : Types de soutien proposés · Formes de financement (facultatif) · Aussi investisseur · Types de soutien · Secteurs recherchés · Domaines d’intervention · Zones géographiques · Financement déclaré · Critères de sélection · Contact · Vue d’ensemble · Rendez-vous à venir · Engagements
- **Boutons** : Réessayer · Découvrir les projets · Mes favoris · Mes suivis et soutiens · Voir ma page publique · Messages · Notifications · Modifier mon profil · Documents confidentiels · Envoyer · Proposer un rendez-vous · Proposer un soutien · Proposer mon projet · Ajouter un document · Voir le dossier · Demander des informations · Voir le suivi · Annuler · Accepter, en privé · Accepter et afficher · Voir le profil · Gérer mes documents · Clore ce suivi · Accepter · Refuser · Valider · Suspendre
- **Icônes (nom affiché au survol)** : Ouvrir · Retirer

## `lib/figma/live/l06.dart`
- **Icônes (nom affiché au survol)** : Diminuer la quantité · Augmenter la quantité · Retirer du panier

## `lib/figma/live/l10_cv.dart`
Écrans : CvTalentScreen
- **Boutons** : Annuler

## `lib/figma/live/l10_hackathons.dart`
Écrans : ContestsListScreen, ContestRegisterScreen, TeamSpaceScreen, ContestResultsScreen
- **Boutons** : Fermer · Rester · Quitter
- **Icônes (nom affiché au survol)** : Supprimer la tâche

## `lib/figma/live/l9_campagnes.dart`
Écrans : CampaignsPage, CampaignDetailPage, CampaignFormPage, CampaignOwnerPage
- **Boutons** : Annuler · Envoyer au département
- **Icônes (nom affiché au survol)** : Supprimer

## `lib/figma/live/l9_projets.dart`
Écrans : ProjectTeamPage, ProjectJournalPage, ProjectFilesPage, ProjectLinksPage
- **Boutons** : Annuler
- **Icônes (nom affiché au survol)** : Retirer · Modifier · Supprimer

## `lib/figma/live/litiges_screens.dart`
Écrans : DisputesScreen
- **Titres de page** : Mes litiges
- **Boutons** : Annuler · Ouvrir le litige · Clore · Annuler la commande · Envoyer · Retour · Confirmer
- **Champs** : Ce qui s’est passé · Note (facultative) · Le client a refusé de payer à la remise parce que…

## `lib/figma/live/lives.dart`
- **Boutons** : Réessayer · Continuer · Terminer · Voir mon espace créateur · Retour · Reprendre la diffusion · Reprendre · Fermer · Annuler · Signaler · Envoyer · Aller en direct
- **Champs** : Titre du live · Description (facultatif) · Écrire un message… · Pourquoi ? (3 caractères au moins)

## `lib/figma/live/lots.dart`
- **Boutons** : Annuler · Fermer · J’ai ajouté le compte

## `lib/figma/live/mentors_screens.dart`
Écrans : MentorsScreen, MentorDetailScreen, MentorRequestsScreen, MentorProfileScreen
- **Titres de page** : Mentors · Mentor · Mes demandes · Devenir mentor
- **Rubriques** : Tous les mentors · Histoires de réussite · Avis · Mes demandes de mentor · Demandes reçues · Raconter mon parcours
- **Boutons** : Déposer mon diplôme · Mes demandes · Proposer 3 mentors · Annuler · Envoyer la demande · Annuler ma demande · Écrire à ${m[ · Publier mon avis · Décliner · Accepter · Écrire à ${q[ · Noter ce mentor · Déposer une pièce dans mon dossier · Publier mon histoire
- **Champs** : Ce que je veux apprendre · Message (facultatif) · Votre avis (facultatif) · Disponibilité · Je veux apprendre… (ex. Flutter) · Chercher par sujet : Flutter, design, entretien… · Ex. Flutter, entretien d’embauche · Il m’a beaucoup aidé…
- **Icônes (nom affiché au survol)** : $i étoile${i > 1 ? 
- **Interrupteurs et cases** : Disponible le soir · Visible dans l’annuaire

## `lib/figma/live/mission_proposal_sheet.dart`
Écrans : MissionProposalSheet
- **Boutons** : Réessayer
- **Icônes (nom affiché au survol)** : Fermer

## `lib/figma/live/missions.dart`
- **Boutons** : Annuler · Valider la livraison

## `lib/figma/live/missions_prestataire.dart`
- **Boutons** : Fermer · Voir les besoins à pourvoir · Retirer ma proposition · Relevé de ventes et de missions (PDF) · Besoins à pourvoir · Facture (PDF) · Mes missions · Ajouter une photo ou un fichier · Retirer les pièces
- **Champs** : Décrivez le travail livré (10 caractères minimum)

## `lib/figma/live/moderation_reseau.dart`
Écrans : SocialModerationScreen
- **Boutons** : Réessayer · Approuver · Refuser · Masquer · Garder en ligne · Rétablir · Retirer · Garder
- **Icônes (nom affiché au survol)** : Fermer

## `lib/figma/live/modules.dart`
- **Boutons** : Annuler · Enregistrer · Envoyer · Ajouter · Voter · Voir le dossier du gagnant · Participer · Retirer ma proposition · Lancer le duel · Remettre
- **Champs** : Titre · Texte · Titre de ma proposition · Lien vers mon visuel ou mon dossier (facultatif) · Besoin (ex. logo pour ma marque) · Prix (facultatif) · Durée en heures (1 à 336) · https://…
- **Interrupteurs et cases** : Actif

## `lib/figma/live/money_admin.dart`
Écrans : MoneyAdminScreen
- **Titres de page** : Montants en attente
- **Rubriques** : Lignes
- **Boutons** : Bloquer · Débloquer le blocage · Débloquer · Annuler · Enregistrer · Modifier
- **Champs** : Motif du blocage · Prestataire (étudiant) % · Fonds de l’institution % · Plateforme % · Motif (facultatif)

## `lib/figma/live/money_lot.dart`
- **Boutons** : Annuler · Fermer · Traiter les retraits${n > 0 ?  · Remboursements${m > 0 ? 
- **Champs** : Votre message (5 caractères minimum)

## `lib/figma/live/need_media.dart`
- **Icônes (nom affiché au survol)** : Retirer ce média

## `lib/figma/live/need_pages.dart`
Écrans : NeedFormPage, MyNeedsPage
- **Boutons** : Annuler · Garder

## `lib/figma/live/opportunites_screens.dart`
Écrans : OpportunitiesScreen, OpportunityDetailScreen, MyOpportunitiesScreen, OpportunityApplicationsScreen, OpportunityEditScreen
- **Titres de page** : Opportunités · Offre · Nos offres · Mes opportunités · Candidatures · Publier une offre
- **Rubriques** : Toutes les opportunités · Ils ont été recrutés · Mes candidatures · Mes favoris · Étudiants qui correspondent
- **Boutons** : Publier une offre · Tout afficher · Annuler · Envoyer · Retirer ma candidature · Postuler dans l’application · Postuler sur WhatsApp · Partager (WhatsApp, statut, lien) · Talents enregistrés · Partager mon recrutement · Retirer le partage de mon recrutement · Voir · Refuser · Publier · Vérifiée · Candidatures · Clôturer · Marquer comme consultée · Retenir · Recruter · Inviter à postuler · Inviter
- **Champs** : Lettre de motivation · Lien vers votre CV (facultatif) · Un mot pour l’étudiant (facultatif) · Type · Mode · Rémunération · Filières visées · Stage Flutter, assistant communication, Excel… · Présentez-vous et expliquez pourquoi cette offre vous intéresse · https://… · Votre profil nous intéresse, venez postuler.
- **Icônes (nom affiché au survol)** : Retirer
- **Interrupteurs et cases** : Postuler dans l’application · Réservé aux étudiants de l’IUT de Douala

## `lib/figma/live/ops.dart`
- **Boutons** : Annuler
- **Champs** : Motif (obligatoire pour « À corriger »)

## `lib/figma/live/order_tracking.dart`
Écrans : OrderTrackingListScreen, OrderTrackingScreen
- **Titres de page** : Suivi de mes commandes · Suivi de la commande
- **Rubriques** : Historique · Remboursements
- **Boutons** : Réessayer

## `lib/figma/live/org_contacts.dart`
Écrans : OrgContactRequestsScreen
- **Titres de page** : Demandes aux talents
- **Boutons** : Réessayer · Décliner · Accepter · Marquer comme vue
- **Champs** : Statut

## `lib/figma/live/org_contests.dart`
Écrans : OrgContestsScreen, ContestReviewScreen
- **Titres de page** : Mes concours notés · Concours d’entreprise à valider
- **Rubriques** : Équipes (${teams.length})
- **Boutons** : Réessayer · Créer un concours noté · Écarter · Envoyer à validation · Désigner un juré · Ouvrir le jury · Publier les résultats · Annuler le concours · Fermer · Garder en brouillon · Valider et publier · Renvoyer à corriger

## `lib/figma/live/org_partnerships.dart`
Écrans : OrgPartnershipsScreen
- **Titres de page** : Partenariats
- **Boutons** : Contester · Réessayer · Annuler
- **Champs** : Motif (5 caractères au moins)

## `lib/figma/live/org_shell.dart`
Écrans : OrgPage
- **Champs** : Rechercher données, rapports, produits…

## `lib/figma/live/org_suivi.dart`
Écrans : OrgMissionsTrackingScreen
- **Titres de page** : Suivi des missions
- **Boutons** : Réessayer · Correction · Valider · Déclarer le paiement · Clôturer la mission · Publier mon avis · Annuler · Clôturer
- **Champs** : Commentaire (facultatif)
- **Icônes (nom affiché au survol)** : $i sur 5

## `lib/figma/live/org_vivier_tools.dart`
- **Rubriques** : Listes
- **Boutons** : Exporter tout le vivier (CSV)
- **Icônes (nom affiché au survol)** : Renommer la liste · Exporter cette liste (CSV)

## `lib/figma/live/paiement_messagerie.dart`
Écrans : PaymentChatScreen, MyPaymentsScreen
- **Boutons** : Fermer · Assistance
- **Champs** : Référence de la transaction (SMS)
- **Icônes (nom affiché au survol)** : Récapitulatif

## `lib/figma/live/partnership_org_picker.dart`
- **Boutons** : Réessayer
- **Champs** : Rechercher une organisation approuvée

## `lib/figma/live/passport_360.dart`
Écrans : Passport360Screen
- **Titres de page** : Passeport Talent 360°
- **Boutons** : Réessayer · Vérifier ce diplôme · Gérer mes diplômes · Enregistrer
- **Champs** : Titre professionnel · Résumé professionnel · Qui voit : $title

## `lib/figma/live/pay.dart`
- **Boutons** : Fermer · Demander l’annulation

## `lib/figma/live/payment_methods_page.dart`
Écrans : PaymentMethodsPage
- **Champs** : 6XX XX XX XX
- **Icônes (nom affiché au survol)** : Supprimer

## `lib/figma/live/premium_pub.dart`
Écrans : PlansScreen, AdsScreen, AdReviewScreen
- **Boutons** : Annuler · Enregistrer · Garder · Annuler la campagne · Fermer · Voir les offres · Créer · Refuser · Fixer le prix · Annuler « ${s[ · Déjà souscrit · Reprendre le paiement · Nouvelle · Ouvrir le paiement · ${r[ · Campagnes à valider · Valider · Mes paiements · Offres premium · Mes campagnes sponsorisées
- **Champs** : Prix en FCFA (vide = à définir) · Titre · Texte (facultatif) · Budget en FCFA (1 000 minimum)

## `lib/figma/live/produit_fiche.dart`
- **Titres de page** : Produit
- **Boutons** : Voir le catalogue · Voir le certificat

## `lib/figma/live/profile_dossier.dart`
- **Boutons** : Annuler · Envoyer
- **Champs** : Message (facultatif) · Pour quel hackathon ou projet ?

## `lib/figma/live/profile_extras.dart`
- **Boutons** : Effacer · Ajouter
- **Champs** : Précisions (facultatif)
- **Icônes (nom affiché au survol)** : Enregistrer

## `lib/figma/live/profile_links.dart`
- **Boutons** : Annuler · Supprimer · Réessayer
- **Icônes (nom affiché au survol)** : Modifier ce lien · Supprimer ce lien

## `lib/figma/live/profile_networks.dart`
- **Boutons** : Annuler · Voir mon portfolio · Retirer · Ouvrir · Enregistrer
- **Champs** : Collez le lien (https://…) · Lien du site (https://…) · https://mon-portfolio.com

## `lib/figma/live/profile_public.dart`
- **Rubriques** : Compétences
- **Boutons** : Créer une publication · Écrire · Partager · Site web · Talent Passport · Passeport · Fermer

## `lib/figma/live/project_cards.dart`
Écrans : ProjectDetailPage
- **Champs** : Rechercher un projet

## `lib/figma/live/project_pages.dart`
Écrans : ProjectFormPage, MyProjectsPage
- **Boutons** : Compris
- **Icônes (nom affiché au survol)** : Retirer ce membre

## `lib/figma/live/qr.dart`
- **Boutons** : Fermer
- **Icônes (nom affiché au survol)** : Fermer

## `lib/figma/live/quote_negotiation.dart`
Écrans : QuoteNegotiationScreen
- **Boutons** : Réessayer · Accepter ce devis · Refuser · Décliner la demande · Annuler la demande · Commander au prix du devis · Voir mes commandes · Retour · Décliner · Annuler
- **Champs** : Motif (facultatif) · Montant (FCFA) · Délai (jours) · Message (facultatif) · Votre message
- **Icônes (nom affiché au survol)** : Envoyer

## `lib/figma/live/ranking_h13.dart`
Écrans : RankingExplainScreen, MyTalentConsistencyScreen, EventAttendanceSheet
- **Titres de page** : Comment est calculé le classement · Cohérence de mon score
- **Rubriques** : Règles du score · Seuils et réglages · Formule de calcul · Qui peut être classé · Pourquoi un étudiant n’apparaît pas
- **Boutons** : Pointer ma présence · Renouveler le code · Voir toutes les règles du score · Contester une activité · Fermer · Retour · Renouveler
- **Champs** : Code de pointage

## `lib/figma/live/referral.dart`
- **Boutons** : Partager

## `lib/figma/live/replay_quiz_editor.dart`
Écrans : ReplayQuizEditorScreen
- **Titres de page** : Quiz du replay
- **Boutons** : Réessayer · Ajouter une question · Enregistrer le quiz · Supprimer le quiz · Annuler · Supprimer · Ajouter une option
- **Champs** : Titre du quiz · Énoncé · Option ${o + 1}
- **Icônes (nom affiché au survol)** : Supprimer la question ${i + 1} · Supprimer l’option ${o + 1}

## `lib/figma/live/replays.dart`
Écrans : ReplaysScreen, ReplayPlayerScreen, MyReplaysScreen
- **Titres de page** : Replays · Replay · Mes replays
- **Boutons** : Réessayer · Partager le replay · Se connecter · Reprendre à ${replayClock(at)} · Recommencer · Ajouter un chapitre à cet instant · Se connecter pour commenter · Publier · Gérer le quiz · Ouvrir le replay · Quiz du replay · Demander l’enregistrement · Démarrer l’enregistrement · Arrêter l’enregistrement · Annuler · Ajouter · Répondre · Fermer
- **Champs** : Titre, animateur, chapitre ou contenu · Titre du chapitre · Votre commentaire
- **Icônes (nom affiché au survol)** : Effacer la recherche · Reculer de 10 secondes · Avancer de 10 secondes · Supprimer le chapitre · Noter $i sur 5
- **Interrupteurs et cases** : Replay publié · Certificat de suivi · Partage externe · Commentaires · Clips autorisés

## `lib/figma/live/reseau.dart`
- **Boutons** : Annuler · Rembourser
- **Champs** : Motif (obligatoire)

## `lib/figma/live/review.dart`
- **Champs** : Motif (obligatoire en cas de refus)

## `lib/figma/live/seller_capability.dart`
Écrans : SellerConditionsScreen
- **Titres de page** : Espace vendeur · Devenir vendeur
- **Boutons** : Réessayer · Ouvrir mon espace vendeur · Actualiser · Annuler · Mettre en pause

## `lib/figma/live/seller_edit.dart`
- **Boutons** : Annuler · Supprimer · Fermer

## `lib/figma/live/seller_live.dart`
- **Boutons** : Annuler · Modifier cette annonce · Gérer le stock
- **Champs** : Stock total · Seuil de stock bas (unités)

## `lib/figma/live/seller_new_product.dart`
- **Boutons** : Terminé

## `lib/figma/live/services.dart`
- **Titres de page** : Demande de devis
- **Boutons** : Choisir un service · Fermer · Retour · Décliner · Annuler · Envoyer · Revoir · Accepter ce montant
- **Champs** : Motif (facultatif) · Votre message · Montant (FCFA) · Délai (jours) · Message (facultatif)

## `lib/figma/live/shared_cv.dart`
Écrans : SharedCvScreen
- **Boutons** : Réessayer · Découvrir Boutik-École

## `lib/figma/live/skills_field.dart`
- **Champs** : Tapez une compétence…

## `lib/figma/live/social_h13.dart`
Écrans : CreatorProfileScreen
- **Titres de page** : Profil du créateur
- **Boutons** : Se connecter · Réessayer · Voir plus · Annuler
- **Champs** : Lien (facultatif)

## `lib/figma/live/social_listes.dart`
Écrans : FollowPage, FollowListScreen, SuggestedCreatorsScreen
- **Titres de page** : Créateurs à suivre
- **Boutons** : Se connecter · Réessayer · Voir plus · Découvrir des créateurs à suivre

## `lib/figma/live/social_posts.dart`
- **Boutons** : Réessayer · Fermer · Programmées
- **Champs** : Quoi de neuf ? Ajoutez des mots-clés avec # · Lien (facultatif)
- **Icônes (nom affiché au survol)** : Fermer · Joindre une image · Envoyer · Plus d’options · Annuler

## `lib/figma/live/social_profile.dart`
- **Boutons** : Réessayer · Se connecter

## `lib/figma/live/staff_portal.dart`
Écrans : StaffPortalScreen
- **Boutons** : Ouvrir mon tableau de bord · Se connecter
- **Champs** : Adresse e-mail · Mot de passe

## `lib/figma/live/start_gate.dart`
- **Champs** : ••••••

## `lib/figma/live/stories.dart`
- **Boutons** : Fermer
- **Champs** : Votre réponse
- **Icônes (nom affiché au survol)** : Supprimer cette histoire · Signaler cette histoire · Retirer cette histoire (modération) · Fermer

## `lib/figma/live/study_rooms.dart`
Écrans : StudyRoomScreen
- **Boutons** : Annuler · Ouvrir · Ouvrir un salon vocal · Rejoindre · Fermer · Retour · Quitter le salon · Fermer le salon · Tout effacer
- **Champs** : Titre · Sujet (facultatif) · Révision réseaux

## `lib/figma/live/support_staff.dart`
Écrans : SupportInboxScreen
- **Boutons** : Annuler · Envoyer
- **Champs** : Votre réponse

## `lib/figma/live/talent_pages.dart`
Écrans : SkillsPage, SkillFormPage, DocumentsPage, AddToProfilePage, PortfolioPage, PortfolioFormPage
- **Boutons** : Modifier · Supprimer · Voir · Remplacer

## `lib/figma/live/talent_passport.dart`
Écrans : TalentPassportPage
- **Boutons** : Réessayer

## `lib/figma/live/talent_pool.dart`
- **Boutons** : Réessayer
- **Champs** : Note interne (facultative) · Nouvelle liste · Pourquoi ce talent ? · Développeurs, Stage été…
- **Icônes (nom affiché au survol)** : Créer la liste

## `lib/figma/live/talent_pool_org.dart`
Écrans : TalentPoolOrgScreen, PoolTalentSheet
- **Titres de page** : Vivier de talents
- **Rubriques** : Rappels · Notes internes · Historique de contact · Rappel
- **Boutons** : Réessayer · Demandes de contact et réponses · Enregistrer l’étape et les étiquettes · Ajouter la note · Enregistrer le contact · Programmer un rappel… · Comparer (${_picked.length}) · Passeport Talent 360° · Profil
- **Champs** : Étiquettes (séparées par des virgules, 8 au plus) · Nouvelle note interne · Résumé du contact · Motif du rappel (facultatif) · Étape · Canal · Filtrer par étiquette
- **Icônes (nom affiché au survol)** : Supprimer le rappel · Ouvrir la fiche · Supprimer la note

## `lib/figma/live/talent_search_panel.dart`
Écrans : TalentSearchScreen
- **Boutons** : Réessayer · Compléter la fiche d’organisation · Effacer la recherche et les filtres · Voir plus (${_total - _items.length} restants) · Voir le profil
- **Champs** : Filière
- **Icônes (nom affiché au survol)** : Effacer la recherche · Filtres : filière et compétences · Ajouter la compétence

## `lib/figma/live/talents.dart`
- **Boutons** : Annuler

## `lib/figma/live/talents_directory.dart`
- **Champs** : Secteur (filière)
- **Icônes (nom affiché au survol)** : Inviter dans mon équipe · Portfolio · CV

## `lib/figma/live/tara_payment.dart`
- **Boutons** : Annuler · Payer
- **Champs** : Numéro Mobile Money · 6XXXXXXXX

## `lib/figma/live/teachers.dart`
Écrans : TeacherSpaceScreen, SupervisionStepsScreen, SupervisionsScreen, TeacherDirectoryScreen, TeacherReviewScreen
- **Titres de page** : Espace enseignant · Suivi de l’encadrement · Mes encadrements · Enseignants · Profils enseignants
- **Rubriques** : Encadrements · Tableau de bord · Publications, travaux et collaborations · Nouvelle étape · Spécialités
- **Boutons** : Réessayer · Modifier mon profil · Voir ma page publique · Mes ateliers et conférences · Ajouter · Ajouter l’étape · Trouver un enseignant · Demander un encadrement · Annuler · Enregistrer · Voir le profil · Suivi · Accepter · Refuser · Retirer ma demande · Déclarer réalisée · Valider · À reprendre · Suspendre · Ouvrir le lien
- **Icônes (nom affiché au survol)** : Modifier · Supprimer

## `lib/figma/live/test_accounts.dart`
Écrans : TestAccountsScreen
- **Titres de page** : Comptes de test
- **Boutons** : Créer les comptes de test manquants · Changer le mot de passe des comptes de test · Ouvrir en tant que ce profil · Annuler · Valider · Ouvrir · Revenir à mon compte
- **Champs** : Mot de passe des comptes de test

## `lib/figma/live/top100_admin_form.dart`
- **Boutons** : Annuler

## `lib/figma/live/top100_admin_institutions.dart`
- **Champs** : Nom ou e-mail

## `lib/figma/live/top100_discovery.dart`
Écrans : TalentDiscoveryScreen, TalentCompareScreen, TalentFavoritesScreen
- **Titres de page** : Découvrir des talents · Comparer des talents · Mes talents favoris
- **Boutons** : Rechercher · Réinitialiser · Réessayer · Comparer (${_picked.length}) · Ouvrir le vivier · Ajouter au vivier · Envoyer · Ouvrir le vivier de talents · Profil · Contacter
- **Champs** : Établissement · Filière · Niveau minimal de la compétence · Portée du classement · Type de disponibilité · Trier par · Liste · Type de demande
- **Icônes (nom affiché au survol)** : Mes favoris · Vivier de talents

## `lib/figma/live/top100_public.dart`
Écrans : Top100HubScreen, Top100ListScreen, Top100InstitutionsScreen, Top100MostViewedScreen, Top100HistoryScreen, Top100RulesScreen, Top100VerifyScreen, TalentPublicProfileScreen
- **Titres de page** : TOP 100 national des talents · Établissements les plus performants · Les plus consultés par les entreprises · Historique des classements · Règles du score · Vérifier une publication · Talent
- **Boutons** : Vérifier · Se connecter pour contacter · Contacter · Voir le classement · Vérifier l’empreinte
- **Champs** : Mois (AAAA-MM) · Mois et année

## `lib/figma/live/top100_student.dart`
Écrans : MyTalentScreen, MyTalentExplainScreen, MyRankingPositionsScreen, MyTop100VisibilityScreen, MyAffiliationScreen, MyTalentEventsScreen, MyTalentContactsScreen
- **Titres de page** : Mon score de talent · Comment mon score est calculé · Mes positions · Ma visibilité · Mon rattachement · Mes activités · Demandes de contact
- **Rubriques** : Points par règle · Historique des points · Activités sans point · Activités non comptées · Historique · Mes contestations
- **Boutons** : Enregistrer · Envoyer la demande · Contester
- **Champs** : Promotion (ex. 2026) · Établissement · Filière

## `lib/figma/live/top100_widgets.dart`
- **Boutons** : Réessayer
- **Champs** : Mois et année · Établissement · Filière · Département
- **Icônes (nom affiché au survol)** : Appliquer

## `lib/figma/live/tour.dart`
- **Boutons** : Quitter · Précédent · Fermer

## `lib/figma/live/tp_ui.dart`
Écrans : TpPage
- **Boutons** : Annuler
- **Icônes (nom affiché au survol)** : Ouvrir le calendrier

## `lib/figma/live/vendeur.dart`
- **Boutons** : Réessayer

## `lib/figma/live/vendeur_public.dart`
- **Boutons** : Voir son profil et le contacter · Voir ce qui établit sa confiance · Voir son profil public · Voir sa réputation et ses avis · Scanner un QR avec la caméra
- **Champs** : Code du certificat · Ex. BE-CERT-1A2B3C4D5E6F7A8B

## `lib/figma/live/verification.dart`
- **Icônes (nom affiché au survol)** : Supprimer

## `lib/figma/live/verification_equipe.dart`
- **Boutons** : Fermer

## `lib/figma/live/verify_public.dart`
Écrans : VerifyPublicScreen
- **Champs** : Nom complet attendu

## `lib/figma/live/marche/marche_appels.dart`
Écrans : AppelsScreen, ProjetsIutScreen
- **Titres de page** : Projets de l’IUT
- **Boutons** : Se connecter · Annuler · Envoyer · Publier mon besoin · Proposer une solution · Profil du porteur
- **Champs** : Trier par · Filière · Classer · Rechercher un besoin…

## `lib/figma/live/marche/marche_boutiques.dart`
Écrans : MyShopsScreen, ShopMembersScreen, ShopMemberSpaceScreen
- **Titres de page** : Mes boutiques · Équipe de la boutique · Boutique · ${shopRoleLabels[role] ?? 
- **Rubriques** : Mes boutiques · Boutiques où je fais partie de l’équipe · Ajouter un membre · Membres
- **Boutons** : Créer une nouvelle boutique · Utiliser cette boutique · Espace vendeur · Commandes, stock et statistiques · Identité et réglages · Équipe · Désactiver · Réactiver · Quitter l’équipe · Ajouter à l’équipe · Marquer : ${_labels[mInt(o[ · Annuler · Mes boutiques
- **Champs** : Adresse e-mail du compte · Boutique affichée · Rôle · Rôle de ${m[
- **Icônes (nom affiché au survol)** : Retirer

## `lib/figma/live/marche/marche_catalogue.dart`
- **Boutons** : Réessayer · Réessayer de charger la suite · Charger plus

## `lib/figma/live/marche/marche_compare.dart`
Écrans : CompareScreen
- **Titres de page** : Comparer
- **Boutons** : Parcourir la marketplace · Choisir celle-ci · Vider

## `lib/figma/live/marche/marche_livraison.dart`
Écrans : LivraisonTarifsScreen
- **Boutons** : Annuler · Enregistrer · Ajouter une ville
- **Icônes (nom affiché au survol)** : Supprimer ce tarif

## `lib/figma/live/marche/marche_promotions.dart`
Écrans : PromotionsAdminScreen
- **Titres de page** : Promotions
- **Boutons** : Début : ${_date(from.toIso8601String())} · Fin : ${_date(to.toIso8601String())} · Annuler · Créer · Nouvelle promotion
- **Champs** : Type
- **Interrupteurs et cases** : Appliquer automatiquement

## `lib/figma/live/marche/marche_screens.dart`
Écrans : MarketplaceScreen, ShopPageScreen, FlashSalesScreen, ProductPageScreen, FollowedShopsScreen, CartByShopScreen, ServicesScreen
- **Titres de page** : Ventes flash · Produit · Boutiques suivies · Panier par boutique · Services des étudiants
- **Rubriques** : Produits tendance · Nouveautés · Recommandés pour toi · Ventes flash · ${c[ · Packs · Tous les produits (${products.length}) · Livraison et conditions · Réseaux · Avis sur la boutique · Description · Caractéristiques · Origine et passeport · Questions et réponses (${qs.length}) · Avis (${mInt(card[
- **Boutons** : Effacer · Appliquer · Publier un besoin · Mes besoins · Trouver un talent · Projets de l’IUT · Comparer ${ref.watch(marcheCompareProvider).length} produits · Effacer la recherche et les filtres · Gérer ma boutique · Écrire · Ajouter le pack au panier · Réputation · Confiance · Contacter · Demander un devis · Passeport du produit · ${cert[ · Envoyer · Annuler · Passer la commande · Proposer mon service · Donner mon avis · Signaler cette boutique · Signaler · Répondre · Tous les avis · Publier
- **Champs** : Ville ou lieu · Prix min (FCFA) · Prix max (FCFA) · Code promo · Type d’offre · Afficher · Trier par · Commentaire (facultatif) · Détails (facultatif) · Poser une question au vendeur
- **Icônes (nom affiché au survol)** : $i étoile${i > 1 ?  · Partager ce produit · Signaler cette annonce · Moins · Plus · Retirer

## `lib/figma/live/marche/marche_vendeur.dart`
Écrans : ShopEditorScreen, SellerHubScreen, ModerationScreen
- **Titres de page** : Espace vendeur · Produit : médias · Modération marketplace
- **Rubriques** : Ventes brutes par jour · Vues par jour · Meilleurs produits · Statistiques avancées par produit · Codes promo · Ventes flash · Campagnes · Packs · Boutiques à valider (${l( · Boutiques actives et suspendues · Signalements de boutiques (${l( · Litiges ouverts (${l( · Catégories
- **Boutons** : Suggérer avec Kéla · Tableau de bord vendeur · Ajouter un réseau social · Soumettre à la validation · Fermer la boutique · Voir les offres · Marquer : ${_OrdersTab._labels[next]} · Éditer · Enregistrer · Valider · Refuser · Ignorer · Utiliser ce texte · Annuler · Copier le lien · Voir ma vitrine · Aperçu de ma vitrine (visible de vous seul) · Le client refuse de payer · Voir ma fiche · Nouveau · Nouvelle · Créer · Lancer · Publier · Voir la vitrine · Rétablir · Clore · Voir le fil · Rejeter · Ajouter · Modifier le nom, l’adresse, la description et la ville
- **Champs** : Motif (obligatoire) · Nom
- **Icônes (nom affiché au survol)** : Modifier · Retirer · Ajouter un réseau
- **Interrupteurs et cases** : Matériaux récupérés · ${p[

## `lib/figma/live/marche/marche_widgets.dart`
Écrans : MarchePage
- **Boutons** : Tout effacer
- **Icônes (nom affiché au survol)** : Fermer

## `lib/figma/live/marche/variant_stock.dart`
- **Boutons** : Réessayer · Ajouter une variante · Modifier · Ajuster le stock · Retirer · Annuler
- **Champs** : Nouveau stock · Motif (obligatoire) · Réassort, casse, inventaire…
