/// Listes de choix : langues avec leur drapeau, filières de l’IUT et catégories par filière.
const languagesWithFlags = <String, String>{
  'Français': '🇫🇷', 'Anglais': '🇬🇧', 'Espagnol': '🇪🇸', 'Allemand': '🇩🇪', 'Italien': '🇮🇹', 'Portugais': '🇵🇹', 'Arabe': '🇸🇦', 'Chinois (mandarin)': '🇨🇳',
  'Japonais': '🇯🇵', 'Coréen': '🇰🇷', 'Russe': '🇷🇺', 'Turc': '🇹🇷', 'Hindi': '🇮🇳', 'Néerlandais': '🇳🇱', 'Polonais': '🇵🇱', 'Swahili': '🇹🇿', 'Haoussa': '🇳🇬',
  'Yoruba': '🇳🇬', 'Igbo': '🇳🇬', 'Peul (fulfulde)': '🇨🇲', 'Ewondo': '🇨🇲', 'Duala': '🇨🇲', 'Bassa': '🇨🇲', 'Ghomala': '🇨🇲', 'Fe’fe’': '🇨🇲', 'Medumba': '🇨🇲',
  'Pidgin camerounais': '🇨🇲', 'Lingala': '🇨🇩', 'Wolof': '🇸🇳', 'Bambara': '🇲🇱', 'Amharique': '🇪🇹', 'Zoulou': '🇿🇦', 'Afrikaans': '🇿🇦', 'Langue des signes': '🤟',
};

/// Les 19 filières de l'IUT de Douala (affiche du concours 2026-2027 fournie par le propriétaire), par mention.
const iutFilieres = [
  'Génie Logistique & Transport',
  'Génie des Ressources Humaines',
  'Organisation & Gestion Administrative',
  'Gestion Appliquée aux Petites & Moyennes Organisations',
  'Technique de Commercialisation',
  'Comptabilité & Finance',
  'Génie Industriel & Maintenance',
  'Génie Mécanique & Productique',
  'Génie Thermique & Énergie',
  'Génie Métallurgique',
  'Génie des Mines',
  'Génie Civil',
  'Biotechnologie & Technologie Alimentaire',
  'Météorologie',
  'Énergie Renouvelable',
  'Génie Électrique & Informatique Industrielle',
  'Génie Informatique',
  'Génie Réseaux & Télécoms',
  'Génie Biomédical',
];

/// Les trois mentions de l'affiche (sigle, intitulé) et les filières qu'elles regroupent.
const iutMentions = <(String code, String name, List<String> filieres)>[
  ('MTT', 'Mention des Technologies du Tertiaire', [
    'Génie Logistique & Transport', 'Génie des Ressources Humaines', 'Organisation & Gestion Administrative',
    'Gestion Appliquée aux Petites & Moyennes Organisations', 'Technique de Commercialisation', 'Comptabilité & Finance',
  ]),
  ('MTI', 'Mention des Technologies Industrielles', [
    'Génie Industriel & Maintenance', 'Génie Mécanique & Productique', 'Génie Thermique & Énergie', 'Génie Métallurgique', 'Génie des Mines',
    'Génie Civil', 'Biotechnologie & Technologie Alimentaire', 'Météorologie', 'Énergie Renouvelable',
  ]),
  ('MTIN', 'Mention des Technologies de l’Information et du Numérique', [
    'Génie Électrique & Informatique Industrielle', 'Génie Informatique', 'Génie Réseaux & Télécoms', 'Génie Biomédical',
  ]),
];

/// Sigle de chaque filière (affiche du concours 2026-2027).
const iutFiliereCodes = <String, String>{
  'Génie Logistique & Transport': 'GLT', 'Génie des Ressources Humaines': 'GRH', 'Organisation & Gestion Administrative': 'OGA',
  'Gestion Appliquée aux Petites & Moyennes Organisations': 'GAPMO', 'Technique de Commercialisation': 'TCO', 'Comptabilité & Finance': 'CFI',
  'Génie Industriel & Maintenance': 'GIM', 'Génie Mécanique & Productique': 'GMP', 'Génie Thermique & Énergie': 'GTE', 'Génie Métallurgique': 'GME',
  'Génie des Mines': 'GMI', 'Génie Civil': 'GC', 'Biotechnologie & Technologie Alimentaire': 'BTA', 'Météorologie': 'MET', 'Énergie Renouvelable': 'ENR',
  'Génie Électrique & Informatique Industrielle': 'GEII', 'Génie Informatique': 'GI', 'Génie Réseaux & Télécoms': 'GRT', 'Génie Biomédical': 'GBM',
};

/// Mention (sigle) d'une filière, ou chaîne vide.
String iutMentionOf(String filiere) => iutMentions.where((m) => m.$3.contains(filiere)).map((m) => m.$1).firstOrNull ?? '';

/// Filières présentées par mention (« MTT · Génie Logistique & Transport ») ; [iutFilieres] reste la liste de référence.
List<String> iutFilieresLabelled() => [for (final f in iutFilieres) '${iutMentionOf(f)} · $f'];

/// Nom de la filière d'une valeur choisie dans [iutFilieresLabelled] (ou saisie telle quelle).
String iutFiliereFromLabel(String v) {
  final i = v.indexOf(' · ');
  return i > 0 && iutFilieres.contains(v.substring(i + 3)) ? v.substring(i + 3) : v;
}

/// Mot recherché dans la filière d’une offre → nom de la filière.
const iutFiliereSearch = {
  'logistique': 'Génie Logistique & Transport',
  'ressources humaines': 'Génie des Ressources Humaines',
  'administrative': 'Organisation & Gestion Administrative',
  'petites': 'Gestion Appliquée aux Petites & Moyennes Organisations',
  'commercialisation': 'Technique de Commercialisation',
  'comptabilit': 'Comptabilité & Finance',
  'maintenance': 'Génie Industriel & Maintenance',
  'mécanique': 'Génie Mécanique & Productique',
  'thermique': 'Génie Thermique & Énergie',
  'métallurg': 'Génie Métallurgique',
  'mines': 'Génie des Mines',
  'civil': 'Génie Civil',
  'alimentaire': 'Biotechnologie & Technologie Alimentaire',
  'météo': 'Météorologie',
  'renouvelable': 'Énergie Renouvelable',
  'électrique': 'Génie Électrique & Informatique Industrielle',
  'génie informatique': 'Génie Informatique',
  'télécom': 'Génie Réseaux & Télécoms',
  'biomédical': 'Génie Biomédical',
};

/// Au moins 10 catégories de réalisations par filière.
const portfolioCategoriesByField = <String, List<String>>{
  'Génie Logistique & Transport': ['Plan de transport', 'Gestion d’entrepôt', 'Suivi de stock', 'Chaîne d’approvisionnement', 'Itinéraires de livraison', 'Transit et douane', 'Transport urbain', 'Emballage et manutention', 'Traçabilité', 'Sécurité routière'],
  'Génie des Ressources Humaines': ['Recrutement', 'Formation du personnel', 'Paie', 'Droit du travail', 'Évaluation des performances', 'Climat social', 'Sécurité au travail', 'Fiches de poste', 'Intégration', 'Gestion des carrières'],
  'Organisation & Gestion Administrative': ['Secrétariat', 'Archivage', 'Gestion de courrier', 'Organisation d’événements', 'Rédaction administrative', 'Accueil', 'Planification', 'Outils bureautiques', 'Procédures internes', 'Compte rendu de réunion'],
  'Gestion Appliquée aux Petites & Moyennes Organisations': ['Plan d’affaires', 'Création d’entreprise', 'Gestion de caisse', 'Étude de marché', 'Gestion d’association', 'Microfinance', 'Suivi des ventes', 'Fournisseurs', 'Tableau de bord', 'Fiscalité des petites structures'],
  'Technique de Commercialisation': ['Prospection', 'Négociation', 'Vente en ligne', 'Merchandising', 'Relation client', 'Campagne publicitaire', 'Réseaux sociaux', 'Étude de concurrence', 'Fidélisation', 'Force de vente'],
  'Comptabilité & Finance': ['Tenue des comptes', 'Analyse financière', 'Budget prévisionnel', 'Audit', 'Fiscalité', 'Paie et charges', 'Trésorerie', 'Contrôle de gestion', 'Banque et assurance', 'Logiciel comptable'],
  'Génie Industriel & Maintenance': ['Maintenance préventive', 'Maintenance corrective', 'Diagnostic de pannes', 'Automatisme', 'Hydraulique', 'Pneumatique', 'Sécurité industrielle', 'Gestion de production', 'Contrôle qualité', 'Plan de maintenance'],
  'Génie Mécanique & Productique': ['Conception mécanique', 'Dessin industriel', 'Usinage', 'Impression 3D', 'Soudage', 'Machine agricole', 'Automobile', 'Commande numérique', 'Métrologie', 'Prototype'],
  'Génie Thermique & Énergie': ['Climatisation', 'Réfrigération', 'Chaudières', 'Isolation', 'Audit énergétique', 'Échangeurs de chaleur', 'Séchage solaire', 'Ventilation', 'Biogaz', 'Efficacité énergétique'],
  'Génie Métallurgique': ['Fonderie', 'Traitement thermique', 'Soudure', 'Corrosion', 'Contrôle des matériaux', 'Forge', 'Alliages', 'Recyclage des métaux', 'Chaudronnerie', 'Analyse métallographique'],
  'Génie des Mines': ['Prospection minière', 'Topographie', 'Exploitation de carrière', 'Traitement du minerai', 'Géotechnique', 'Sécurité minière', 'Cartographie géologique', 'Environnement minier', 'Forage', 'Réhabilitation de sites'],
  'Génie Civil': ['Plan architectural', 'Modélisation 3D', 'Topographie', 'Béton armé', 'Charpente', 'Routes et voirie', 'Hydraulique', 'Devis quantitatif', 'Suivi de chantier', 'Matériaux locaux'],
  'Biotechnologie & Technologie Alimentaire': ['Transformation des fruits', 'Conservation', 'Fermentation', 'Contrôle sanitaire', 'Emballage', 'Nutrition', 'Microbiologie', 'Boissons', 'Produits laitiers et céréales', 'Valorisation des déchets'],
  'Météorologie': ['Station météo', 'Prévision du temps', 'Climatologie', 'Pluviométrie', 'Données satellitaires', 'Alerte aux inondations', 'Agrométéorologie', 'Qualité de l’air', 'Instruments de mesure', 'Changement climatique'],
  'Énergie Renouvelable': ['Solaire photovoltaïque', 'Chauffe-eau solaire', 'Éolien', 'Micro-hydraulique', 'Biogaz', 'Biomasse', 'Stockage et batteries', 'Dimensionnement', 'Éclairage autonome', 'Pompage solaire'],
  'Génie Électrique & Informatique Industrielle': ['Électronique', 'Automates programmables', 'Systèmes embarqués', 'Domotique', 'Robotique', 'Installation électrique', 'Capteurs et objets connectés', 'Supervision', 'Électrotechnique', 'Maintenance électrique'],
  'Génie Informatique': ['Application mobile', 'Site web', 'Logiciel de gestion', 'Intelligence artificielle', 'Cybersécurité', 'Base de données', 'Jeu vidéo', 'Interface utilisateur', 'Analyse de données', 'Automatisation'],
  'Génie Réseaux & Télécoms': ['Réseau local', 'Wi-Fi', 'Administration de serveurs', 'Sécurité réseau', 'Fibre optique', 'Téléphonie sur IP', 'Antennes et radio', 'Cloud', 'Supervision réseau', 'Câblage'],
  'Génie Biomédical': ['Matériel médical', 'Maintenance hospitalière', 'Instrumentation', 'Imagerie médicale', 'Capteurs de santé', 'Prothèses et aides', 'Stérilisation', 'Laboratoire', 'Télémédecine', 'Sécurité des dispositifs'],
};
