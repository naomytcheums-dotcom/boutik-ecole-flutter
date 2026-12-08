import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../gen.dart' show gAlert, gDialog, gSaved, gToast;
import '../i18n.dart' show Text;
import 'auth.dart';
import 'backend.dart';
import 'coorganisation.dart' show AnnouncementCoorgBlock;
import 'marche/marche_data.dart';
import 'marche/marche_widgets.dart';
import 'form_options.dart';
import 'opportunites_screens.dart' show oppDeadlineLabel, oppModes;
import 'share.dart' show openUrl, shareText, siteUrl;
import 'tara_payment.dart';
import 'access.dart' show roleKey;
import 'company_screens.dart' show companyProvider;
import 'media_access.dart';
import 'profile_covers.dart' show CoverMedia;
import 'date_pick.dart' show pickDateInto;
import 'talents.dart' show askText;
import 'social_posts.dart' show uploadPostMedia;

/// Concours, bourses, hackathons et appels à projets : fiche complète pour décider en 10 secondes, filtres, rappel 3 jours avant la date limite,
/// partage WhatsApp et section « Ils ont gagné ». Tout vient du serveur (migration 20261114001400) ; aucune annonce n'est inventée.

const annKinds = {
  '': 'Tous les types',
  'contest': 'Concours',
  'scholarship': 'Bourse',
  'hackathon': 'Hackathon',
  'call': 'Appel à projets',
  'internship': 'Stage',
  'job': 'Emploi',
  'training': 'Formation gratuite',
  'challenge': 'Défi',
  'innovation_challenge': 'Challenge d’innovation',
  'event': 'Événement',
  'partnership': 'Appel à partenariat',
  'innovation': 'Présentation d’innovation',
  'funding': 'Recherche de financement',
  'collaboration': 'Demande de collaboration',
};

/// Annonces entre organisations (pas un concours) : ni récompense en argent, ni conditions d'étudiant.
bool annIsBusiness(String kind) => const {'partnership', 'innovation', 'funding', 'collaboration'}.contains(kind);
const annDomains = {
  '': 'Tous les domaines',
  'tech': 'Tech',
  'entrepreneurship': 'Entrepreneuriat',
  'design': 'Design',
  'agriculture': 'Agriculture',
  'health': 'Santé',
  'environment': 'Environnement',
  'scholarship': 'Bourse d’étude',
  'other': 'Autre',
};
const annOrganizers = {'university': 'Université', 'company': 'Organisation', 'ngo': 'ONG', 'government': 'Gouvernement', 'other': 'Autre'};

/// Type d'organisateur proposé par défaut selon le rôle (une entreprise ne se présente pas comme une université).
String defaultOrganizerKind(String role) => switch (role) {
      'company' => 'company',
      'other' => 'ngo',
      'dept' || 'direction' || 'admin' => 'university',
      _ => 'other',
    };
/// Choix proposés pour les documents, les étapes et les critères, selon le type d’annonce (aucune virgule dans les libellés).
List<String> annDocumentChoices(String kind) => annIsBusiness(kind)
    ? [
        'Présentation de l’organisation',
        ...switch (kind) {
          'funding' => const ['Description du projet', 'Budget prévisionnel', 'Plan d’affaires', 'Prototype ou démonstration'],
          'innovation' => const ['Description du projet', 'Prototype ou démonstration', 'Vidéo de présentation'],
          _ => const ['Proposition de partenariat', 'Références'],
        },
      ]
    : [
      'CV',
      'Carte d’étudiant',
      'Pièce d’identité',
      'Lettre de motivation',
      ...switch (kind) {
        'scholarship' => const ['Relevé de notes', 'Certificat de scolarité', 'Diplôme ou attestation de réussite', 'Lettre de recommandation', 'Justificatif de revenus'],
        'call' => const ['Description du projet', 'Budget prévisionnel', 'Plan d’action', 'Présentation du projet'],
        'internship' || 'job' => const ['Relevé de notes', 'Diplôme ou attestation de réussite', 'Portfolio', 'Lettre de recommandation'],
        'training' => const ['Relevé de notes'],
        _ => const ['Description du projet', 'Présentation du projet', 'Prototype ou démonstration', 'Vidéo de présentation', 'Composition de l’équipe'],
      },
    ];

List<String> annStepChoices(String kind) => annIsBusiness(kind)
    ? const ['Prendre contact', 'Envoyer les documents', 'Rendez-vous de présentation', 'Étude de la proposition', 'Réponse']
    : [
      'Créer un compte sur le site officiel',
      'Remplir le formulaire en ligne',
      'Envoyer les documents',
      if (const {'contest', 'hackathon', 'call', 'challenge', 'innovation_challenge'}.contains(kind)) 'Soumettre le projet',
      'Présélection des dossiers',
      if (kind == 'scholarship' || kind == 'internship' || kind == 'job' || kind == 'training') 'Test ou épreuve écrite',
      if (kind == 'scholarship' || kind == 'internship' || kind == 'job' || kind == 'training') 'Entretien',
      if (kind == 'hackathon') 'Participer à l’événement',
      if (const {'contest', 'hackathon', 'call', 'challenge', 'innovation_challenge'}.contains(kind)) 'Présentation devant le jury',
      'Annonce des résultats',
    ];

List<String> annCriteriaChoices(String kind) => switch (kind) {
      'scholarship' => const ['Résultats scolaires', 'Motivation', 'Situation sociale', 'Projet d’études'],
      'call' => const ['Impact attendu', 'Faisabilité', 'Budget réaliste', 'Compétences de l’équipe', 'Originalité'],
      'internship' || 'job' => const ['Compétences', 'Expérience', 'Formation', 'Motivation', 'Disponibilité'],
      'training' => const ['Motivation', 'Niveau requis', 'Ordre d’inscription'],
      'event' => const ['Ordre d’inscription', 'Public visé', 'Motivation'],
      'partnership' || 'collaboration' => const ['Complémentarité', 'Références', 'Capacité à livrer', 'Proximité'],
      'funding' || 'innovation' => const ['Impact attendu', 'Faisabilité', 'Marché visé', 'Compétences de l’équipe', 'Originalité'],
      _ => const ['Originalité', 'Utilité pour la communauté', 'Faisabilité', 'Qualité de la démonstration', 'Travail d’équipe'],
    };

/// Une offre d’emploi ou de stage ne porte ni récompense ni séquestre.
bool annAllowsPrize(String kind) => kind != 'job' && kind != 'internship' && kind != 'event' && !annIsBusiness(kind);

const annCosts = {'': 'Gratuit ou payant', 'free': 'Gratuit', 'paid': 'Payant'};
const annWithin = {'': 'Toute date limite', '7': 'Dans 7 jours', '30': 'Dans 30 jours'};

/// Badges d'une annonce : Vérifié, Nouveau (moins de 7 jours), Bientôt expiré (7 jours ou moins), Populaire.
List<String> annBadges(Map<String, dynamic> a, DateTime now) {
  final created = DateTime.tryParse('${a['created_at']}');
  final deadline = DateTime.tryParse('${a['deadline']}');
  final today = DateTime(now.year, now.month, now.day);
  return [
    if (a['verified'] == true) 'Vérifié',
    if (created != null && now.difference(created).inDays < 7) 'Nouveau',
    if (deadline != null && !DateTime(deadline.year, deadline.month, deadline.day).isBefore(today) && DateTime(deadline.year, deadline.month, deadline.day).difference(today).inDays <= 7) 'Bientôt expiré',
    if (a['popular'] == true) 'Populaire',
  ];
}

/// « Gratuit » ou « Payant : 5 000 FCFA ».
String annCostLabel(Map<String, dynamic> a) => a['free'] == false ? (a['cost_amount'] == null ? 'Payant' : 'Payant : ${a['cost_amount']} ${a['cost_currency']}') : 'Gratuit';

/// Qui peut postuler : niveau, âge, filière, pays éligible, et si c'est réservé à l'IUT ou ouvert à tous.
String annEligibility(Map<String, dynamic> a) {
  final parts = [for (final k in ['eligible_level', 'eligible_age', 'eligible_department', 'eligible_country']) if ('${a[k] ?? ''}'.trim().isNotEmpty) '${a[k]}'.trim()];
  parts.add(a['iut_only'] == true ? 'Réservé aux étudiants de l’IUT' : 'Ouvert à tous');
  return parts.join(' · ');
}

class AnnQuery {
  const AnnQuery({this.kind = '', this.domain = '', this.cost = '', this.place = '', this.within = '', this.country = '', this.q = '', this.saved = false});
  final String kind, domain, cost, place, within, country, q;
  final bool saved;
  AnnQuery copy({String? kind, String? domain, String? cost, String? place, String? within, String? country, String? q, bool? saved}) =>
      AnnQuery(kind: kind ?? this.kind, domain: domain ?? this.domain, cost: cost ?? this.cost, place: place ?? this.place, within: within ?? this.within, country: country ?? this.country, q: q ?? this.q, saved: saved ?? this.saved);
  Map<String, dynamic> get params => {
        if (kind.isNotEmpty) 'p_kind': kind,
        if (domain.isNotEmpty) 'p_domain': domain,
        if (cost.isNotEmpty) 'p_free': cost,
        if (place.isNotEmpty) 'p_place': place,
        if (within.isNotEmpty) 'p_within_days': int.tryParse(within),
        if (country.trim().isNotEmpty) 'p_country': country.trim(),
        if (q.trim().isNotEmpty) 'p_q': q.trim(),
        if (saved) 'p_saved': true,
        'p_limit': 40,
      };
  @override
  bool operator ==(Object o) => o is AnnQuery && o.kind == kind && o.domain == domain && o.cost == cost && o.place == place && o.within == within && o.country == country && o.q == q && o.saved == saved;
  @override
  int get hashCode => Object.hash(kind, domain, cost, place, within, country, q, saved);
}

Future<List<Map<String, dynamic>>> _list(String fn, Map<String, dynamic> p) async {
  final r = await marcheCall(fn, p);
  if (r.error != null) throw MarcheException(r.error);
  return [for (final x in (r.data as List? ?? const [])) Map<String, dynamic>.from(x as Map)];
}

final annsProvider = FutureProvider.autoDispose.family<List<Map<String, dynamic>>, AnnQuery>((ref, q) {
  ref.watch(authProvider.select((a) => a.current?.serverId));
  return _list('anns_list', q.params);
});
/// Image ou vidéo des annonces, demandées en une fois ([ids] séparés par des virgules). Une erreur de lecture laisse la carte sans
/// visuel : l'annonce reste consultable.
final annMediaProvider = FutureProvider.autoDispose.family<Map<String, dynamic>, String>((ref, ids) async {
  ref.watch(authProvider.select((a) => a.current?.serverId));
  if (ids.isEmpty) return const {};
  final r = await marcheCall('ann_media', {'p_ids': ids.split(',')});
  return r.error == null && r.data is Map ? Map<String, dynamic>.from(r.data as Map) : const {};
});

/// Le visuel d'une annonce, au format large ; rien pour les annonces déposées avant qu'il soit demandé.
class AnnMedia extends ConsumerWidget {
  const AnnMedia(this.id, {super.key, this.ids});
  final String id;

  /// Toutes les annonces de la même liste, pour une seule demande au serveur.
  final String? ids;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final m = ref.watch(annMediaProvider(ids ?? id)).value?[id];
    if (m is! Map || '${m['path'] ?? ''}'.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: AspectRatio(aspectRatio: 16 / 9, child: CoverMedia(key: ValueKey('ann-media-$id'), url: Backend.postMediaUrl('${m['path']}'), video: m['kind'] == 'video')),
      ),
    );
  }
}

/// Choix du fichier d'une annonce (remplaçable dans les tests).
Future<PlatformFile?> Function(bool video) annPickMedia = (video) async {
  final p = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: video ? const ['mp4', 'mov'] : const ['jpg', 'jpeg', 'png', 'webp']);
  return p.isEmpty ? null : p.first;
};

final annWinsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) => _list('ann_wins_list', const {'p_limit': 10}));
final annPostedProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) => _list('ann_my_posted', const {}));
final annDetailProvider = FutureProvider.autoDispose.family<Map<String, dynamic>, String>((ref, id) async {
  final r = await marcheCall('ann_detail', {'p_id': id});
  if (r.error != null) throw MarcheException(r.error);
  return Map<String, dynamic>.from(r.data as Map);
});

Widget _box(Widget child) => Container(margin: const EdgeInsets.fromLTRB(16, 0, 16, 10), padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(4), border: Border.all(color: kLine)), child: child);

Widget _pill(String s, Color c) => Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3), decoration: BoxDecoration(color: c.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(4)), child: Text(s, style: mst(10.5, w: FontWeight.w700, c: c)));

Color _badgeColor(String b) => switch (b) {
      'Vérifié' => kViolet,
      'Nouveau' => kGreen,
      'Bientôt expiré' => kRed,
      _ => const Color(0xFF8F5400),
    };

Future<bool> _call(BuildContext context, String fn, Map<String, dynamic> params, {String? ok}) async {
  final r = await marcheCall(fn, params);
  if (!context.mounted) return false;
  if (r.error != null) {
    gToast(context, Backend.userMessage('${r.error}'));
    return false;
  }
  if (ok != null) gToast(context, ok);
  return true;
}

/// Carte d'une annonce : de quoi décider en 10 secondes (date limite, gain, qui peut postuler, coût).
class AnnouncementCard extends StatelessWidget {
  const AnnouncementCard({super.key, required this.a, this.onTap, this.onSave, this.now, this.ids});

  /// Annonces de la même liste (voir [AnnMedia]).
  final String? ids;
  final Map<String, dynamic> a;
  final VoidCallback? onTap, onSave;
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final t = now ?? DateTime.now();
    final deadline = DateTime.tryParse('${a['deadline']}');
    final where = [if ('${a['country']}'.isNotEmpty) '${a['country']}', if ('${a['place']}'.isNotEmpty) '${a['place']}', oppModes['${a['place_kind']}'] ?? ''].where((e) => e.isNotEmpty).join(' · ');
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: _box(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        AnnMedia('${a['id']}', ids: ids),
        Row(children: [
          Expanded(child: Text('${a['organizer']} · ${annOrganizers['${a['organizer_kind']}'] ?? ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: mst(12, w: FontWeight.w700, c: kGrey))),
          if (onSave != null) GestureDetector(behavior: HitTestBehavior.opaque, onTap: onSave, child: Padding(padding: const EdgeInsets.all(4), child: Icon(a['saved'] == true ? Icons.bookmark : Icons.bookmark_border, color: a['saved'] == true ? kViolet : kGrey))),
        ]),
        const SizedBox(height: 4),
        Text('${a['title']}', style: mst(15, w: FontWeight.w800)),
        const SizedBox(height: 2),
        Text([annKinds['${a['kind']}'] ?? '', annDomains['${a['domain']}'] ?? '', where].where((e) => e.isNotEmpty).join(' · '), style: mst(12, c: kGrey)),
        const SizedBox(height: 8),
        Wrap(spacing: 6, runSpacing: 4, children: [
          _pill(oppDeadlineLabel(deadline, t), deadline != null && deadline.difference(DateTime(t.year, t.month, t.day)).inDays <= 3 ? kRed : kViolet),
          _pill(annCostLabel(a), a['free'] == false ? const Color(0xFF8F5400) : kGreen),
          if (mInt(a['prize_amount']) > 0 && ['held', 'awarded'].contains('${a['prize_status']}')) _pill('Récompense garantie ${mFcfa(mInt(a['prize_amount']))}', kGreen),
          for (final b in annBadges(a, t)) _pill(b, _badgeColor(b)),
        ]),
        if ('${a['reward']}'.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text('Gain : ${a['reward']}', style: mst(13, w: FontWeight.w700))),
        Padding(padding: const EdgeInsets.only(top: 4), child: Text('Qui peut postuler : ${annEligibility(a)}', style: mst(12, c: kGrey).copyWith(height: 1.35))),
      ])),
    );
  }
}

// ------------------------------------------------------------------ liste

class ContestAnnouncementsScreen extends ConsumerStatefulWidget {
  const ContestAnnouncementsScreen({super.key});

  @override
  ConsumerState<ContestAnnouncementsScreen> createState() => _AnnsState();
}

/// Les étudiants et les clients ne publient pas d'annonce (le serveur les refuse) ; visiteurs et autres rôles voient le bouton.
bool _canPost(String role) => role != 'student' && role != 'client';

class _AnnsState extends ConsumerState<ContestAnnouncementsScreen> {
  final _q = TextEditingController(), _country = TextEditingController();
  AnnQuery _query = const AnnQuery();

  @override
  void dispose() {
    _q.dispose();
    _country.dispose();
    super.dispose();
  }

  void _set(AnnQuery q) => setState(() => _query = q);

  Future<void> _save(Map<String, dynamic> a) async {
    if (!await requireLogin(context, ref, 'enregistrer un concours') || !mounted) return;
    if (await _call(context, 'ann_save_toggle', {'p_id': a['id']})) ref.invalidate(annsProvider);
  }

  Future<void> _won() async {
    if (!await requireLogin(context, ref, 'partager une victoire') || !mounted) return;
    if (roleKey(ref.read(authProvider).current) != 'student') return gAlert(context, 'Victoire', 'Seuls les étudiants peuvent déclarer une victoire à un concours.');
    final title = TextEditingController(), prize = TextEditingController(), year = TextEditingController(text: '${DateTime.now().year}'), proof = TextEditingController();
    InputDecoration deco(String l, {String? hint}) => InputDecoration(labelText: l, hintText: hint, border: OutlineInputBorder(borderRadius: BorderRadius.circular(4)));
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(8))),
      builder: (c) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(c).viewInsets.bottom),
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('J’ai gagné un concours', style: mst(18, w: FontWeight.w800)),
            Text('Votre victoire est publiée après vérification de la preuve par l’équipe.', style: mst(12.5, c: kGrey)),
            const SizedBox(height: 12),
            TextField(controller: title, decoration: deco('Concours gagné', hint: 'Hackathon Orange Digital Center')),
            const SizedBox(height: 10),
            TextField(controller: prize, decoration: deco('Prix', hint: '1er prix, bourse…')),
            const SizedBox(height: 10),
            TextField(controller: year, keyboardType: TextInputType.number, decoration: deco('Année')),
            const SizedBox(height: 10),
            TextField(controller: proof, keyboardType: TextInputType.url, decoration: deco('Lien de preuve', hint: 'Article, photo ou page officielle : https://…')),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: mButton('Annuler', () => Navigator.pop(c, false), dark: false)),
              const SizedBox(width: 10),
              Expanded(child: mButton('Envoyer', () => Navigator.pop(c, true))),
            ]),
          ]),
        ),
      ),
    );
    if (ok != true || !mounted) return;
    await _call(context, 'ann_win_submit', {'p_title': title.text, 'p_prize': prize.text, 'p_year': int.tryParse(year.text), 'p_proof': proof.text}, ok: 'Merci ! Votre victoire sera publiée après vérification.');
  }

  @override
  Widget build(BuildContext context) {
    final role = roleKey(ref.watch(authProvider).current);
    final async = ref.watch(annsProvider(_query));
    return MarchePage(maxWidth: 760, 
      title: 'Concours et bourses',
      actions: [IconButton(tooltip: 'Mes annonces', onPressed: () => context.push('/concours/mes'), icon: const Icon(Icons.inbox_outlined))],
      child: ListView(padding: const EdgeInsets.only(bottom: 90), children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: TextField(controller: _q, textInputAction: TextInputAction.search, onSubmitted: (v) => _set(_query.copy(q: v)), decoration: InputDecoration(hintText: 'Bourse, hackathon, appel à projets…', prefixIcon: const Icon(Icons.search), filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(4), borderSide: BorderSide.none), contentPadding: const EdgeInsets.symmetric(vertical: 12))),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Column(children: [
            Row(children: [
              Expanded(child: MDropdown(label: 'Type', value: _query.kind, items: annKinds, onChanged: (v) => _set(_query.copy(kind: v)))),
              const SizedBox(width: 10),
              Expanded(child: MDropdown(label: 'Domaine', value: _query.domain, items: annDomains, onChanged: (v) => _set(_query.copy(domain: v)))),
            ]),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: MDropdown(label: 'Coût', value: _query.cost, items: annCosts, onChanged: (v) => _set(_query.copy(cost: v)))),
              const SizedBox(width: 10),
              Expanded(child: MDropdown(label: 'Lieu', value: _query.place, items: oppModes, onChanged: (v) => _set(_query.copy(place: v)))),
            ]),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: MDropdown(label: 'Date limite', value: _query.within, items: annWithin, onChanged: (v) => _set(_query.copy(within: v)))),
              const SizedBox(width: 10),
              Expanded(child: TextField(controller: _country, onSubmitted: (v) => _set(_query.copy(country: v)), decoration: InputDecoration(hintText: 'Pays (Cameroun, Canada…)', isDense: true, filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(4), borderSide: const BorderSide(color: kLine)), contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14)))),
            ]),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
          child: Row(children: [
            Expanded(child: mButton(_query.saved ? 'Toutes les annonces' : 'Mes enregistrés', () => _set(_query.copy(saved: !_query.saved)), dark: false, icon: Icons.bookmark_border)),
            if (_canPost(role)) ...[
              const SizedBox(width: 10),
              Expanded(child: mButton('Publier', () => context.push('/concours/publier'), dark: false, icon: Icons.add)),
            ],
          ]),
        ),
        mSectionTitle(_query.saved ? 'Mes enregistrés' : 'À venir'),
        mAsync<List<Map<String, dynamic>>>(
          async,
          (l) => l.isEmpty
              ? mNote(_query.saved ? 'Aucune annonce enregistrée.' : 'Aucune annonce ne correspond pour le moment.\nBourses, hackathons et appels à projets apparaîtront ici dès leur publication.')
              : Column(children: [for (final a in l) AnnouncementCard(a: a, ids: l.map((x) => '${x['id']}').join(','), onTap: () => context.push('/concours/${a['id']}'), onSave: () => _save(a))]),
        ),
        mSectionTitle('Ils ont gagné', trailing: role == 'student' || role == 'visitor' ? GestureDetector(onTap: _won, child: Text('J’ai gagné', style: mst(12.5, w: FontWeight.w700, c: kViolet))) : null),
        mAsync<List<Map<String, dynamic>>>(
          ref.watch(annWinsProvider),
          (l) => l.isEmpty
              ? Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Text('Les étudiants qui ont gagné un concours apparaîtront ici, avec leur preuve.', style: mst(13, c: kGrey)))
              : Column(children: [
                  for (final w in l)
                    _box(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${w['name']}${'${w['department'] ?? ''}'.isEmpty ? '' : ', ${w['department']}'}', style: mst(13.5, w: FontWeight.w800)),
                      Text('${w['title']}${'${w['prize']}'.isEmpty ? '' : ' · ${w['prize']}'}${w['year'] == null ? '' : ' · ${w['year']}'}', style: mst(13, c: kGrey)),
                      GestureDetector(onTap: () => openUrl(context, '${w['proof_url']}'), child: Padding(padding: const EdgeInsets.only(top: 4), child: Text('Voir la preuve', style: mst(12.5, w: FontWeight.w700, c: kViolet)))),
                    ])),
                ]),
        ),
      ]),
    );
  }
}

// ------------------------------------------------------------------ fiche complète

class AnnouncementDetailScreen extends ConsumerWidget {
  const AnnouncementDetailScreen({super.key, required this.id});
  final String id;

  /// Avertit avant d'ouvrir un site externe : l'adresse vient de l'organisateur et n'est pas vérifiée par la plateforme.
  Future<void> _leave(BuildContext context, String url) async {
    final host = Uri.tryParse(url)?.host ?? '';
    final go = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Vous quittez Boutik-École'),
        content: Text('Ce lien ouvre un site externe${host.isEmpty ? '' : ' ($host)'}, renseigné par l’organisateur : Boutik-École ne l’a pas vérifié. Ne payez rien et ne communiquez aucun mot de passe sans avoir vérifié l’organisateur.'),
        actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Rester')), TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Continuer'))],
      ),
    );
    if (go == true && context.mounted) await openUrl(context, url);
  }

  String _date(Object? v) {
    final d = DateTime.tryParse('$v');
    return d == null ? '' : '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
  }

  Widget _list(String title, List items, {bool numbered = false}) => items.isEmpty
      ? const SizedBox.shrink()
      : _box(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: mst(14, w: FontWeight.w800)),
          const SizedBox(height: 6),
          for (var i = 0; i < items.length; i++) Padding(padding: const EdgeInsets.only(top: 4), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(numbered ? 'Étape ${i + 1} · ' : '• ', style: mst(13, w: FontWeight.w800)), Expanded(child: Text('${items[i]}', style: mst(13).copyWith(height: 1.4)))])),
        ]));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MarchePage(maxWidth: 760, 
      title: 'Annonce',
      child: mAsync<Map<String, dynamic>>(ref.watch(annDetailProvider(id)), (a) {
        final link = '$siteUrl/#/concours/$id';
        final dates = [
          if (a['opens_on'] != null) 'Ouverture : ${_date(a['opens_on'])}',
          if (a['deadline'] != null) 'Date limite : ${_date(a['deadline'])}',
          if (a['results_on'] != null) 'Résultats : ${_date(a['results_on'])}',
          if (a['program_start'] != null) 'Début du programme : ${_date(a['program_start'])}',
        ];
        return ListView(padding: const EdgeInsets.only(bottom: 90), children: [
          AnnouncementCard(a: a),
          if (a['status'] == 'pending') _box(Text('Cette annonce est en attente de validation par l’équipe.', style: mst(13, w: FontWeight.w700, c: const Color(0xFFB45309)))),
          if (a['status'] == 'rejected') _box(Text('Annonce refusée${'${a['review_note'] ?? ''}'.isEmpty ? '' : ' : ${a['review_note']}'}', style: mst(13, w: FontWeight.w700, c: kRed))),
          if ('${a['description']}'.isNotEmpty) _box(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('De quoi s’agit-il ?', style: mst(14, w: FontWeight.w800)), const SizedBox(height: 6), Text('${a['description']}', style: mst(13.5).copyWith(height: 1.5)), if ('${a['why']}'.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text('Pourquoi : ${a['why']}', style: mst(13, c: kGrey).copyWith(height: 1.45)))])),
          _list('Conditions d’éligibilité', a['conditions'] as List? ?? const []),
          _list('Documents à fournir', a['documents'] as List? ?? const []),
          _list('Comment postuler', a['steps'] as List? ?? const [], numbered: true),
          _list('Critères de sélection', a['criteria'] as List? ?? const []),
          if (dates.isNotEmpty) _box(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Dates clés', style: mst(14, w: FontWeight.w800)), for (final d in dates) Padding(padding: const EdgeInsets.only(top: 4), child: Text(d, style: mst(13)))])),
          AnnouncementCoorgBlock(id: id),
          Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 8), child: mButton('Postuler sur le site officiel', () => _leave(context, '${a['official_url']}'), width: double.infinity, icon: Icons.open_in_new)),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Row(children: [
              Expanded(
                child: mButton(a['saved'] == true ? 'Enregistré' : 'Enregistrer', () async {
                  if (!await requireLogin(context, ref, 'enregistrer un concours') || !context.mounted) return;
                  if (await _call(context, 'ann_save_toggle', {'p_id': id})) ref.invalidate(annDetailProvider(id));
                }, dark: false, icon: a['saved'] == true ? Icons.bookmark : Icons.bookmark_border),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: mButton(a['reminder'] == true ? 'Rappel activé' : 'Rappel 3 jours avant', a['deadline'] == null ? null : () async {
                  if (!await requireLogin(context, ref, 'activer un rappel') || !context.mounted) return;
                  if (await _call(context, 'ann_remind', {'p_id': id, 'p_on': a['reminder'] != true}, ok: a['reminder'] == true ? 'Rappel retiré.' : 'Rappel activé : vous serez prévenu 3 jours avant la date limite.')) ref.invalidate(annDetailProvider(id));
                }, dark: false, icon: Icons.notifications_none_outlined),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Row(children: [
              Expanded(child: mButton('WhatsApp', () => openUrl(context, 'https://wa.me/?text=${Uri.encodeComponent('${a['title']} : $link')}'), dark: false, icon: Icons.chat_outlined)),
              const SizedBox(width: 8),
              Expanded(child: mButton('Partager', () => shareText(context, '${a['title']} (${a['organizer']}) : $link', subject: '${a['title']}'), dark: false, icon: Icons.share_outlined)),
              const SizedBox(width: 8),
              Expanded(
                child: mButton('Copier le lien', () async {
                  await Clipboard.setData(ClipboardData(text: link));
                  if (context.mounted) gToast(context, 'Lien copié');
                }, dark: false, icon: Icons.link),
              ),
            ]),
          ),
        ]);
      }),
    );
  }
}

// ------------------------------------------------------------------ mes annonces et validation par l'équipe

/// Paiement de la récompense : la somme est conservée par Boutik-École jusqu'à l'attribution au gagnant.
Future<void> payPrize(BuildContext context, WidgetRef ref, String annId, {String? title}) async {
  final r = await marcheCall('ann_prize_checkout', {'p_ann': annId});
  if (!context.mounted) return;
  if (r.error != null) {
    await gAlert(context, 'Paiement impossible', Backend.userMessage('${r.error}'));
    return;
  }
  final tx = Map<String, dynamic>.from(r.data as Map);
  await payWithTara(context, ref, reference: '${tx['reference']}', amount: (tx['amount'] as num).toInt(), label: 'la récompense « ${title ?? tx['title']} »');
  ref.invalidate(annPostedProvider);
}

Future<void> awardPrize(BuildContext context, WidgetRef ref, Map<String, dynamic> a) async {
  final email = TextEditingController();
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text('Attribuer ${mFcfa(mInt(a['prize_amount']))}'),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Adresse e-mail du compte étudiant gagnant. La somme lui est réservée en entier ; l’équipe Boutik-École la débloque sur son solde.', style: mst(12.5, c: kGrey)),
        const SizedBox(height: 10),
        TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'E-mail du gagnant', hintText: 'prenom.nom@…')),
      ]),
      actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: Text('Annuler')), TextButton(onPressed: () => Navigator.pop(c, true), child: Text('Attribuer'))],
    ),
  );
  final mail = email.text.trim();
  email.dispose();
  if (ok != true || !context.mounted || mail.isEmpty) return;
  final r = await marcheCall('ann_prize_award', {'p_ann': a['id'], 'p_winner_email': mail});
  if (!context.mounted) return;
  if (r.error != null) {
    await gAlert(context, 'Attribution impossible', Backend.userMessage('${r.error}'));
    return;
  }
  if (r.data == 'not_eligible') {
    await gAlert(context, 'Gagnant non éligible', 'Le gagnant doit être un étudiant vérifié lié à cette annonce (annonce enregistrée, rappel programmé ou victoire déclarée). Vérifiez l’adresse e-mail.');
    return;
  }
  await gAlert(context, 'Récompense attribuée', 'Le gagnant est prévenu. L’équipe Boutik-École débloque la somme sur son solde.');
  ref.invalidate(annPostedProvider);
}

/// État et actions de la récompense sous séquestre, sous une annonce.
List<Widget> prizeActions(BuildContext context, WidgetRef ref, Map<String, dynamic> a, {required bool staff, required bool admin}) {
  final amount = mInt(a['prize_amount']);
  final st = '${a['prize_status'] ?? 'none'}';
  if (amount <= 0 || st == 'none') return const [];
  final payable = !a.containsKey('approved') || (a['approved'] == true && a['status'] == 'pending');
  final label = switch (st) {
    'awaiting' => payable ? 'Récompense ${mFcfa(amount)} : à payer pour pouvoir publier' : 'Récompense ${mFcfa(amount)} : sera à payer après la validation',
    'held' => 'Récompense ${mFcfa(amount)} : en attente d’attribution',
    'awarded' => 'Récompense ${mFcfa(amount)} : attribuée à ${a['prize_winner_name'] ?? 'un étudiant'}',
    'refunded' => 'Récompense ${mFcfa(amount)} : remboursée à l’organisateur',
    _ => '',
  };
  return [
    Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 6), child: Row(children: [const Icon(Icons.lock_outline, size: 16, color: kViolet), const SizedBox(width: 6), Expanded(child: Text(label, style: mst(12.5, w: FontWeight.w700, c: st == 'awaiting' ? const Color(0xFFB45309) : kInk)))])),
    if (!staff && st == 'awaiting' && payable) Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 8), child: mButton('Payer la récompense (${mFcfa(amount)})', () => payPrize(context, ref, '${a['id']}', title: '${a['title']}'), icon: Icons.phone_android)),
    if (!staff && st == 'held' && a['status'] == 'published') Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 8), child: mButton('Attribuer la récompense', () => awardPrize(context, ref, a), icon: Icons.emoji_events_outlined)),
    if (admin && st == 'held') Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 8), child: mButton('Rembourser l’organisateur (aucun gagnant)', () async {
      if (await _call(context, 'ann_prize_refund', {'p_ann': a['id'], 'p_note': 'Aucun gagnant désigné'}, ok: 'Récompense marquée remboursée : effectuez le remboursement Mobile Money.')) ref.invalidate(annPostedProvider);
    }, dark: false)),
  ];
}

/// Avec une récompense encore à payer, « valider » n’est pas encore « publier » (migration 20261207030000).
bool _awaitsPayment(Map<String, dynamic> a) => a.containsKey('approved') && a['prize_status'] == 'awaiting';

class MyAnnouncementsScreen extends ConsumerWidget {
  const MyAnnouncementsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final staff = (ref.watch(authProvider).current?.staff ?? '').isNotEmpty;
    final admin = roleKey(ref.watch(authProvider).current) == 'admin';
    return MarchePage(maxWidth: 760, 
      title: staff ? 'Annonces à valider' : 'Mes annonces',
      child: ListView(padding: const EdgeInsets.only(bottom: 90), children: [
        mAsync<List<Map<String, dynamic>>>(
          ref.watch(annPostedProvider),
          (l) => l.isEmpty
              ? mNote('Aucune annonce pour le moment.')
              : Column(children: [
                  for (final a in l)
                    Column(children: [
                      AnnouncementCard(a: a, onTap: () => context.push('/concours/${a['id']}')),
                      ...prizeActions(context, ref, a, staff: staff, admin: admin),
                      if (const {'changes', 'rejected'}.contains(a['status']) && '${a['review_note'] ?? ''}'.isNotEmpty)
                        Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 6), child: Align(alignment: Alignment.centerLeft, child: Text('Motif : ${a['review_note']}', style: mst(13).copyWith(height: 1.4)))),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Wrap(spacing: 8, children: [
                          if (a['status'] == 'changes' && !staff)
                            TextButton(key: Key('ann-fix-${a['id']}'), onPressed: () async {
                              if (await gDialog<bool>(context: context, builder: (_) => _FixDialog(a: a)) == true) ref.invalidate(annPostedProvider);
                            }, child: const Text('Corriger et renvoyer')),
                          if (a['status'] == 'pending' && staff && a['approved'] != true)
                            TextButton(key: Key('ann-changes-${a['id']}'), onPressed: () async {
                              final why = await askText(context, title: 'Demander des corrections', body: 'Dites précisément ce que l’organisateur doit changer.', hint: 'À corriger…', ok: 'Envoyer', min: 10);
                              if (why == null || !context.mounted) return;
                              if (await _call(context, 'ann_request_changes', {'p_id': a['id'], 'p_note': why.trim()}, ok: 'Corrections demandées.')) ref.invalidate(annPostedProvider);
                            }, child: const Text('Demander des corrections')),
                          TextButton(key: Key('ann-history-${a['id']}'), onPressed: () => _showHistory(context, '${a['id']}'), child: const Text('Historique')),
                        ]),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                        child: a['status'] == 'pending' && staff && a['approved'] != true
                            ? Row(children: [
                                Expanded(child: mButton('Refuser', () async {
                                  final why = await askText(context, title: 'Refuser l’annonce', body: 'Le motif est envoyé à l’organisateur.', hint: 'Motif…', ok: 'Refuser', min: 3);
                                  if (why == null || !context.mounted) return;
                                  if (await _call(context, 'ann_decide', {'p_id': a['id'], 'p_approve': false, 'p_note': why.trim()}, ok: 'Annonce refusée.')) ref.invalidate(annPostedProvider);
                                }, dark: false)),
                                const SizedBox(width: 8),
                                Expanded(child: mButton('Publier', () async {
                                  if (await _call(context, 'ann_decide', {'p_id': a['id'], 'p_approve': true, 'p_verified': false}, ok: _awaitsPayment(a) ? 'Annonce validée : l’organisateur est invité à payer.' : 'Annonce publiée.')) ref.invalidate(annPostedProvider);
                                })),
                                const SizedBox(width: 8),
                                Expanded(child: mButton('Vérifiée', () async {
                                  if (await _call(context, 'ann_decide', {'p_id': a['id'], 'p_approve': true, 'p_verified': true}, ok: _awaitsPayment(a) ? 'Annonce validée (badge Vérifié) : l’organisateur est invité à payer.' : 'Annonce publiée avec le badge Vérifié.')) ref.invalidate(annPostedProvider);
                                })),
                              ])
                            : Row(children: [
                                Expanded(child: Text(a['status'] == 'pending' && a['approved'] == true ? 'Validée : en attente du paiement' : const {'pending': 'En attente de validation', 'published': 'Publiée', 'rejected': 'Refusée', 'closed': 'Clôturée', 'changes': 'Corrections demandées'}['${a['status']}'] ?? '', style: mst(12.5, w: FontWeight.w700, c: kGrey))),
                                if (a['status'] == 'published') SizedBox(width: 120, child: mButton('Clôturer', () async {
                                  if (await _call(context, 'ann_close', {'p_id': a['id']}, ok: 'Annonce clôturée.')) ref.invalidate(annPostedProvider);
                                }, dark: false)),
                              ]),
                      ),
                    ]),
                ]),
        ),
        if (staff) ...[
          mSectionTitle('Victoires à valider'),
          const _WinsToValidate(),
        ],
      ]),
    );
  }
}

class _WinsToValidate extends ConsumerStatefulWidget {
  const _WinsToValidate();

  @override
  ConsumerState<_WinsToValidate> createState() => _WinsState();
}

class _WinsState extends ConsumerState<_WinsToValidate> {
  List<Map<String, dynamic>>? _l;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final r = await marcheCall('ann_wins_list', {'p_limit': 20, 'p_pending': true});
    if (!mounted) return;
    setState(() => _l = r.error != null ? const [] : [for (final x in (r.data as List? ?? const [])) Map<String, dynamic>.from(x as Map)]);
  }

  @override
  Widget build(BuildContext context) {
    final l = _l;
    if (l == null) return const SizedBox.shrink();
    if (l.isEmpty) return Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Text('Aucune victoire en attente (réservé à l’équipe).', style: mst(13, c: kGrey)));
    return Column(children: [
      for (final w in l)
        _box(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${w['name']} · ${w['title']}', style: mst(13.5, w: FontWeight.w800)),
          GestureDetector(onTap: () => openUrl(context, '${w['proof_url']}'), child: Text('Voir la preuve', style: mst(12.5, w: FontWeight.w700, c: kViolet))),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: mButton('Refuser', () async {
              if (await _call(context, 'ann_win_decide', {'p_id': w['id'], 'p_approve': false})) await _load();
            }, dark: false)),
            const SizedBox(width: 8),
            Expanded(child: mButton('Publier', () async {
              if (await _call(context, 'ann_win_decide', {'p_id': w['id'], 'p_approve': true}, ok: 'Victoire publiée.')) await _load();
            })),
          ]),
        ])),
    ]);
  }
}

// ------------------------------------------------------------------ publier une annonce

class AnnouncementEditScreen extends ConsumerStatefulWidget {
  const AnnouncementEditScreen({super.key});

  @override
  ConsumerState<AnnouncementEditScreen> createState() => _AnnEditState();
}

class _AnnEditState extends ConsumerState<AnnouncementEditScreen> {
  final _c = {for (final k in ['title', 'organizer', 'country', 'place', 'description', 'why', 'conditions', 'documents', 'steps', 'criteria', 'reward', 'prize', 'level', 'age', 'department', 'eligCountry', 'cost', 'url']) k: TextEditingController()};
  String _kind = 'contest', _domain = 'tech', _orgKind = 'university', _placeKind = 'online';
  String _currency = 'FCFA';
  bool _free = true, _iut = false, _busy = false;
  PlatformFile? _media;
  DateTime? _opens, _deadline, _results, _start;

  @override
  void initState() {
    super.initState();
    _orgKind = defaultOrganizerKind(roleKey(ref.read(authProvider).current));
  }

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  List<String> _lines(String s) => [for (final x in s.split('\n')) if (x.trim().isNotEmpty) x.trim()];
  String? _iso(DateTime? d) => d?.toIso8601String().substring(0, 10);
  List<String> _picked(String k) => [for (final x in _c[k]!.text.split(',')) if (x.trim().isNotEmpty) x.trim()];
  int get _prize => annAllowsPrize(_kind) ? int.tryParse(_c['prize']!.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0 : 0;

  /// Une organisation publie en son nom : le serveur impose déjà ce nom, on l’affiche au lieu de le faire saisir.
  String _companyName() {
    if (roleKey(ref.read(authProvider).current) != 'company') return '';
    return '${ref.read(companyProvider).asData?.value?['company_name'] ?? ''}'.trim();
  }

  String get _organizer => _companyName().isNotEmpty ? _companyName() : _c['organizer']!.text.trim();

  /// Changer de type retire les choix qui n’existent plus dans les listes.
  void _setKind(String v) => setState(() {
        _kind = v;
        for (final (k, choices) in [('documents', annDocumentChoices(v)), ('steps', annStepChoices(v)), ('criteria', annCriteriaChoices(v))]) {
          _c[k]!.text = _picked(k).where(choices.contains).join(', ');
        }
      });

  /// Récapitulatif avant l’envoi à l’équipe.
  Future<bool> _confirm() async {
    final d = _deadline;
    Widget line(String l, String v) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(l, style: mst(11.5, c: kGrey)), Text(v, style: mst(13.5, w: FontWeight.w700))]),
        );
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: Colors.white,
        icon: const Icon(Icons.fact_check_outlined, size: 40, color: kViolet),
        title: const Text('Vérifiez avant d’envoyer'),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              line('Titre', _c['title']!.text.trim()),
              line('Type', annKinds[_kind] ?? ''),
              line('Organisateur', _organizer),
              line('Date limite', d == null ? 'Non précisée' : '${d.day}/${d.month}/${d.year}'),
              if (_picked('documents').isNotEmpty) line('Documents demandés', _picked('documents').join(', ')),
              if (_prize > 0) line('Récompense en argent', mFcfa(_prize)),
              Text(_prize > 0 ? 'L’équipe relit d’abord l’annonce. Vous paierez la récompense seulement après sa validation.' : 'L’équipe relit l’annonce avant qu’elle soit visible.', style: mst(12.5, c: kGrey).copyWith(height: 1.5)),
            ]),
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Corriger')), TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Envoyer à l’équipe'))],
      ),
    );
    return ok == true;
  }

  String? _problem() {
    if (_c['title']!.text.trim().length < 3) return 'Indiquez le titre du concours (3 caractères au moins).';
    if (_organizer.length < 2) return 'Indiquez l’organisateur.';
    if (_media == null) return 'Ajoutez une image ou une vidéo à l’annonce.';
    if (!RegExp(r'^https?://[^\s]+\.[^\s]+').hasMatch(_c['url']!.text.trim())) return 'Indiquez le lien officiel complet, commençant par https://.';
    final today = DateTime.now();
    if (_deadline != null && DateTime(_deadline!.year, _deadline!.month, _deadline!.day).isBefore(DateTime(today.year, today.month, today.day))) return 'La date limite doit être dans le futur.';
    final prize = _prize;
    if (prize > 0 && prize < 1000) return 'La récompense en argent est d’au moins 1 000 FCFA.';
    if (prize > 100000000) return 'La récompense en argent ne peut pas dépasser 100 000 000 FCFA.';
    final cost = _c['cost']!.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (!_free && cost.length > 9) return 'Le coût de participation est trop élevé.';
    return null;
  }

  Future<void> _send() async {
    if (!await requireLogin(context, ref, 'publier une annonce') || !mounted) return;
    final problem = _problem();
    if (problem != null) return gToast(context, problem);
    if (!await _confirm() || !mounted) return;
    final prize = _prize;
    setState(() => _busy = true);
    final up = await uploadPostMedia(context, _media!);
    if (!mounted) return;
    if (up == null) {
      setState(() => _busy = false);
      return;
    }
    final r = await marcheCall('ann_publish', {
      'p_path': up.path,
      'p_kind': up.kind,
      'p': {
        'title': _c['title']!.text,
        'organizer': _organizer,
        'organizer_kind': _orgKind,
        'country': _c['country']!.text,
        'place_kind': _placeKind,
        'place': _c['place']!.text,
        'domain': _domain,
        'kind': _kind,
        'description': _c['description']!.text,
        'why': _c['why']!.text,
        'conditions': _lines(_c['conditions']!.text),
        'documents': _picked('documents'),
        'steps': _picked('steps'),
        'criteria': _picked('criteria'),
        'opens_on': _iso(_opens),
        'deadline': _iso(_deadline),
        'results_on': _iso(_results),
        'program_start': _iso(_start),
        'reward': _c['reward']!.text,
        'eligible_level': _c['level']!.text,
        'eligible_age': _c['age']!.text,
        'eligible_department': _c['department']!.text,
        'eligible_country': _c['eligCountry']!.text,
        'iut_only': _iut,
        'free': _free,
        'cost_amount': _free ? null : int.tryParse(_c['cost']!.text.replaceAll(RegExp(r'[^0-9]'), '')),
        'cost_currency': _currency,
        'official_url': _c['url']!.text,
      },
    });
    if (!mounted) return;
    if (r.error != null) {
      // l'annonce n'est pas créée : le fichier déposé ne doit pas rester orphelin
      await Backend.removeFile(MediaAccess.publicBucket, up.path);
      if (!mounted) return;
      setState(() => _busy = false);
      return gToast(context, Backend.userMessage('${r.error}'));
    }
    var saved = prize > 0 ? 'Annonce envoyée. Après sa validation par l’équipe, vous paierez la récompense dans « Mes annonces » et elle sera publiée.' : 'Annonce envoyée : elle sera visible après validation par l’équipe.';
    if (prize > 0) {
      final ps = await marcheCall('ann_prize_set', {'p_ann': '${r.data}', 'p_amount': prize});
      if (!mounted) return;
      if (ps.error != null) {
        await gAlert(context, 'Récompense non enregistrée', Backend.userMessage('${ps.error}'));
        if (!mounted) return;
        saved = 'Annonce envoyée sans récompense : elle sera relue par l’équipe.';
      }
    }
    setState(() => _busy = false);
    ref.invalidate(annPostedProvider);
    await gSaved(context, saved);
    if (mounted) context.pop();
  }

  Future<void> _choisir(bool video) async {
    final f = await annPickMedia(video);
    if (f != null && mounted) setState(() => _media = f);
  }

  Widget _visuel() => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Image ou vidéo (obligatoire)', style: mst(12.5, w: FontWeight.w700)),
          const SizedBox(height: 6),
          if (_media == null)
            Wrap(spacing: 8, runSpacing: 8, children: [
              OutlinedButton.icon(onPressed: () => _choisir(false), icon: const Icon(Icons.photo_outlined, size: 18), label: const Text('Ajouter une image')),
              OutlinedButton.icon(onPressed: () => _choisir(true), icon: const Icon(Icons.videocam_outlined, size: 18), label: const Text('Ajouter une vidéo')),
            ])
          else
            Row(children: [
              const Icon(Icons.check_circle, size: 18, color: kGreen),
              const SizedBox(width: 8),
              Expanded(child: Text(_media!.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: mst(13))),
              TextButton(onPressed: () => setState(() => _media = null), child: const Text('Retirer')),
            ]),
        ]),
      );

  InputDecoration _deco(String l, {String? hint}) => InputDecoration(labelText: l, hintText: hint, border: OutlineInputBorder(borderRadius: BorderRadius.circular(4)), filled: true, fillColor: Colors.white);

  Widget _f(String k, String label, {String? hint, int lines = 1}) => Padding(padding: const EdgeInsets.only(bottom: 10), child: TextField(controller: _c[k], maxLines: lines, decoration: _deco(label, hint: hint)));

  Widget _date(String label, DateTime? v, ValueChanged<DateTime> set) => Semantics(
        button: true,
        label: label,
        child: InkWell(
          onTap: () async {
            final d = await pickDate(context: context, initialDate: v ?? DateTime.now().add(const Duration(days: 14)), firstDate: DateTime.now().subtract(const Duration(days: 30)), lastDate: DateTime.now().add(const Duration(days: 1095)));
            if (d != null) setState(() => set(d));
          },
          child: InputDecorator(
            decoration: _deco(label).copyWith(contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10), floatingLabelBehavior: FloatingLabelBehavior.always),
            child: Text(v == null ? 'Choisir' : '${v.day}/${v.month}/${v.year}', maxLines: 1, style: mst(13, w: FontWeight.w600, c: v == null ? kGrey : kInk)),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final role = roleKey(ref.watch(authProvider).current);
    if (role == 'company') ref.watch(companyProvider);
    final company = _companyName();
    if (!_canPost(role)) {
      return MarchePage(maxWidth: 760, title: 'Publier une annonce', child: mNote('La publication d’annonces est réservée à l’équipe, aux départements et aux organisations.\nVotre compte ne peut pas publier.'));
    }
    return MarchePage(maxWidth: 760, 
      title: 'Publier une annonce',
      child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 90), children: [
        Text('Réservé à l’équipe, aux départements et aux organisations. L’annonce est relue avant d’être publiée.', style: mst(13, c: kGrey).copyWith(height: 1.5)),
        const SizedBox(height: 12),
        _f('title', 'Titre', hint: 'Bourse Canada, Hackathon…'),
        _visuel(),
        if (company.isNotEmpty)
          Padding(padding: const EdgeInsets.only(bottom: 10), child: InputDecorator(decoration: _deco('Organisateur').copyWith(helperText: 'Votre compte : l’annonce est publiée à ce nom.'), child: Text(company, style: mst(14, w: FontWeight.w700))))
        else ...[
          _f('organizer', 'Organisateur', hint: 'Université, organisation, ONG…'),
          MDropdown(label: 'Type d’organisateur', value: _orgKind, items: annOrganizers, onChanged: (v) => setState(() => _orgKind = v)),
          const SizedBox(height: 10),
        ],
        MDropdown(label: 'Type', value: _kind, items: {for (final e in annKinds.entries) if (e.key.isNotEmpty) e.key: e.value}, onChanged: _setKind),
        const SizedBox(height: 10),
        MDropdown(label: 'Domaine', value: _domain, items: {for (final e in annDomains.entries) if (e.key.isNotEmpty) e.key: e.value}, onChanged: (v) => setState(() => _domain = v)),
        const SizedBox(height: 10),
        MDropdown(label: 'Pays ou zone', value: _c['country']!.text, items: countryOrZoneItems, onChanged: (v) => setState(() => _c['country']!.text = v)),
        const SizedBox(height: 10),
        MDropdown(label: 'Lieu', value: _placeKind, items: {for (final e in oppModes.entries) if (e.key.isNotEmpty) e.key: e.value}, onChanged: (v) => setState(() => _placeKind = v)),
        const SizedBox(height: 10),
        _f('place', 'Ville ou plateforme (facultatif)'),
        _f('description', 'Description', lines: 5),
        _f('why', annIsBusiness(_kind) ? 'Pourquoi cette annonce, quel besoin elle vise' : 'Pourquoi ce concours existe, quel problème il résout', lines: 3),
        _f('conditions', 'Conditions d’éligibilité (une par ligne)', lines: 4),
        for (final (k, label, choices) in [('documents', 'Documents à fournir', annDocumentChoices(_kind)), ('steps', 'Étapes pour postuler', annStepChoices(_kind)), ('criteria', 'Critères de sélection', annCriteriaChoices(_kind))])
          MultiPickField(label: label, options: choices, value: _c[k]!.text, emptyText: 'Aucun choix', onChanged: (v) => setState(() => _c[k]!.text = v)),
        LayoutBuilder(builder: (_, box) {
          final parLigne = box.maxWidth >= 560 ? 4 : 2;
          final largeur = (box.maxWidth - 8 * (parLigne - 1)) / parLigne;
          return Wrap(spacing: 8, runSpacing: 10, children: [
            for (final champ in [
              _date('Ouverture', _opens, (d) => _opens = d),
              _date('Date limite', _deadline, (d) => _deadline = d),
              _date('Résultats', _results, (d) => _results = d),
              _date('Début', _start, (d) => _start = d),
            ])
              SizedBox(width: largeur, child: champ),
          ]);
        }),
        const SizedBox(height: 12),
        if (_kind == 'funding') ...[
          _f('reward', 'Montant ou soutien recherché', hint: '2 000 000 FCFA, matériel, mentorat…'),
          Padding(padding: const EdgeInsets.only(bottom: 10), child: Text('Aucune somme ne transite par Boutik-École : les conditions se négocient entre les parties.', style: mst(12, c: kGrey))),
        ] else if (!annIsBusiness(_kind))
          _f('reward', 'Gain ou récompense', hint: 'Bourse complète, voyage, stage…'),
        if (annAllowsPrize(_kind)) Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: TextField(controller: _c['prize'], keyboardType: TextInputType.number, inputFormatters: [FilteringTextInputFormatter.digitsOnly], decoration: _deco('Récompense en argent (FCFA, facultatif)', hint: '100000').copyWith(helperText: 'Payée après la validation de l’annonce par l’équipe ; la somme est gardée jusqu’à l’attribution au gagnant.', helperMaxLines: 2)),
        ),
        if (!annIsBusiness(_kind)) ...[
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          childrenPadding: const EdgeInsets.only(top: 6),
          title: Text('Limiter par niveau ou par âge (facultatif)', style: mst(13.5)),
          children: [_f('level', 'Niveau'), _f('age', 'Âge')],
        ),
        MultiPickField(label: 'Filières concernées', options: studyFields, value: _c['department']!.text, emptyText: 'Toutes les filières', onChanged: (v) => setState(() => _c['department']!.text = v)),
        MultiPickField(label: 'Pays éligibles', options: africanCountries, value: _c['eligCountry']!.text, emptyText: 'Tous les pays', onChanged: (v) => setState(() => _c['eligCountry']!.text = v)),
        SwitchListTile(contentPadding: EdgeInsets.zero, title: Text('Réservé aux étudiants de l’IUT', style: mst(13.5)), value: _iut, onChanged: (v) => setState(() => _iut = v)),
        SwitchListTile(contentPadding: EdgeInsets.zero, title: Text('Participation gratuite', style: mst(13.5)), subtitle: Text('Désactivez si les participants doivent payer des frais d’inscription.', style: mst(12, c: kGrey)), value: _free, onChanged: (v) => setState(() => _free = v)),
        if (!_free) ...[
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(flex: 3, child: Padding(padding: const EdgeInsets.only(bottom: 10), child: TextField(controller: _c['cost'], keyboardType: TextInputType.number, inputFormatters: [FilteringTextInputFormatter.digitsOnly], decoration: _deco('Montant', hint: '5000')))),
            const SizedBox(width: 8),
            Expanded(flex: 2, child: MDropdown(label: 'Devise', value: _currency, items: currencyItems, onChanged: (v) => setState(() => _currency = v))),
          ]),
          const SizedBox(height: 10),
        ],
        ],
        _f('url', 'Lien officiel', hint: 'https://…'),
        mButton(_busy ? 'Envoi…' : 'Envoyer pour validation', _busy ? null : _send, width: double.infinity),
      ]),
    );
  }
}

const _historyLabels = {'submitted': 'Envoyée', 'approved': 'Validée, paiement attendu', 'published': 'Publiée', 'rejected': 'Refusée', 'changes': 'Corrections demandées', 'resubmitted': 'Renvoyée', 'closed': 'Clôturée'};

/// Historique des décisions d'une annonce.
Future<void> _showHistory(BuildContext context, String id) async {
  final r = await marcheCall('ann_history', {'p_id': id});
  if (!context.mounted) return;
  if (r.error != null || r.data is! List) return gToast(context, r.error == 'missing' ? 'L’historique n’est pas encore installé sur le serveur.' : Backend.userMessage('${r.error ?? 'illisible'}'));
  String day(Object? iso) {
    final d = DateTime.tryParse('$iso')?.toLocal();
    return d == null ? '' : '${d.day}/${d.month}/${d.year}';
  }
  final rows = r.data as List;
  await gAlert(context, 'Historique', rows.isEmpty
      ? 'Aucune décision enregistrée.'
      : [
          for (final x in rows.cast<Map>())
            '${day(x['at'])} · ${_historyLabels['${x['action']}'] ?? x['action']}${x['by'] == null ? '' : ' par ${x['by']}'}${'${x['note'] ?? ''}'.isEmpty ? '' : '\n${x['note']}'}',
        ].join('\n\n'));
}

/// Corrections demandées par l'équipe : les champs principaux, et le visuel si besoin.
class _FixDialog extends StatefulWidget {
  const _FixDialog({required this.a});
  final Map<String, dynamic> a;

  @override
  State<_FixDialog> createState() => _FixDialogState();
}

class _FixDialogState extends State<_FixDialog> {
  late final Map<String, TextEditingController> c = {for (final k in ['title', 'description', 'deadline', 'official_url']) k: TextEditingController()};
  bool loading = true, busy = false;
  String? error;
  PlatformFile? media;
  bool video = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final r = await marcheCall('ann_detail', {'p_id': widget.a['id']});
    if (!mounted) return;
    final d = r.data is Map ? Map<String, dynamic>.from(r.data as Map) : widget.a;
    setState(() {
      loading = false;
      for (final e in c.entries) {
        final v = '${d[e.key] ?? ''}';
        e.value.text = e.key == 'deadline' && v.length >= 10 ? v.substring(0, 10) : v;
      }
    });
  }

  @override
  void dispose() {
    for (final x in c.values) {
      x.dispose();
    }
    super.dispose();
  }

  Future<void> _pick(bool isVideo) async {
    final f = await annPickMedia(isVideo);
    if (f != null && mounted) {
      setState(() {
        media = f;
        video = isVideo;
      });
    }
  }

  Future<void> _send() async {
    if (c['title']!.text.trim().length < 3) return setState(() => error = 'Indiquez le titre.');
    if (!c['official_url']!.text.trim().startsWith('http')) return setState(() => error = 'Le lien officiel commence par http.');
    setState(() {
      busy = true;
      error = null;
    });
    ({String path, String kind})? up;
    if (media != null) {
      final u = await uploadPostMedia(context, media!);
      if (!mounted) return;
      if (u == null) return setState(() => busy = false);
      up = (path: u.path, kind: u.kind);
    }
    final r = await marcheCall('ann_resubmit', {
      'p_id': widget.a['id'],
      'p': {for (final e in c.entries) e.key: e.value.text.trim()},
      if (up != null) 'p_path': up.path,
      if (up != null) 'p_kind': up.kind,
    });
    if (!mounted) return;
    if (r.error != null) {
      return setState(() {
        busy = false;
        error = Backend.userMessage('${r.error}');
      });
    }
    gToast(context, 'Annonce renvoyée à l’équipe.');
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text('Corriger l’annonce', style: mst(16, w: FontWeight.w800)),
        content: SizedBox(
          width: 460,
          child: loading
              ? const SizedBox(height: 80, child: Center(child: CircularProgressIndicator()))
              : SingleChildScrollView(
                  child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                    if ('${widget.a['review_note'] ?? ''}'.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 10), child: Text('Demandé : ${widget.a['review_note']}', style: mst(13, w: FontWeight.w700))),
                    TextField(key: const Key('fix-title'), controller: c['title'], maxLength: 140, decoration: const InputDecoration(labelText: 'Titre', border: OutlineInputBorder(), isDense: true)),
                    TextField(key: const Key('fix-description'), controller: c['description'], minLines: 3, maxLines: 8, maxLength: 4000, decoration: const InputDecoration(labelText: 'Description', border: OutlineInputBorder(), isDense: true)),
                    TextField(key: const Key('fix-deadline'), controller: c['deadline'], readOnly: true, onTap: () => pickDateInto(context, c['deadline']!), decoration: const InputDecoration(labelText: 'Date limite', border: OutlineInputBorder(), isDense: true)),
                    const SizedBox(height: 10),
                    TextField(key: const Key('fix-url'), controller: c['official_url'], decoration: const InputDecoration(labelText: 'Lien officiel', border: OutlineInputBorder(), isDense: true)),
                    const SizedBox(height: 8),
                    Wrap(spacing: 8, children: [
                      TextButton.icon(onPressed: () => _pick(false), icon: const Icon(Icons.image_outlined, size: 18), label: const Text('Changer l’image')),
                      TextButton.icon(onPressed: () => _pick(true), icon: const Icon(Icons.videocam_outlined, size: 18), label: const Text('Changer la vidéo')),
                    ]),
                    if (media != null) Text('Nouveau fichier : ${media!.name}${video ? ' (vidéo)' : ''}', style: mst(12.5, c: kGrey)),
                    if (error != null) Text(error!, style: mst(12.5, c: kRed)),
                  ]),
                ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: Text('Annuler', style: mst(13.5, w: FontWeight.w700))),
          TextButton(key: const Key('fix-send'), onPressed: busy || loading ? null : _send, child: Text('Renvoyer', style: mst(13.5, w: FontWeight.w700))),
        ],
      );
}
