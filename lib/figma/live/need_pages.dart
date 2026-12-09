import 'dart:async';

import 'form_options.dart' show pickDate;
import 'package:flutter/material.dart' hide Text;
import '../i18n.dart' show Text;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;

import '../gen.dart' show gToast;
import '../nav.dart' show gOpen;
import 'auth.dart';
import '../gdata.dart' show gNetImage;
import 'backend.dart';
import 'company_screens.dart' show companyContextProvider, companyProvider;
import 'docs_prestataire.dart' show downloadMissionInvoice;
import 'entreprise.dart' show dateCourte, daysLabel, invalidateCompanyData, openedProposalProvider, parseDate, proposalStatus;
import 'lists.dart';
import 'lots.dart' show askNeedAuthor, closeNeedMission, declareNeedPayment, decideNeedMilestone, decideNeedProposal, formDialog, payStatusLabel;
import 'missions.dart' show missionProvider;
import 'need_media.dart';
import 'share.dart' show openUrl;
import 'store.dart' show fcfa;
import 'talent_pages.dart' show SkillCatalog;
import 'tp_ui.dart';

/// Besoins et missions (écran 90) : publication d'un besoin SANS valeur d'exemple, liste « Mes besoins » (consulter, modifier un brouillon
/// ou un besoin publié, suivre l'état). Les propositions des talents et les jalons suivent les écrans 192 à 201.

const needStatusLabels = {
  'draft': 'Brouillon',
  'published': 'Publié',
  'assigned': 'Attribué',
  'in_progress': 'En cours',
  'delivered': 'Livré',
  'closed': 'Clôturé',
  'completed': 'Terminé',
  'cancelled': 'Annulé',
  'expired': 'Échéance dépassée',
};

/// État lisible d'un besoin, motif d'archivage compris (échéance, retrait, objectif atteint…).
String needStateLabel(Map<String, dynamic> m) {
  final s = '${m['status']}', why = '${m['archive_reason'] ?? ''}';
  if (s == 'expired') return 'Échéance dépassée · archivé';
  if (s == 'cancelled') return why == 'deleted' ? 'Supprimé · archivé' : 'Retiré · archivé';
  if (s == 'completed') return why == 'goal_reached' ? 'Objectif atteint' : 'Clôturé par son auteur';
  if (s == 'closed') return 'Mission clôturée';
  return needStatusLabels[s] ?? s;
}

/// Besoin sorti du circuit actif : consultable dans l'onglet « Archivés », jamais supprimé.
bool needIsArchived(Map<String, dynamic> m) => const {'expired', 'cancelled', 'completed', 'closed'}.contains('${m['status']}');

/// Bouton rond d'au moins 48 dp de toucher (le rond de la maquette fait 44).
Widget _bigRound(IconData icon, String label, VoidCallback onTap) => SizedBox(width: 48, height: 48, child: Center(child: TpRound(icon: icon, label: label, onTap: onTap)));

/// Ce que le compte peut publier MAINTENANT (vérification de la fiche, forfait, quotas) : lu AVANT la saisie ; à défaut de réponse du serveur,
/// contrôle local de l'état de la fiche entreprise.
class _PublishInfo {
  const _PublishInfo({this.canPublish = true, this.canDraft = true, this.message = '', this.quota = ''});
  final bool canPublish, canDraft;
  final String message, quota;
}

Future<_PublishInfo> _loadPublishInfo(WidgetRef ref) async {
  final ctx = ref.read(companyContextProvider);
  final r = await Backend.rpc('company_publish_status', {'p_owner': ?ctx});
  if (r.error == null && r.data is Map) {
    final d = Map<String, dynamic>.from(r.data as Map);
    final can = d['can'] is Map ? Map<String, dynamic>.from(d['can'] as Map) : const <String, dynamic>{};
    final reasons = d['reasons'] is Map ? Map<String, dynamic>.from(d['reasons'] as Map) : const <String, dynamic>{};
    final needs = d['needs'] is Map ? Map<String, dynamic>.from(d['needs'] as Map) : const <String, dynamic>{};
    final canNeed = can['need'] != false, canDraft = can['draft'] != false;
    final max = needs['max'];
    return _PublishInfo(
      canPublish: canNeed,
      canDraft: canDraft,
      message: canNeed ? '' : '${reasons['need'] ?? 'Vous ne pouvez pas publier de besoin pour le moment.'}',
      quota: max == null ? '' : 'Besoins publiés : ${needs['used'] ?? 0} sur $max.',
    );
  }
  // Contrôle local : une organisation dont la fiche n'est pas approuvée ne publie pas.
  final role = ref.read(authProvider).current?.role;
  if (role == 2) {
    try {
      final c = await ref.read(companyProvider.future);
      if (c == null) return const _PublishInfo(canPublish: false, message: 'Renseignez et faites vérifier la fiche de votre organisation avant de publier un besoin (menu Espace organisation › Fiche de l’organisation).');
      if ('${c['status']}' != 'approved') return const _PublishInfo(canPublish: false, message: 'La fiche de votre organisation n’est pas encore vérifiée : vous pouvez enregistrer des brouillons, la publication s’ouvre après la vérification.');
    } catch (_) {}
  }
  return const _PublishInfo();
}

class NeedFormPage extends ConsumerStatefulWidget {
  const NeedFormPage({super.key, this.existing, this.depuisListe = false});

  /// Ouvert depuis « Mes besoins » : on y revient. Sinon, après l'enregistrement on l'ouvre, pour montrer le besoin.
  final bool depuisListe;
  final Map<String, dynamic>? existing;
  @override
  ConsumerState<NeedFormPage> createState() => _NeedFormPageState();
}

class _NeedFormPageState extends ConsumerState<NeedFormPage> {
  final title = TextEditingController(), desc = TextEditingController(), bmin = TextEditingController(), bmax = TextEditingController(), target = TextEditingController();
  String category = '', filiere = '', deadline = '';
  DateTime? deadlineDate;
  List<String> domains = const [];

  static const _autresCategories = [
    'Développement web et mobile', 'Design graphique', 'Photo et vidéo', 'Communication et réseaux sociaux', 'Marketing et vente', 'Rédaction et traduction', 'Comptabilité et gestion', 'Saisie et administration',
    'Réseaux et informatique', 'Électricité et électronique', 'Mécanique et maintenance', 'Génie civil et bâtiment', 'Froid et climatisation', 'Agroalimentaire', 'Santé et biomédical', 'Environnement et énergie',
    'Logistique et transport', 'Événementiel', 'Formation et soutien scolaire', 'Artisanat et mode', 'Restauration', 'Stage ou alternance',
  ];
  List<String> get _categories => [...domains, ..._autresCategories.where((c) => !domains.contains(c))];
  bool busy = false, dirty = false, done = false;
  _PublishInfo info = const _PublishInfo();
  String _initial = '';
  // Besoin déjà enregistré pendant cette saisie : un second enregistrement le met à jour au lieu d'en créer un autre.
  String? savedId;
  final pending = <PendingNeedMedia>[];
  List<Map<String, dynamic>> media = [];

  String? get needId => savedId ?? (widget.existing?['id'] == null ? null : '${widget.existing!['id']}');
  bool get editable => widget.existing == null || const ['draft', 'published'].contains('${widget.existing!['status']}');
  bool get wasPublished => '${widget.existing?['status']}' == 'published';
  String _snapshot() => [title.text, desc.text, bmin.text, bmax.text, category, filiere, target.text, deadline, pending.length, media.length].join('\u0001');

  void _touch() {
    final d = _snapshot() != _initial;
    if (d != dirty && mounted) setState(() => dirty = d);
  }

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    if (e != null) {
      title.text = '${e['title']}';
      final d = '${e['description'] ?? ''}';
      final m = RegExp(r'\n?Catégorie : (.*)$').firstMatch(d);
      category = '${e['category'] ?? ''}'.trim();
      if (category.isEmpty && m != null) category = m.group(1)!.trim();
      filiere = '${e['filiere'] ?? ''}'.trim();
      final t = (e['target_count'] as num?)?.toInt() ?? 1;
      if (t > 1) target.text = '$t';
      desc.text = d.replaceAll(RegExp(r'\n?Catégorie : .*$'), '').trim();
      if (e['budget_min'] != null) bmin.text = '${e['budget_min']}';
      if (e['budget_max'] != null) bmax.text = '${e['budget_max']}';
      deadline = '${e['deadline'] ?? ''}';
      deadlineDate = parseDate(deadline);
      if (deadlineDate != null) deadline = _fmt(deadlineDate!);
      media = [for (final x in (e['media'] as List? ?? const [])) if (x is Map) Map<String, dynamic>.from(x)];
    }
    _initial = _snapshot();
    for (final c in [title, desc, bmin, bmax, target]) {
      c.addListener(_touch);
    }
    SkillCatalog.load().then((c) {
      if (mounted) setState(() => domains = c.domains);
    });
    Future.microtask(() async {
      final i = await _loadPublishInfo(ref);
      if (mounted) setState(() => info = i);
    });
  }

  @override
  void dispose() {
    for (final c in [title, desc, bmin, bmax, target]) {
      c.dispose();
    }
    super.dispose();
  }

  static String _fmt(DateTime d) => '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    var initial = deadlineDate ?? now.add(const Duration(days: 14));
    if (initial.isBefore(today)) initial = today;
    final d = await pickDate(context: context, initialDate: initial, firstDate: today, lastDate: now.add(const Duration(days: 730)));
    if (d == null || !mounted) return;
    setState(() {
      deadlineDate = d;
      deadline = _fmt(d);
    });
    _touch();
  }

  Future<bool> _confirm(String titleText, String text, String yes) async {
    final v = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        title: Text(titleText, style: tpSt(16, w: FontWeight.w700)),
        content: Text(text, style: tpSt(13, c: tpGrey, h: 1.5)),
        actions: [
          TextButton(style: TextButton.styleFrom(minimumSize: const Size(48, 48)), onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
          FilledButton(style: FilledButton.styleFrom(minimumSize: const Size(48, 48)), onPressed: () => Navigator.pop(ctx, true), child: Text(yes)),
        ],
      ),
    );
    return v == true;
  }

  Future<void> _save({required bool publish}) async {
    if (title.text.trim().length < 3) return gToast(context, 'Donnez un titre à votre besoin (3 caractères minimum).');
    if (publish && desc.text.trim().length < 20) return gToast(context, 'Pour publier, décrivez le besoin en 20 caractères minimum.');
    final lo = int.tryParse(bmin.text.trim()), hi = int.tryParse(bmax.text.trim());
    if (publish && '${widget.existing?['status']}' != 'published' && lo == null && hi == null) return gToast(context, 'Indiquez un budget estimé (minimum ou maximum, en FCFA) pour publier.');
    if (lo != null && hi != null && hi < lo) return gToast(context, 'Le budget maximum doit être supérieur au minimum.');
    bool visuel(Object? k) => k == 'image' || k == 'video';
    if (publish && '${widget.existing?['status']}' != 'published' && !pending.any((p) => visuel(p.kind)) && !media.any((m) => visuel(m['kind']))) {
      return gToast(context, 'Ajoutez au moins une image ou une vidéo pour publier (le brouillon, lui, reste possible sans).');
    }
    if (deadline.isNotEmpty) {
      final d = deadlineDate ?? parseDate(deadline);
      final now = DateTime.now();
      if (d == null) return gToast(context, 'Date limite invalide : choisissez-la dans le calendrier.');
      if (d.isBefore(DateTime(now.year, now.month, now.day))) return gToast(context, 'La date limite est déjà passée : choisissez une date à venir.');
    }
    if (publish && !info.canPublish) return gToast(context, info.message.isEmpty ? 'Vous ne pouvez pas publier de besoin pour le moment.' : info.message);
    if (!publish && !info.canDraft) return gToast(context, 'Vous avez atteint le nombre maximum de brouillons : supprimez-en un avant d’en enregistrer un autre.');
    if (!publish && wasPublished) {
      final ok = await _confirm('Repasser ce besoin en brouillon ?', 'Il n’est plus visible des talents. Les propositions déjà reçues restent enregistrées, mais leurs auteurs sont prévenus que le besoin est retiré. Vous pourrez le republier plus tard.', 'Repasser en brouillon');
      if (!ok || !mounted) return;
    }
    final tgt = target.text.trim().isEmpty ? 1 : int.tryParse(target.text.trim());
    if (tgt == null || tgt < 1 || tgt > 10000) return gToast(context, 'Le nombre de personnes recherchées doit être compris entre 1 et 10 000.');
    if (!await requireLogin(context, ref, 'publier un besoin') || !mounted) return;
    final ctx = ref.read(companyContextProvider);
    setState(() => busy = true);
    // Publication avec des fichiers à envoyer : d'abord en brouillon, puis les fichiers, puis la publication. Un envoi raté ne laisse
    // ainsi jamais un besoin en ligne sans son image ou sa vidéo.
    final deuxTemps = publish && !wasPublished && pending.isNotEmpty;
    final dejaLa = media.any((m) => visuel(m['kind']));
    var visuelEnvoye = false;
    Map<String, dynamic> fiche(String? id, bool enLigne) => {
          'p_id': id, 'p_title': title.text.trim(),
          'p_description': desc.text.trim(),
          'p_budget_min': lo, 'p_budget_max': hi, 'p_deadline': deadline, 'p_publish': enLigne, 'p_kind': 'besoin',
          if (!publish && wasPublished) 'p_unpublish': true,
          'p_owner': ?ctx,
        };
    final r = await Backend.rpc('save_mission', fiche(needId, publish && !deuxTemps));
    if (!mounted) return;
    if (r.error != null) {
      setState(() => busy = false);
      return gToast(context, Backend.userMessage(r.error!));
    }
    final raw = '${r.data ?? ''}';
    final id = RegExp(r'^[0-9a-fA-F-]{36}$').hasMatch(raw) ? raw : needId;
    savedId = id;
    final problems = <String>[];
    final hadDetails = (widget.existing?['category'] ?? '') != category || (widget.existing?['filiere'] ?? '') != filiere || ((widget.existing?['target_count'] as num?)?.toInt() ?? 1) != tgt;
    if (id != null && (category.isNotEmpty || filiere.isNotEmpty || tgt != 1 || hadDetails)) {
      final d = await Backend.rpc('need_set_details', {'p_mission': id, 'p_category': category, 'p_filiere': filiere, 'p_target': tgt});
      if (d.error != null) problems.add('catégorie, filière ou objectif non enregistrés (${Backend.userMessage(d.error!)})');
    }
    if (id != null) {
      for (final m in List<PendingNeedMedia>.of(pending)) {
        final err = await sendNeedMedia(id, m);
        if (err == null) {
          if (visuel(m.kind)) visuelEnvoye = true;
          pending.remove(m);
        } else {
          problems.add('« ${m.name} » non envoyé (${Backend.userMessage(err)})');
        }
      }
    }
    var enLigne = publish && !deuxTemps;
    if (deuxTemps && id != null && (visuelEnvoye || dejaLa)) {
      final pub = await Backend.rpc('save_mission', fiche(id, true));
      if (pub.error == null) {
        enLigne = true;
      } else {
        problems.add('la publication a été refusée (${Backend.userMessage(pub.error!)})');
      }
    } else if (deuxTemps) {
      problems.add('aucune image ni vidéo n’est arrivée : le besoin reste en brouillon');
    }
    if (!mounted) return;
    setState(() => busy = false);
    invalidateCompanyData(context);
    final base = enLigne ? 'Besoin publié : les talents peuvent vous faire des propositions.' : (wasPublished ? 'Besoin repassé en brouillon : il n’est plus visible des talents.' : 'Brouillon enregistré.');
    if (problems.isNotEmpty) {
      // Le besoin est enregistré : la personne reste sur la page pour corriger puis réessayer (sans doublon).
      _initial = _snapshot();
      gToast(context, '$base Mais ${problems.join(' ; ')}. Corrigez puis enregistrez de nouveau.');
      return;
    }
    gToast(context, base);
    done = true;
    if (widget.depuisListe) return Navigator.of(context).pop(true);
    final router = GoRouter.maybeOf(context);
    final nav = Navigator.of(context);
    if (nav.canPop()) {
      nav.pop(true);
      router?.push('/mes-besoins');
    } else {
      router?.go('/mes-besoins');
    }
  }

  Future<void> _addMedia(String kind) async {
    final total = pending.length + media.length;
    if (total >= needMediaTotalCap) return gToast(context, 'Douze médias au plus par besoin.');
    final sameKind = pending.where((p) => p.kind == kind).length + media.where((x) => '${x['kind']}' == kind).length;
    if (sameKind >= (needMediaCaps[kind] ?? 5)) return gToast(context, 'Limite atteinte pour ce type de média (${needMediaCaps[kind]} au plus).');
    if (kind == 'link') {
      final v = await formDialog(context, 'Ajouter un lien', [('Adresse (https://…)', '')], intro: 'Prototype, dépôt de code, maquette, dossier partagé…', submit: 'Ajouter');
      if (v == null || !mounted) return;
      final u = v.first.trim();
      if (!tpValidUrl(u) || !u.toLowerCase().startsWith('https://')) return gToast(context, 'Lien invalide : indiquez une adresse complète commençant par https://');
      setState(() => pending.add(PendingNeedMedia.link(u)));
    } else {
      final m = await pickNeedMedia(context, kind);
      if (m == null || !mounted) return;
      setState(() => pending.add(m));
    }
    _touch();
  }

  Future<void> _removeSaved(Map<String, dynamic> m) async {
    if (!await _confirm('Retirer ce média ?', 'Il n’apparaîtra plus sur le besoin.', 'Retirer') || !mounted) return;
    final r = await Backend.rpc('need_media_remove', {'p_id': m['id']});
    if (!mounted) return;
    if (r.error != null) return gToast(context, Backend.userMessage(r.error!));
    setState(() => media.removeWhere((x) => x['id'] == m['id']));
    invalidateCompanyData(context);
    gToast(context, 'Média retiré.');
  }

  Widget _mediaSection() {
    final tip = suggestedNeedMedia(category, filiere);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      tpSection('Images, vidéos et slides', hint: 'Une image ou une vidéo est obligatoire pour publier. ${tip.hint}'),
      for (final m in media)
        NeedMediaTile(kind: '${m['kind']}', title: '${m['name']}'.isEmpty ? '${m['path']}' : '${m['name']}', subtitle: needMediaLabels['${m['kind']}'] ?? '', onOpen: () => openNeedMedia(context, m), onRemove: editable ? () => _removeSaved(m) : null),
      for (final p in pending)
        NeedMediaTile(kind: p.kind, title: p.name, subtitle: '${needMediaLabels[p.kind]} · sera envoyé à l’enregistrement', onRemove: () {
          setState(() => pending.remove(p));
          _touch();
        }),
      const SizedBox(height: 6),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final k in tip.kinds)
          _MediaButton(label: k == 'link' ? 'Ajouter un lien' : 'Ajouter : ${needMediaLabels[k]!.toLowerCase()}', icon: needMediaIcons[k]!, onTap: () => _addMedia(k), suggested: k == tip.kinds.first),
      ]),
    ]);
  }

  Future<void> _confirmLeave() async {
    final leave = await _confirm('Quitter sans enregistrer ?', 'Ce que vous avez saisi pour ce besoin sera perdu.', 'Quitter');
    if (leave && mounted) {
      done = true;
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !dirty || done,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmLeave();
      },
      child: TpPage(
        title: widget.existing == null ? 'Publier un besoin' : 'Modifier le besoin',
        actions: [_bigRound(Icons.list_alt_rounded, 'Mes besoins', () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const MyNeedsPage())))],
        bottom: editable
            ? Row(children: [
                Expanded(child: TpButton(wasPublished ? 'Repasser en brouillon' : 'Brouillon', busy ? null : () => _save(publish: false), dark: false)),
                const SizedBox(width: 10),
                Expanded(child: TpButton(wasPublished ? 'Enregistrer' : 'Publier', busy || !info.canPublish ? null : () => _save(publish: true), busy: busy)),
              ])
            : Text('Ce besoin est ${needStatusLabels['${widget.existing!['status']}']?.toLowerCase() ?? 'en cours'} : il ne peut plus être modifié ici.', textAlign: TextAlign.center, style: tpSt(13, c: tpGrey)),
        children: [
          if (!info.canPublish && info.message.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: const Color(0xFFFFF4E0), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFF3C77B))),
              child: Text(info.message, style: tpSt(12.5, c: const Color(0xFF8F5400), h: 1.45)),
            )
          else if (info.quota.isNotEmpty)
            tpNote(info.quota),
          TpField('Titre du besoin', title, required: true, maxLength: 120),
          TpSelect('Filière concernée', filiere.isEmpty ? 'Aucune filière précise' : (iutFilieres.contains(filiere) ? '${iutMentionOf(filiere)} · $filiere' : filiere), ['Aucune filière précise', ...iutFilieresLabelled()], (v) {
            setState(() => filiere = v == 'Aucune filière précise' ? '' : iutFiliereFromLabel(v));
            _touch();
          }, customLabel: 'Autre filière (saisir)'),
          TpSelect('Catégorie', category, filiere.isNotEmpty && portfolioCategoriesByField.containsKey(filiere) ? [...portfolioCategoriesByField[filiere]!, ..._categories.where((d) => !portfolioCategoriesByField[filiere]!.contains(d))] : _categories, (v) {
            setState(() => category = v);
            _touch();
          }, customLabel: 'Autre catégorie (saisir)'),
          if (filiere.isNotEmpty && iutMentionOf(filiere).isNotEmpty) tpNote('Mention ${iutMentionOf(filiere)} · les catégories proposées sont celles de la filière.'),
          TpField('Description (contexte, objectifs, contraintes)', desc, lines: 5, maxLength: 4000),
          TpField('Nombre de personnes recherchées (vide : une seule)', target, keyboard: TextInputType.number, maxLength: 5, formatters: [FilteringTextInputFormatter.digitsOnly]),
          tpNote('Au-delà d’une personne, le besoin est collectif : chaque personne retenue fait avancer le compteur « déjà atteints » (visible en temps réel dans Mes besoins) et le besoin se termine à l’objectif, sans jalon ni accord financier.'),
          _mediaSection(),
          tpSection('Budget estimé (FCFA) · obligatoire pour publier'),
          Row(children: [
            Expanded(child: TpField('Minimum', bmin, keyboard: TextInputType.number, maxLength: 10, formatters: [FilteringTextInputFormatter.digitsOnly])),
            const SizedBox(width: 10),
            Expanded(child: TpField('Maximum', bmax, keyboard: TextInputType.number, maxLength: 10, formatters: [FilteringTextInputFormatter.digitsOnly])),
          ]),
          const Text(''),
          Text('Date limite', style: tpSt(12.5, w: FontWeight.w600)),
          const SizedBox(height: 6),
          Row(children: [
            Expanded(child: TpButton(deadline.isEmpty ? 'Choisir une date' : deadline, _pickDate, dark: false, icon: Icons.event_rounded)),
            if (deadline.isNotEmpty) ...[
              const SizedBox(width: 8),
              _bigRound(Icons.close_rounded, 'Retirer la date', () {
                setState(() {
                  deadline = '';
                  deadlineDate = null;
                });
                _touch();
              }),
            ],
          ]),
          tpNote('Le cahier des charges peut aussi être transmis dans la messagerie du besoin une fois publié.'),
        ],
      ),
    );
  }
}

class _MediaButton extends StatelessWidget {
  const _MediaButton({required this.label, required this.icon, required this.onTap, this.suggested = false});
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool suggested;
  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        onTap: onTap,
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(color: suggested ? const Color(0xFFEFEBFA) : const Color(0xCCFFFFFF), borderRadius: BorderRadius.circular(100), border: Border.all(color: suggested ? tpViolet : tpLine)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: 18, color: tpViolet), const SizedBox(width: 8), Flexible(child: Text(label, style: tpSt(13, w: FontWeight.w600)))]),
            ),
          ),
        ),
      );
}

/// Compteur d'objectif : « x déjà atteints sur N » avec barre de progression (besoin collectif) ou état de l'unique place.
class NeedGoalCounter extends StatelessWidget {
  const NeedGoalCounter({super.key, required this.reached, required this.target, this.pending = 0, this.live = false});
  final int reached, target, pending;
  final bool live;
  @override
  Widget build(BuildContext context) {
    final text = target > 1
        ? '$reached déjà atteint${reached > 1 ? 's' : ''} sur $target personnes'
        : (reached > 0 ? 'Personne retenue' : 'Objectif : 1 personne');
    return Semantics(
      label: '$text${pending > 0 ? ', $pending proposition${pending > 1 ? 's' : ''} en attente' : ''}',
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.groups_2_outlined, size: 18, color: tpViolet),
          const SizedBox(width: 6),
          Expanded(child: Text(text, style: tpSt(13, w: FontWeight.w700))),
          if (live) Text('en direct', style: tpSt(11, c: tpGreen, w: FontWeight.w600)),
        ]),
        if (target > 1)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: ClipRRect(borderRadius: BorderRadius.circular(6), child: LinearProgressIndicator(value: (reached / target).clamp(0, 1).toDouble(), minHeight: 8, backgroundColor: tpLine, color: tpViolet)),
          ),
        if (pending > 0) Padding(padding: const EdgeInsets.only(top: 4), child: Text('$pending proposition${pending > 1 ? 's' : ''} en attente', style: tpSt(12, c: tpGrey))),
      ]),
    );
  }
}

class MyNeedsPage extends ConsumerStatefulWidget {
  const MyNeedsPage({super.key});
  @override
  ConsumerState<MyNeedsPage> createState() => _MyNeedsPageState();
}

class _MyNeedsPageState extends ConsumerState<MyNeedsPage> {
  List<Map<String, dynamic>>? items;
  bool canDecide = true, archivedTab = false, busy = false;
  String? error;
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    _load();
    // Le compteur « déjà atteints » se met à jour tout seul tant que la page est ouverte.
    _poll = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted && !busy) _load(silent: true);
    });
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _load({bool silent = false}) async {
    if (Backend.userId == null) return setState(() => items = const []);
    final ctx = ref.read(companyContextProvider);
    final r = await Backend.rpc('needs_overview', {'p_owner': ?ctx});
    if (!mounted) return;
    if (r.error != null) {
      if (silent && items != null) return;
      return setState(() {
        error = r.error;
        items ??= const [];
      });
    }
    final d = r.data is Map ? Map<String, dynamic>.from(r.data as Map) : const <String, dynamic>{};
    setState(() {
      items = [for (final x in (d['needs'] as List? ?? const [])) if (x is Map) Map<String, dynamic>.from(x)];
      canDecide = d['can_decide'] != false;
      error = null;
    });
  }

  Future<void> _open([Map<String, dynamic>? m]) async {
    final ok = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => NeedFormPage(existing: m, depuisListe: true)));
    if (ok == true) _load();
  }

  Future<bool> _confirm(String titleText, String text, String yes, {bool danger = false}) async {
    final v = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        title: Text(titleText, style: tpSt(16, w: FontWeight.w700)),
        content: Text(text, style: tpSt(13, c: tpGrey, h: 1.5)),
        actions: [
          TextButton(style: TextButton.styleFrom(minimumSize: const Size(48, 48)), onPressed: () => Navigator.pop(ctx, false), child: const Text('Garder')),
          FilledButton(style: FilledButton.styleFrom(minimumSize: const Size(48, 48), backgroundColor: danger ? tpRed : null), onPressed: () => Navigator.pop(ctx, true), child: Text(yes)),
        ],
      ),
    );
    return v == true;
  }

  Future<void> _call(String fn, Map<String, dynamic> params, String ok) async {
    setState(() => busy = true);
    final r = await Backend.rpc(fn, params);
    if (!mounted) return;
    setState(() => busy = false);
    if (r.error != null) return gToast(context, Backend.userMessage(r.error!));
    invalidateCompanyData(context);
    ref.read(missionProvider.notifier).refresh();
    gToast(context, ok);
    _load();
  }

  /// Suppression définitive : proposée seulement quand aucune proposition n'a été reçue (le serveur le revérifie).
  Future<void> _delete(Map<String, dynamic> m) async {
    final ok = await _confirm('Supprimer définitivement ?', '« ${m['title'] ?? m['number']} » et ses fichiers sont effacés. Cette action est irréversible.', 'Supprimer', danger: true);
    if (!ok || !mounted) return;
    setState(() => busy = true);
    final r = await Backend.rpc('need_delete', {'p_id': m['id']});
    if (!mounted) return;
    setState(() => busy = false);
    if (r.error != null) return gToast(context, Backend.userMessage(r.error!));
    final paths = [for (final p in (r.data is List ? r.data as List : const [])) '$p'];
    if (paths.isNotEmpty) {
      try {
        await Supabase.instance.client.storage.from('need-media').remove(paths);
      } catch (_) {} // le besoin est supprimé ; un fichier resté seul n'est plus lisible par personne
    }
    if (!mounted) return;
    invalidateCompanyData(context);
    ref.read(missionProvider.notifier).refresh();
    gToast(context, 'Besoin supprimé.');
    _load();
  }

  /// Retrait : le besoin est archivé, les propositions en attente sont déclinées.
  Future<void> _withdraw(Map<String, dynamic> m) async {
    final pendingN = (m['pending'] as num?)?.toInt() ?? 0;
    final draft = '${m['status']}' == 'draft';
    final ok = await _confirm(
      draft ? 'Supprimer ce brouillon ?' : 'Retirer ce besoin ?',
      draft
          ? 'Le brouillon quitte votre liste active ; il reste archivé et consultable.'
          : 'Il n’est plus visible des talents et passe dans les archives, où vous le retrouvez. ${pendingN > 0 ? '$pendingN proposition${pendingN > 1 ? 's' : ''} en attente ${pendingN > 1 ? 'seront déclinées' : 'sera déclinée'} et leurs auteurs prévenus.' : 'Aucune donnée n’est supprimée.'}',
      draft ? 'Supprimer' : 'Retirer',
      danger: true,
    );
    if (!ok || !mounted) return;
    await _call('need_archive', {'p_id': m['id'], 'p_mode': 'withdraw', 'p_force': true}, draft ? 'Brouillon supprimé : il reste dans les archives.' : 'Besoin retiré : il reste dans les archives.');
  }

  Future<void> _closeNeed(Map<String, dynamic> m) async {
    final ok = await _confirm('Clôturer ce besoin ?', 'Les personnes déjà retenues (${m['reached']}) sont conservées ; les propositions en attente sont déclinées et leurs auteurs prévenus.', 'Clôturer');
    if (!ok || !mounted) return;
    await _call('need_archive', {'p_id': m['id'], 'p_mode': 'close', 'p_force': true}, 'Besoin clôturé : il reste dans les archives.');
  }

  Future<void> _reopen(Map<String, dynamic> m) async {
    if ('${m['status']}' == 'expired') {
      final now = DateTime.now();
      final d = await pickDate(context: context, initialDate: now.add(const Duration(days: 14)), firstDate: DateTime(now.year, now.month, now.day), lastDate: now.add(const Duration(days: 730)));
      if (d == null || !mounted) return;
      final iso = '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
      return _call('need_reopen', {'p_id': m['id'], 'p_deadline': iso}, 'Besoin republié jusqu’au ${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}.');
    }
    await _call('need_reopen', {'p_id': m['id']}, 'Besoin remis en brouillon : modifiez-le puis publiez-le.');
  }

  Future<void> _decide(Map<String, dynamic> m, Map<String, dynamic> p, bool accept) async {
    final ok = await decideNeedProposal(context, ref, p, accept, target: (m['target_count'] as num?)?.toInt() ?? 1);
    if (ok && mounted) _load();
  }

  String _budget(Map<String, dynamic> m) {
    final lo = m['budget_min'], hi = m['budget_max'];
    if (lo == null && hi == null) return '';
    if (lo != null && hi != null) return 'Budget ${fcfa(lo as num)} – ${fcfa(hi as num)}';
    return lo != null ? 'Budget à partir de ${fcfa(lo as num)}' : 'Budget jusqu’à ${fcfa(hi as num)}';
  }

  @override
  Widget build(BuildContext context) {
    final l = items;
    final shown = l == null ? const <Map<String, dynamic>>[] : [for (final m in l) if (needIsArchived(m) == archivedTab) m];
    final nActive = l?.where((m) => !needIsArchived(m)).length ?? 0, nArchived = l?.where(needIsArchived).length ?? 0;
    return TpPage(
      title: 'Mes besoins',
      large: true,
      bottom: archivedTab ? null : TpButton('Publier un besoin', () => _open(), icon: Icons.add_rounded),
      children: [
        if (l == null) const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator()))
        else ...[
          if (error != null) TpEmpty(title: 'Lecture impossible', text: Backend.userMessage(error!), icon: Icons.cloud_off_rounded, action: 'Réessayer', onAction: _load)
          else ...[
            TpChoice('', {'active': 'En cours ($nActive)', 'archived': 'Archivés ($nArchived)'}, archivedTab ? 'archived' : 'active', (v) => setState(() => archivedTab = v == 'archived')),
            if (!canDecide) tpNote('Vous consultez les besoins de l’organisation : seuls le propriétaire et les administrateurs peuvent les modifier ou décider.'),
            if (shown.isEmpty)
              TpEmpty(
                title: archivedTab ? 'Aucun besoin archivé' : 'Aucun besoin publié',
                text: archivedTab
                    ? 'Un besoin dont l’échéance est passée, retiré ou terminé est archivé ici : il n’est jamais supprimé.'
                    : 'Décrivez ce que vous cherchez : les talents qualifiés vous font des propositions que vous comparez ici.',
                icon: Icons.assignment_outlined,
              )
            else
              tpGrid([for (final m in shown) _needCard(m)], minWidth: 360),
          ],
        ],
      ],
    );
  }

  Widget _needCard(Map<String, dynamic> m) {
    final status = '${m['status']}';
    final archived = needIsArchived(m);
    final target = (m['target_count'] as num?)?.toInt() ?? 1;
    final reached = (m['reached'] as num?)?.toInt() ?? 0, pendingN = (m['pending'] as num?)?.toInt() ?? 0;
    final media = [for (final x in (m['media'] as List? ?? const [])) if (x is Map) Map<String, dynamic>.from(x)];
    final category = '${m['category'] ?? ''}', filiere = '${m['filiere'] ?? ''}';
    final props = [for (final p in (m['proposals'] as List? ?? const [])) if (p is Map) Map<String, dynamic>.from(p)];
    final jalons = [for (final j in (m['milestones'] as List? ?? const [])) if (j is Map) Map<String, dynamic>.from(j)];
    final deadline = '${m['deadline'] ?? ''}';
    final active = const {'draft', 'published'}.contains(status);
    // le texte est posé directement sur le fond de la page ; seule l'image (ou la vidéo) est encadrée
    return InkWell(
      onTap: active && canDecide ? () => _open(m) : null,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _couverture(media, category),
        Padding(padding: const EdgeInsets.only(top: 10, bottom: 8), child: _badge(needStateLabel(m), status == 'published' ? tpGreen : (archived ? tpGrey : tpViolet))),
        Text('${m['title']}', maxLines: 2, overflow: TextOverflow.ellipsis, style: tpSt(16, w: FontWeight.w800)),
        if ('${m['number'] ?? ''}'.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 2), child: Text('${m['number']}', style: tpSt(11.5, c: tpGrey))),
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Wrap(spacing: 6, runSpacing: 6, children: [
            if (category.isNotEmpty) _puce(Icons.category_outlined, category),
            if (filiere.isNotEmpty) _puce(Icons.school_outlined, filiere),
            if (_budget(m).isNotEmpty) _puce(Icons.payments_outlined, _budget(m)),
            if (deadline.isNotEmpty) _puce(Icons.event_outlined, '${status == 'expired' ? 'Échéance dépassée le' : 'Avant le'} ${dateCourte(deadline) == '—' ? deadline : dateCourte(deadline)}'),
          ]),
        ),
        if ('${m['description'] ?? ''}'.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text('${m['description']}'.replaceAll(RegExp(r'\n?Catégorie : .*$'), ''), maxLines: 2, overflow: TextOverflow.ellipsis, style: tpSt(12.5, h: 1.4))),
        if (status != 'draft') Padding(padding: const EdgeInsets.only(top: 10), child: NeedGoalCounter(reached: reached, target: target, pending: pendingN, live: status == 'published')),
        if (media.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Column(children: [for (final x in media) NeedMediaTile(kind: '${x['kind']}', title: '${x['name']}'.isEmpty ? '${x['path']}' : '${x['name']}', subtitle: needMediaLabels['${x['kind']}'] ?? '', onOpen: () => openNeedMedia(context, x))]),
          ),
        ..._proposalRows(m, props, target),
        ..._milestoneRows(m, jalons),
        Padding(padding: const EdgeInsets.only(top: 8), child: Wrap(spacing: 8, runSpacing: 8, children: _needActions(m, status, reached))),
      ]),
      ),
    );
  }

  /// Liens temporaires des images (bucket privé), gardés pour ne pas les redemander à chaque rafraîchissement.
  final _images = <String, Future<String?>>{};

  /// Bandeau en tête de carte : la première image du besoin, sinon un fond avec le pictogramme.
  Widget _couverture(List<Map<String, dynamic>> media, String category) {
    final image = media.where((x) => '${x['kind']}' == 'image' && '${x['path'] ?? ''}'.isNotEmpty).firstOrNull;
    const fond = DecoratedBox(
      decoration: BoxDecoration(gradient: LinearGradient(colors: [Color(0xFFEDE9F6), Color(0xFFF7E6D6)])),
      child: Center(child: Icon(Icons.assignment_outlined, size: 34, color: tpViolet)),
    );
    if (image == null) return ClipRRect(borderRadius: BorderRadius.circular(14), child: const SizedBox(height: 84, width: double.infinity, child: fond));
    final path = '${image['path']}';
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        height: 150,
        width: double.infinity,
        child: FutureBuilder<String?>(
          future: _images[path] ??= Backend.signedFileUrl('need-media', path),
          builder: (_, s) => s.data == null ? fond : gNetImage(s.data!, fit: BoxFit.cover, errorBuilder: (_, _, _) => fond),
        ),
      ),
    );
  }

  Widget _badge(String label, Color c) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: c.withValues(alpha: .12), borderRadius: BorderRadius.circular(20)),
        child: Text(label, style: tpSt(11.5, w: FontWeight.w800, c: c)),
      );

  Widget _puce(IconData icon, String label) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(color: const Color(0xFFF3F1EC), borderRadius: BorderRadius.circular(8)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 14, color: tpGrey),
          const SizedBox(width: 5),
          Flexible(child: Text(label, style: tpSt(11.5, w: FontWeight.w600))),
        ]),
      );

  bool _sansProposition(Map<String, dynamic> m) => (m['proposals'] as List? ?? const []).isEmpty;

  List<Widget> _needActions(Map<String, dynamic> m, String status, int reached) {
    final cancelledBack = status == 'cancelled' && const {'withdrawn', 'deleted'}.contains('${m['archive_reason']}');
    return [
      if (canDecide && const {'draft', 'published'}.contains(status)) _Act('Modifier', () => _open(m)),
      if (canDecide && status == 'published' && reached > 0) _Act('Clôturer le besoin', () => _closeNeed(m)),
      if (canDecide && status == 'published' && reached == 0) _Act('Retirer le besoin', () => _withdraw(m), danger: true),
      if (canDecide && status == 'draft') _Act('Supprimer le brouillon', () => _sansProposition(m) ? _delete(m) : _withdraw(m), danger: true),
      if (canDecide && const {'published', 'cancelled', 'expired'}.contains(status) && _sansProposition(m)) _Act('Supprimer définitivement', () => _delete(m), danger: true),
      if (canDecide && status == 'expired') _Act('Republier avec une nouvelle date', () => _reopen(m)),
      if (canDecide && cancelledBack) _Act('Remettre en brouillon', () => _reopen(m)),
      if (canDecide && status == 'delivered') _Act('Clôturer la mission', () async {
            if (await closeNeedMission(context, ref, m) && mounted) _load();
          }),
      if (const {'assigned', 'in_progress', 'delivered', 'closed'}.contains(status)) _Act('Facture de mission', () => downloadMissionInvoice(context, ref, '${m['id']}')),
    ];
  }

  List<Widget> _proposalRows(Map<String, dynamic> m, List<Map<String, dynamic>> list, int target) {
    if (list.isEmpty) return const [];
    final waiting = list.where((p) => '${p['status']}' == 'submitted').length;
    return [
      Padding(padding: const EdgeInsets.only(top: 10), child: Text('${list.length} proposition${list.length > 1 ? 's' : ''}${waiting > 0 ? ' · $waiting en attente' : ''}', style: tpSt(12.5, w: FontWeight.w700))),
      for (final p in list)
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              ref.read(openedProposalProvider.notifier).set('${p['id']}');
              gOpen(context, '93b');
            },
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(children: [
                Expanded(child: Text('${p['author_name']} · ${fcfa((p['amount'] as num?) ?? 0)} · ${daysLabel(p['delay_days'])}', maxLines: 2, overflow: TextOverflow.ellipsis, style: tpSt(12.5, c: tpGrey))),
                Text(proposalStatus(p['status']), style: tpSt(11.5, w: FontWeight.w700, c: tpViolet)),
                const Icon(Icons.chevron_right, size: 18, color: tpGrey),
              ]),
            ),
          ),
          if ('${p['message'] ?? ''}'.isNotEmpty) Text('${p['message']}', maxLines: 3, overflow: TextOverflow.ellipsis, style: tpSt(12, h: 1.4)),
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 6),
            child: Wrap(spacing: 8, runSpacing: 8, children: [
              _Act('Voir le profil', () => context.push('/etudiant/${p['author_id']}')),
              _Act('Poser une question', () => askNeedAuthor(context, p)),
              if (canDecide && '${p['status']}' == 'submitted' && const {'published', 'draft'}.contains('${m['status']}')) ...[
                _Act('Accepter', () => _decide(m, p, true)),
                _Act('Refuser', () => _decide(m, p, false), danger: true),
              ],
            ]),
          ),
        ]),
    ];
  }

  List<Widget> _milestoneRows(Map<String, dynamic> m, List<Map<String, dynamic>> jalons) {
    if (jalons.isEmpty) return const [];
    return [
      Padding(padding: const EdgeInsets.only(top: 10), child: Text('Jalons', style: tpSt(12.5, w: FontWeight.w700))),
      for (final j in jalons)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Jalon ${j['position']} · ${j['title']} (${fcfa((j['amount'] as num?) ?? 0)})', style: tpSt(12.5, w: FontWeight.w600)),
            Text([
              _milestoneStatus('${j['status']}'),
              if ('${j['proof_note'] ?? ''}'.isNotEmpty) 'Preuve : ${j['proof_note']}',
              if ('${j['status']}' == 'validated') payStatusLabel('${j['pay_status']}', '${j['pay_method'] ?? ''}'),
            ].join('\n'), style: tpSt(12, c: tpGrey, h: 1.4)),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final f in (j['proof_files'] as List? ?? const []))
                _Act('Voir ${(f as Map)['name']}', () async {
                  final u = await Backend.projectFileUrl('${f['path']}');
                  if (u != null && mounted) await openUrl(context, u);
                }),
              if (canDecide && '${j['status']}' == 'submitted') ...[
                _Act('Valider', () async {
                  if (await decideNeedMilestone(context, {...j, 'mission_id': m['id']}, true) && mounted) _load();
                }),
                _Act('Demander une correction', () async {
                  if (await decideNeedMilestone(context, {...j, 'mission_id': m['id']}, false) && mounted) _load();
                }),
              ],
              if (canDecide && '${j['status']}' == 'validated' && '${j['pay_status']}' != 'confirmed')
                _Act('Déclarer le paiement', () async {
                  if (await declareNeedPayment(context, {...j, 'mission_id': m['id']}) && mounted) _load();
                }),
            ]),
          ]),
        ),
    ];
  }

  static String _milestoneStatus(String s) => const {'pending': 'À livrer', 'submitted': 'Livré, en attente de validation', 'validated': 'Validé', 'correction': 'Correction demandée'}[s] ?? s;
}

/// Petit bouton d'action d'une carte (toucher d'au moins 48 dp).
class _Act extends StatelessWidget {
  const _Act(this.label, this.onTap, {this.danger = false});
  final String label;
  final VoidCallback onTap;
  final bool danger;
  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        onTap: onTap,
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              alignment: Alignment.center,
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(100), border: Border.all(color: danger ? tpRed : tpLine, width: 1.2)),
              child: Text(label, style: tpSt(12.5, w: FontWeight.w600, c: danger ? tpRed : tpInk)),
            ),
          ),
        ),
      );
}
