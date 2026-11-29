/// Listes de choix : langues avec leur drapeau, catégories de portfolio par filière.
const languagesWithFlags = <String, String>{
  'Français': '🇫🇷', 'Anglais': '🇬🇧', 'Espagnol': '🇪🇸', 'Allemand': '🇩🇪', 'Italien': '🇮🇹', 'Portugais': '🇵🇹', 'Arabe': '🇸🇦', 'Chinois (mandarin)': '🇨🇳',
  'Japonais': '🇯🇵', 'Coréen': '🇰🇷', 'Russe': '🇷🇺', 'Turc': '🇹🇷', 'Hindi': '🇮🇳', 'Néerlandais': '🇳🇱', 'Polonais': '🇵🇱', 'Swahili': '🇹🇿', 'Haoussa': '🇳🇬',
  'Yoruba': '🇳🇬', 'Igbo': '🇳🇬', 'Peul (fulfulde)': '🇨🇲', 'Ewondo': '🇨🇲', 'Duala': '🇨🇲', 'Bassa': '🇨🇲', 'Ghomala': '🇨🇲', 'Fe’fe’': '🇨🇲', 'Medumba': '🇨🇲',
  'Pidgin camerounais': '🇨🇲', 'Lingala': '🇨🇩', 'Wolof': '🇸🇳', 'Bambara': '🇲🇱', 'Amharique': '🇪🇹', 'Zoulou': '🇿🇦', 'Afrikaans': '🇿🇦', 'Langue des signes': '🤟',
};

const portfolioCategoriesByField = <String, List<String>>{
  'Informatique et numérique': ['Application mobile', 'Site web', 'Logiciel de gestion', 'Intelligence artificielle', 'Cybersécurité', 'Réseaux et systèmes', 'Base de données', 'Jeu vidéo', 'Objets connectés', 'Interface et expérience utilisateur'],
  'Gestion et commerce': ['Plan d’affaires', 'Étude de marché', 'Stratégie de vente', 'Gestion de stock', 'Logistique', 'Relation client', 'Commerce en ligne', 'Gestion d’équipe', 'Création d’entreprise', 'Événementiel'],
  'Comptabilité et finance': ['Tenue des comptes', 'Analyse financière', 'Budget prévisionnel', 'Audit', 'Fiscalité', 'Paie', 'Trésorerie', 'Microfinance', 'Tableau de bord', 'Contrôle de gestion'],
  'Communication et marketing': ['Identité visuelle', 'Campagne publicitaire', 'Réseaux sociaux', 'Rédaction', 'Photographie', 'Vidéo promotionnelle', 'Relations presse', 'Étude d’audience', 'Marketing digital', 'Événement'],
  'Génie civil et BTP': ['Plan architectural', 'Modélisation 3D', 'Topographie', 'Structure en béton', 'Charpente', 'Routes et voirie', 'Hydraulique', 'Devis quantitatif', 'Suivi de chantier', 'Matériaux locaux'],
  'Génie électrique et énergie': ['Installation électrique', 'Énergie solaire', 'Électronique', 'Automatisme', 'Domotique', 'Systèmes embarqués', 'Maintenance électrique', 'Robotique', 'Télécommunications', 'Efficacité énergétique'],
  'Génie mécanique et industriel': ['Conception mécanique', 'Fabrication', 'Soudure et métal', 'Machine agricole', 'Maintenance industrielle', 'Hydraulique et pneumatique', 'Automobile', 'Impression 3D', 'Contrôle qualité', 'Sécurité industrielle'],
  'Agronomie et agroalimentaire': ['Culture', 'Élevage', 'Pisciculture', 'Transformation alimentaire', 'Conservation', 'Emballage', 'Irrigation', 'Engrais et compost', 'Contrôle sanitaire', 'Coopérative agricole'],
  'Santé': ['Prévention', 'Soins infirmiers', 'Nutrition', 'Laboratoire', 'Santé communautaire', 'Matériel médical', 'Hygiène', 'Pharmacie', 'Santé maternelle', 'Premiers secours'],
  'Droit': ['Note juridique', 'Contrat type', 'Plaidoirie', 'Droit des affaires', 'Droit du travail', 'Propriété intellectuelle', 'Droits humains', 'Veille juridique', 'Médiation', 'Recherche'],
  'Lettres et langues': ['Traduction', 'Interprétation', 'Rédaction', 'Correction', 'Poésie et fiction', 'Journalisme', 'Enseignement des langues', 'Transcription', 'Sous-titrage', 'Recherche littéraire'],
  'Arts, design et audiovisuel': ['Design graphique', 'Illustration', 'Mode et textile', 'Design de produit', 'Décoration intérieure', 'Court métrage', 'Animation', 'Musique et son', 'Artisanat d’art', 'Exposition'],
  'Sciences': ['Expérience de laboratoire', 'Analyse de données', 'Mathématiques appliquées', 'Physique', 'Chimie', 'Biologie', 'Environnement', 'Géologie', 'Publication', 'Modélisation'],
};
