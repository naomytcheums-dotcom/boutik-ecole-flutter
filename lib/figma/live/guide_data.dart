// Contenu du Guide d'utilisation (écran 179) : pages « comment faire » par service, ressources (liens et vidéos YouTube) et recherche.
// Chaque étape décrit un écran qui existe réellement dans l'application ; aucune vidéo ni adresse n'est écrite ici : les ressources viennent
// uniquement des contenus que l'administration publie (écran 264, type « Page »), voir [parseGuideResources].

/// Étape d'un « comment faire » : [screen] est un écran du manifeste (affiché en aperçu réel), [route] un chemin go_router.
class GuideStep {
  const GuideStep(this.title, this.text, {this.screen, this.route, this.openLabel});
  final String title, text;
  final String? screen, route, openLabel;
}

/// Page d'explication d'un service : ce que l'on peut faire, les étapes, et l'écran qui réalise l'action.
class GuideTopic {
  const GuideTopic({required this.id, required this.category, required this.title, required this.summary, required this.steps, required this.target, this.openLabel = 'Ouvrir l’écran', this.keywords = '', this.faq = '', this.note = ''});
  final String id, category, title, summary, keywords;

  /// Article d'aide rédigé (« faq:… ») ou écran du manifeste que le bouton principal ouvre.
  final String target, openLabel, faq;
  final String note;
  final List<GuideStep> steps;
}

/// Les cinq filtres du guide.
const guideCategoryNames = ['Débuter', 'Acheter', 'Vendre', 'Opportunités', 'Hackathons'];

const guideTopics = <GuideTopic>[
  GuideTopic(
    id: 'dossier',
    category: 'Débuter',
    title: 'Compléter mon dossier',
    summary: 'Un profil complet inspire confiance : informations personnelles, téléphone vérifié, disponibilités et langues.',
    keywords: 'profil dossier certification étudiant informations téléphone',
    target: '10',
    openLabel: 'Ouvrir mon profil',
    steps: [
      GuideStep('Ouvrez votre profil', 'Touchez « Profil » dans le menu du bas : c’est l’onglet de droite.', screen: '10'),
      GuideStep('Renseignez vos informations', 'Dans « Informations personnelles » : nom complet, téléphone, adresse e-mail et date de naissance. Touchez « Enregistrer » : un message confirme l’enregistrement.', route: '/parametres/informations', openLabel: 'Ouvrir « Informations personnelles »'),
      GuideStep('Vérifiez votre téléphone', 'Un téléphone vérifié est exigé pour certaines actions (vendre, par exemple). Suivez la demande de code affichée à côté du numéro.'),
      GuideStep('Ajoutez vos disponibilités et vos langues', 'Depuis votre profil étudiant : « Mes disponibilités » (date de début, précisions) et « Choisir une langue » avec votre niveau.'),
    ],
    note: 'Les rubriques proposées dépendent de votre type de compte : étudiant, client, entreprise ou organisation.',
  ),
  GuideTopic(
    id: 'motdepasse',
    category: 'Débuter',
    title: 'Changer mon mot de passe',
    summary: 'Le mot de passe se change depuis le centre de sécurité de votre compte ; en cas d’oubli, depuis l’écran de connexion.',
    keywords: 'mot de passe sécurité compte connexion',
    target: 'faq:compte',
    openLabel: 'Lire « Compte et sécurité »',
    steps: [
      GuideStep('Ouvrez la sécurité du compte', 'Menu ⋯ puis « Centre de sécurité » : « Changer le mot de passe ».', screen: '148-2'),
      GuideStep('Choisissez un nouveau mot de passe', '8 caractères au moins, avec une majuscule et un chiffre ; un caractère spécial est conseillé. Un autre mot de passe que ceux de vos autres comptes.'),
      GuideStep('Mot de passe oublié ?', 'Sur l’écran de connexion, touchez « Mot de passe oublié » : un lien de réinitialisation vous est envoyé.', screen: '15'),
    ],
  ),
  GuideTopic(
    id: 'parrainage',
    category: 'Débuter',
    title: 'Parrainer un ami',
    summary: 'Invitez un ami avec votre code de parrainage.',
    keywords: 'parrainage filleul gains code inviter',
    target: '240',
    openLabel: 'Ouvrir « Parrainer et gagner »',
    steps: [
      GuideStep('Ouvrez « Parrainer et gagner »', 'Elle est dans le menu ⋯, rubrique « Découvrir et participer ».', screen: '240'),
      GuideStep('Copiez votre invitation', 'Votre code et votre message d’invitation s’y trouvent ; le texte est sélectionnable et copiable.'),
      GuideStep('Partagez-la', 'Envoyez-la à votre ami par la messagerie de votre choix.'),
    ],
    note: 'Les récompenses éventuelles dépendent des règles définies par l’administration de la plateforme.',
  ),
  GuideTopic(
    id: 'support',
    category: 'Débuter',
    title: 'Contacter le support',
    summary: 'Une question, un problème : écrivez à l’équipe. Votre demande est enregistrée et vous voyez la réponse dans « Mes demandes d’aide ».',
    keywords: 'support aide réclamation problème contact',
    target: '/aide/contact',
    openLabel: 'Écrire au support',
    steps: [
      GuideStep('Ouvrez « Aide et support »', 'Menu ⋯ puis « Aide et support ». Cherchez d’abord votre sujet dans la barre de recherche.', screen: '49'),
      GuideStep('Touchez « Contacter le support »', 'Indiquez un sujet (3 caractères au moins) et décrivez votre demande (10 caractères au moins). Vous devez être connecté(e) ; 5 demandes au plus par jour.'),
      GuideStep('Suivez la réponse', '« Mes demandes d’aide » liste vos demandes et la réponse du support.', route: '/aide/demandes', openLabel: 'Mes demandes d’aide'),
    ],
  ),
  GuideTopic(
    id: 'suivre',
    category: 'Acheter',
    title: 'Suivre ma commande',
    summary: 'Chaque commande a une frise d’avancement alimentée par le serveur : aucune étape n’est inventée.',
    keywords: 'commande suivi livraison retrait code',
    target: '28',
    openLabel: 'Ouvrir « Mes commandes »',
    steps: [
      GuideStep('Ouvrez « Mes commandes »', 'Touchez la commande souhaitée dans la liste.', screen: '28'),
      GuideStep('Lisez l’état', 'États possibles : en attente de paiement, confirmée, acceptée par la boutique, en préparation, prête, en livraison, livrée, annulée, remboursée.', screen: '46'),
      GuideStep('Écrivez au vendeur', 'Depuis la commande, « Contacter le vendeur » ouvre une conversation liée à cette commande.'),
    ],
  ),
  GuideTopic(
    id: 'annuler',
    category: 'Acheter',
    title: 'Annuler une commande',
    summary: 'Une commande non encore traitée peut être annulée ; le motif et le remboursement éventuel sont indiqués à l’écran.',
    keywords: 'annuler commande remboursement',
    target: '45',
    openLabel: 'Ouvrir « Mes commandes »',
    steps: [
      GuideStep('Ouvrez la commande', 'Dans « Mes commandes », touchez la commande à annuler.', screen: '45'),
      GuideStep('Touchez « Annuler la commande »', 'Choisissez le motif : l’écran indique si un remboursement s’applique.', screen: '47'),
    ],
    note: 'L’annulation n’est proposée que tant que l’état de la commande le permet.',
  ),
  GuideTopic(
    id: 'retrait',
    category: 'Acheter',
    title: 'Retirer ma commande au kiosque',
    summary: 'Au retrait, vous présentez le code de retrait de la commande.',
    keywords: 'retrait kiosque code borne',
    target: 'faq:retrait',
    openLabel: 'Lire « Délais de retrait »',
    steps: [
      GuideStep('Attendez la notification', 'Vous êtes prévenu(e) quand la commande est prête (« Commande prête au retrait »).'),
      GuideStep('Ouvrez le suivi', 'Dans le suivi de la commande, touchez « Voir le code de retrait ».', screen: '46'),
      GuideStep('Présentez le code', 'Montrez-le au point de retrait indiqué.'),
    ],
  ),
  GuideTopic(
    id: 'paiement',
    category: 'Acheter',
    title: 'Payer par Mobile Money',
    summary: 'Le paiement se fait depuis la commande, avec le moyen proposé par l’annonce ; ne payez jamais en dehors de l’application.',
    keywords: 'paiement orange money mobile money payer',
    target: 'faq:paiements',
    openLabel: 'Lire « Paiements et remboursements »',
    steps: [
      GuideStep('Passez à la caisse', 'Vérifiez le récapitulatif (articles, livraison, total en FCFA) puis touchez « Payer ».', screen: '08'),
      GuideStep('Suivez les instructions', 'L’écran indique comment valider le paiement avec votre opérateur.', screen: '43'),
      GuideStep('Vérifiez l’état', 'Dans « Mes commandes », l’état passe à « Payée » quand le paiement est confirmé.', screen: '28'),
    ],
    note: 'Si le paiement est indisponible, l’écran le dit : aucun paiement n’est simulé.',
  ),
  GuideTopic(
    id: 'annonce',
    category: 'Vendre',
    title: 'Créer et publier une annonce',
    summary: 'La vente est une capacité de votre compte étudiant vérifié : il n’y a pas de second compte à créer.',
    keywords: 'annonce produit vendre publier stock prix photo',
    target: '58',
    openLabel: 'Créer une annonce',
    steps: [
      GuideStep('Vérifiez les conditions', 'Compte étudiant vérifié, téléphone vérifié, compte non suspendu : menu ⋯ puis « Devenir vendeur (conditions) » détaille l’état de chaque condition.', route: '/vendeur/conditions', openLabel: 'Voir les conditions'),
      GuideStep('Ouvrez « Mes annonces »', 'Menu ⋯, rubrique « Espace vendeur » : créez le produit (titre, prix, stock, photos).', screen: '58'),
      GuideStep('Publiez', 'L’annonce apparaît dans le catalogue ; vous suivez vos commandes depuis votre espace vendeur.'),
    ],
  ),
  GuideTopic(
    id: 'reel',
    category: 'Vendre',
    title: 'Publier un reel',
    summary: 'Présentez votre travail en vidéo sur le réseau social.',
    keywords: 'reel vidéo publication',
    target: '250',
    openLabel: 'Nouvelle publication',
    steps: [
      GuideStep('Ouvrez « Nouvelle publication »', 'Menu ⋯ puis « Reels et lives », ou l’onglet « Réseau social » du menu du bas : touchez le bouton de création.', screen: '250'),
      GuideStep('Ajoutez votre vidéo et un texte', 'Choisissez la vidéo, écrivez une légende (les #hashtags sont mis en valeur).'),
      GuideStep('Publiez', 'La publication apparaît dans le fil et sur votre profil.'),
    ],
  ),
  GuideTopic(
    id: 'besoin',
    category: 'Opportunités',
    title: 'Déposer un besoin de mission',
    summary: 'Décrivez ce dont vous avez besoin : des étudiants vous répondent avec une proposition.',
    keywords: 'mission besoin devis prestataire',
    target: '191',
    openLabel: 'Déposer un besoin',
    steps: [
      GuideStep('Ouvrez « Missions sur mesure »', 'Menu ⋯, rubrique « Découvrir et participer » : l’écran « Votre besoin » vous demande un titre et une description. Une organisation utilise « Publier un besoin ».', screen: '191'),
      GuideStep('Publiez', 'Votre besoin est visible des étudiants concernés.'),
      GuideStep('Comparez les propositions', 'Vous recevez des devis ; vous choisissez celui qui vous convient.'),
    ],
  ),
  GuideTopic(
    id: 'hackathon',
    category: 'Hackathons',
    title: 'S’inscrire à un hackathon',
    summary: 'Trouvez un concours, inscrivez votre équipe puis travaillez dans l’espace d’équipe.',
    keywords: 'hackathon concours inscription équipe',
    target: '160',
    openLabel: 'Voir les hackathons',
    steps: [
      GuideStep('Choisissez un hackathon', '« Hackathons et concours » liste les événements ouverts.', screen: '160'),
      GuideStep('Ouvrez sa fiche', 'Date, règles et récompenses y figurent.', screen: '161'),
      GuideStep('Inscrivez votre équipe', 'Touchez « S’inscrire » et renseignez l’équipe.', screen: '162'),
      GuideStep('Travaillez en équipe', 'Une fois inscrit(e), l’« Espace d’équipe » regroupe membres, tâches et dépôt.', screen: '164'),
    ],
  ),
];

GuideTopic? guideTopicById(String id) {
  for (final t in guideTopics) {
    if (t.id == id) return t;
  }
  return null;
}

List<GuideTopic> guideTopicsOf(String category) => [for (final t in guideTopics) if (t.category == category) t];

// ---------------------------------------------------------------------------------------------- ressources (liens, vidéos)

/// Un lien ou une vidéo explicative publiée par l'administration. [youtubeId] est renseigné pour une vidéo YouTube.
class GuideResource {
  const GuideResource({required this.title, required this.url, this.youtubeId});
  final String title, url;
  final String? youtubeId;
  bool get isVideo => youtubeId != null;
}

/// Identifiant d'une vidéo YouTube d'après son adresse (watch, youtu.be, shorts, embed) ; null si ce n'est pas une adresse YouTube valable.
String? youtubeIdOf(String url) {
  final u = Uri.tryParse(url.trim());
  if (u == null || !(u.scheme == 'https' || u.scheme == 'http')) return null;
  final host = u.host.toLowerCase().replaceFirst('www.', '').replaceFirst('m.', '');
  String? id;
  if (host == 'youtu.be') {
    id = u.pathSegments.isEmpty ? null : u.pathSegments.first;
  } else if (host == 'youtube.com' || host == 'youtube-nocookie.com') {
    if (u.path == '/watch') {
      id = u.queryParameters['v'];
    } else if (u.pathSegments.length >= 2 && const {'shorts', 'embed', 'live'}.contains(u.pathSegments.first)) {
      id = u.pathSegments[1];
    }
  }
  return id != null && RegExp(r'^[A-Za-z0-9_-]{11}$').hasMatch(id) ? id : null;
}

/// Préfixes de titre des contenus « Page » qui portent des ressources : « Guide vidéo — `sujet` », « Guide lien — `sujet` ». `sujet` est le titre
/// d'un sujet du guide, ou « Général » pour la page d'accueil du guide. Chaque ligne du texte est une adresse https, ou « Libellé | adresse ».
const guideResourcePrefixes = ['Guide vidéo — ', 'Guide lien — '];

/// Ressources actives d'un sujet (ou « Général »), d'après les contenus « Page » actifs de [cms]. Une ligne qui n'est pas une adresse https valable est ignorée.
List<GuideResource> parseGuideResources(List<Map<String, dynamic>>? cms, String subject) {
  if (cms == null) return const [];
  final out = <GuideResource>[];
  final wanted = subject.trim().toLowerCase();
  for (final r in cms) {
    if ('${r['kind']}' != 'page' || r['active'] != true) continue;
    final title = '${r['title']}'.trim();
    final prefix = guideResourcePrefixes.where((p) => title.toLowerCase().startsWith(p.toLowerCase())).firstOrNull;
    if (prefix == null || title.substring(prefix.length).trim().toLowerCase() != wanted) continue;
    for (final raw in '${r['body']}'.split(RegExp(r'[\r\n]+'))) {
      final line = raw.trim();
      if (line.isEmpty) continue;
      final cut = line.lastIndexOf('|');
      final url = (cut < 0 ? line : line.substring(cut + 1)).trim();
      final label = cut < 0 ? '' : line.substring(0, cut).trim();
      final uri = Uri.tryParse(url);
      if (uri == null || uri.scheme != 'https' || uri.host.isEmpty || !uri.host.contains('.')) continue;
      final yt = youtubeIdOf(url);
      out.add(GuideResource(title: label.isNotEmpty ? label : (yt != null ? 'Vidéo explicative' : uri.host), url: url, youtubeId: yt));
    }
  }
  return out;
}

// ---------------------------------------------------------------------------------------------------------------- recherche

/// Résultat de recherche dans l'aide : [kind] décide de l'ouverture (`topic` : page « comment faire », `article` : article d'aide rédigé,
/// `faq` : question publiée par l'administration, `target` : écran ou route).
class HelpHit {
  const HelpHit({required this.kind, required this.title, required this.snippet, required this.ref, this.score = 0});
  final String kind, title, snippet, ref;
  final int score;
}

String foldText(String s) {
  const from = 'àâäáãåçéèêëíìîïñóòôöõúùûüýÿœæ';
  const to = 'aaaaaaceeeeiiiinooooouuuuyyoa';
  final b = StringBuffer();
  for (final ch in s.toLowerCase().split('')) {
    final i = from.indexOf(ch);
    b.write(i < 0 ? ch : to[i]);
  }
  return b.toString().replaceAll(RegExp(r'[’\x27]'), ' ');
}

const _stop = {'de', 'du', 'des', 'la', 'le', 'les', 'un', 'une', 'et', 'ou', 'a', 'au', 'aux', 'mon', 'ma', 'mes', 'ton', 'ta', 'tes', 'en', 'pour', 'sur', 'dans', 'comment', 'que', 'qui', 'est', 'je', 'j', 'l', 'd', 'ce', 'ca', 'se', 'sa', 'son', 'ses'};

List<String> searchWords(String q) => [for (final w in foldText(q).split(RegExp(r'[^a-z0-9]+'))) if (w.length >= 2 && !_stop.contains(w)) w];

/// Entrées de recherche : (genre, titre, texte complet, référence). Fournies par l'écran (sujets du guide, articles d'aide, questions publiées).
typedef HelpEntry = ({String kind, String title, String body, String ref});

/// Recherche dans les rubriques : chaque mot doit se retrouver (titre pesant plus que le corps) ; sans résultat complet, les entrées contenant au moins un mot.
List<HelpHit> searchEntries(List<HelpEntry> entries, String q) {
  final words = searchWords(q);
  if (words.isEmpty) return const [];
  List<HelpHit> run(bool all) {
    final hits = <HelpHit>[];
    for (final e in entries) {
      final t = foldText(e.title), b = foldText(e.body);
      var score = 0, found = 0;
      for (final w in words) {
        final inTitle = t.contains(w), inBody = b.contains(w);
        if (inTitle || inBody) found++;
        score += (inTitle ? 5 : 0) + (inBody ? 1 : 0);
      }
      if (found == 0 || (all && found < words.length)) continue;
      hits.add(HelpHit(kind: e.kind, title: e.title, snippet: _snippet(e.body, words), ref: e.ref, score: score));
    }
    hits.sort((a, b) => b.score.compareTo(a.score));
    return hits;
  }

  final full = run(true);
  return full.isNotEmpty ? full : run(false);
}

String _snippet(String body, List<String> words) {
  final flat = body.replaceAll(RegExp(r'\s+'), ' ').trim();
  final f = foldText(flat);
  var at = -1;
  for (final w in words) {
    final i = f.indexOf(w);
    if (i >= 0 && (at < 0 || i < at)) at = i;
  }
  if (at < 0) return flat.length > 110 ? '${flat.substring(0, 107)}…' : flat;
  final start = at > 30 ? at - 30 : 0;
  final end = (start + 110).clamp(0, flat.length);
  return '${start > 0 ? '…' : ''}${flat.substring(start, end)}${end < flat.length ? '…' : ''}';
}

/// Entrées de recherche issues des sujets du guide.
List<HelpEntry> guideEntries() => [
      for (final t in guideTopics)
        (kind: 'topic', title: t.title, body: '${t.summary} ${t.keywords} ${t.category} ${[for (final s in t.steps) '${s.title} ${s.text}'].join(' ')}', ref: t.id),
    ];
