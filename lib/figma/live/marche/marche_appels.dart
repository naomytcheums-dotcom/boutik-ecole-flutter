import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../gen.dart' show gToast;
import '../../i18n.dart' show Text;
import '../../nav.dart' show gOpenProfile;
import '../access.dart' show roleKey;
import '../auth.dart';
import '../backend.dart';
import '../company_public_page.dart' show openCompanyPublic;
import '../need_media.dart' show needMediaIcons, needMediaLabels, openNeedMedia;
import '../project_cards.dart' show showProjectSheet;
import 'marche_data.dart';
import 'marche_widgets.dart';

/// Appel aux organisations et projets de l'IUT. Une organisation publie « Je cherche une solution pour… » (écran 90, déjà existant) ;
/// les étudiants répondent depuis cette page avec un montant, un délai et un message.

/// Recherche, tri et filière mentionnée de la liste des appels (envoyés au serveur).
class CallsQuery {
  const CallsQuery({this.q = '', this.sort = 'recent', this.dept = ''});
  final String q, sort, dept;
  CallsQuery copy({String? q, String? sort, String? dept}) => CallsQuery(q: q ?? this.q, sort: sort ?? this.sort, dept: dept ?? this.dept);
  Map<String, dynamic> get params => {'p_limit': 50, 'p_sort': sort, if (q.trim().isNotEmpty) 'p_q': q.trim(), if (dept.isNotEmpty) 'p_department': dept};
}

class CallsQueryNotifier extends Notifier<CallsQuery> {
  @override
  CallsQuery build() => const CallsQuery();
  void set(CallsQuery q) => state = q;
}

final callsQueryProvider = NotifierProvider<CallsQueryNotifier, CallsQuery>(CallsQueryNotifier.new);

const callSorts = {'recent': 'Plus récents', 'budget': 'Budget le plus élevé', 'fewest': 'Moins de propositions'};
const callDepartments = {'': 'Toutes les filières', 'informatique': 'Informatique', 'gestion': 'Gestion', 'design': 'Design', 'génie civil': 'Génie civil', 'électrique': 'Électricité', 'marketing': 'Marketing', 'agriculture': 'Agriculture'};
const projectSorts = {'best': 'Les meilleurs', 'recent': 'Les plus récents'};

class ProjectsSortNotifier extends Notifier<String> {
  @override
  String build() => 'best';
  void set(String v) => state = v;
}

final projectsSortProvider = NotifierProvider<ProjectsSortNotifier, String>(ProjectsSortNotifier.new);

final marcheCallsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  ref.watch(authProvider.select((a) => a.current?.serverId));
  final r = await marcheCall('open_calls', ref.watch(callsQueryProvider).params);
  if (r.error != null) throw MarcheException(r.error);
  return [for (final x in (r.data as List? ?? const [])) Map<String, dynamic>.from(x as Map)];
}, retry: (_, _) => null);

final marcheIutProjectsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  ref.watch(authProvider.select((a) => a.current?.serverId));
  final r = await marcheCall('iut_projects', {'p_limit': 60, 'p_sort': ref.watch(projectsSortProvider)});
  if (r.error != null) throw MarcheException(r.error);
  return [for (final x in (r.data as List? ?? const [])) Map<String, dynamic>.from(x as Map)];
}, retry: (_, _) => null);

/// Rôles qui peuvent répondre à un besoin : les étudiants (proposer un devis est une prestation de service ; le serveur exige en plus la capacité vendeur, `propose_on_mission`).
/// Le département et l'administrateur attribuent un besoin mais ne proposent pas de devis. Un visiteur voit le bouton : il est invité à se connecter au toucher.
bool canProposeOnMission(Account? a) => a == null || roleKey(a) == 'student';

String _budget(Map<String, dynamic> c) {
  final a = c['budget_min'], b = c['budget_max'];
  if (a == null && b == null) return '';
  if (a != null && b != null && a != b) return 'Budget : ${mFcfa(a)} à ${mFcfa(b)}';
  return 'Budget : ${mFcfa(b ?? a)}';
}

/// Écran réservé aux comptes : invite le visiteur à se connecter plutôt que d'afficher le refus brut du serveur.
Widget marcheLoginRequired(BuildContext context, WidgetRef ref, {required String title, required String pour}) => MarchePage(
      title: title,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('Connexion requise', style: mst(17, w: FontWeight.w800)),
            const SizedBox(height: 8),
            Text('Connectez-vous pour $pour.', textAlign: TextAlign.center, style: mst(14, c: kGrey).copyWith(height: 1.5)),
            const SizedBox(height: 16),
            mButton('Se connecter', () => requireLogin(context, ref, pour)),
          ]),
        ),
      ),
    );

class AppelsScreen extends ConsumerWidget {
  const AppelsScreen({super.key});

  Future<void> _propose(BuildContext context, WidgetRef ref, Map<String, dynamic> call) async {
    if (!await requireLogin(context, ref, 'répondre à un appel') || !context.mounted) return;
    if (!canProposeOnMission(ref.read(authProvider).current)) return gToast(context, 'Seuls les étudiants peuvent répondre à un besoin.');
    final amount = TextEditingController(), days = TextEditingController(), msg = TextEditingController();
    InputDecoration deco(String label, {String? hint}) => InputDecoration(labelText: label, hintText: hint, border: OutlineInputBorder(borderRadius: BorderRadius.circular(4)));
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(8))),
      builder: (c) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(c).viewInsets.bottom),
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Ma proposition', style: mst(18, w: FontWeight.w800)),
            const SizedBox(height: 4),
            Text('${call['title']}', style: mst(13, c: kGrey)),
            const SizedBox(height: 14),
            TextField(controller: amount, keyboardType: TextInputType.number, decoration: deco('Montant proposé (FCFA)')),
            const SizedBox(height: 12),
            TextField(controller: days, keyboardType: TextInputType.number, decoration: deco('Délai (jours)')),
            const SizedBox(height: 12),
            TextField(controller: msg, maxLines: 4, decoration: deco('Votre solution', hint: 'Expliquez en quelques lignes comment vous répondez au besoin')),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(child: mButton('Annuler', () => Navigator.pop(c, false), dark: false)),
              const SizedBox(width: 12),
              Expanded(child: mButton('Envoyer', () => Navigator.pop(c, true))),
            ]),
          ]),
        ),
      ),
    );
    if (ok != true || !context.mounted) return;
    int? digits(String s) => int.tryParse(s.replaceAll(RegExp(r'[^0-9]'), ''));
    final r = await marcheCall('propose_on_mission', {'p_mission': call['id'], 'p_amount': digits(amount.text), 'p_delay_days': digits(days.text), 'p_message': msg.text});
    if (!context.mounted) return;
    gToast(context, r.error != null ? Backend.userMessage('${r.error}') : 'Proposition envoyée. L’organisation vous répondra.');
    ref.invalidate(marcheCallsProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (Backend.ready && ref.watch(authProvider.select((a) => a.current == null))) return marcheLoginRequired(context, ref, title: 'Besoins des organisations', pour: 'consulter les besoins des organisations');
    final organisation = roleKey(ref.watch(authProvider.select((a) => a.current))) == 'company';
    return MarchePage(maxWidth: 820,
      title: organisation ? 'Besoins publiés' : 'Besoins des organisations',
      child: ListView(padding: const EdgeInsets.only(bottom: 90), children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Text(
              organisation
                  ? 'Vous publiez ce que vous cherchez ; les étudiants vous répondent avec un prix, un délai et leur solution. Cette liste montre tous les besoins ouverts, les vôtres sont signalés.'
                  : 'Une organisation publie « Je cherche une solution pour… » ; les étudiants répondent avec un prix, un délai et leur solution.',
              style: mst(13, c: kGrey).copyWith(height: 1.5)),
        ),
        Padding(padding: const EdgeInsets.fromLTRB(16, 4, 16, 8), child: mButton('Publier mon besoin', () => context.push('/s/191'), icon: Icons.add)),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: TextField(
            textInputAction: TextInputAction.search,
            onSubmitted: (v) => ref.read(callsQueryProvider.notifier).set(ref.read(callsQueryProvider).copy(q: v)),
            decoration: InputDecoration(hintText: 'Rechercher un besoin…', prefixIcon: const Icon(Icons.search), filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(4), borderSide: BorderSide.none), contentPadding: const EdgeInsets.symmetric(vertical: 12)),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Row(children: [
            Expanded(child: MDropdown(label: 'Trier par', value: ref.watch(callsQueryProvider).sort, items: callSorts, onChanged: (v) => ref.read(callsQueryProvider.notifier).set(ref.read(callsQueryProvider).copy(sort: v)))),
            const SizedBox(width: 10),
            Expanded(child: MDropdown(label: 'Filière', value: ref.watch(callsQueryProvider).dept, items: callDepartments, onChanged: (v) => ref.read(callsQueryProvider.notifier).set(ref.read(callsQueryProvider).copy(dept: v)))),
          ]),
        ),
        mAsync<List<Map<String, dynamic>>>(
          ref.watch(marcheCallsProvider),
          (l) => l.isEmpty
              ? mNote(ref.watch(callsQueryProvider).q.isEmpty && ref.watch(callsQueryProvider).dept.isEmpty ? 'Aucun appel publié pour le moment.\nLes besoins des organisations apparaîtront ici dès leur publication.' : 'Aucun besoin ne correspond à cette recherche.')
              : Column(children: [
                  for (final c in l)
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(4), border: Border.all(color: kLine)),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        InkWell(
                          onTap: c['verified'] == true && '${c['company_id'] ?? ''}'.isNotEmpty ? () => openCompanyPublic(context, '${c['company_id']}') : null,
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            Flexible(child: Text('${c['company']}', style: mst(11.5, w: FontWeight.w700, c: kViolet), overflow: TextOverflow.ellipsis)),
                            if (c['verified'] == true) ...[const SizedBox(width: 4), const Icon(Icons.verified, size: 14, color: kGreen)],
                          ]),
                        ),
                        const SizedBox(height: 6),
                        Wrap(spacing: 6, runSpacing: 6, children: [
                          if (c['verified'] == true) _badge('Organisation vérifiée', kGreen),
                          _badge(mInt(c['proposals']) == 0 ? 'Aucune proposition : soyez le premier' : 'Ouvert aux propositions', kViolet),
                          if (_recent(c['created_at'])) _badge('Nouveau', const Color(0xFF8F5400)),
                        ]),
                        const SizedBox(height: 8),
                        Text('${c['title']}', style: mst(15, w: FontWeight.w800)),
                        CallMedia(key: ValueKey('media-${c['id']}'), missionId: '${c['id'] ?? ''}'),
                        if ('${c['description'] ?? ''}'.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text('${c['description']}', maxLines: 4, overflow: TextOverflow.ellipsis, style: mst(13, c: kGrey).copyWith(height: 1.45))),
                        const SizedBox(height: 8),
                        Text([if (_budget(c).isNotEmpty) _budget(c), if ('${c['deadline'] ?? ''}'.isNotEmpty) 'Avant le ${c['deadline']}', '${mInt(c['proposals'])} proposition${mInt(c['proposals']) > 1 ? 's' : ''}'].join(' · '), style: mst(12, c: kGrey)),
                        const SizedBox(height: 12),
                        if (c['own'] == true)
                          Text('Votre besoin', style: mst(12.5, w: FontWeight.w700, c: kGreen))
                        else if (c['proposed'] == true)
                          Text('Proposition envoyée', style: mst(12.5, w: FontWeight.w700, c: kGreen))
                        else if (canProposeOnMission(ref.watch(authProvider).current))
                          mButton('Proposer une solution', () => _propose(context, ref, c), width: double.infinity)
                        else
                          Text('Seuls les étudiants peuvent répondre à un besoin. Vous pouvez publier le vôtre avec « Publier mon besoin ».', style: mst(12.5, c: kGrey).copyWith(height: 1.4)),
                      ]),
                    ),
                ]),
        ),
      ]),
    );
  }
}

/// Un filtre garde une largeur de liste déroulante, même sur ordinateur.
Widget _filtre(Widget child) => Align(alignment: Alignment.centerLeft, child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 340), child: child));

bool _recent(Object? createdAt) {
  final d = DateTime.tryParse('${createdAt ?? ''}');
  return d != null && DateTime.now().difference(d).inDays < 7;
}

Widget _badge(String label, Color c) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(color: c.withValues(alpha: .12), borderRadius: BorderRadius.circular(20)),
      child: Text(label, style: mst(11, w: FontWeight.w800, c: c)),
    );

/// Images (en défilement), vidéos, fichiers et liens joints à un besoin publié. La lecture suit les droits du serveur.
class CallMedia extends StatefulWidget {
  const CallMedia({super.key, required this.missionId});
  final String missionId;

  @override
  State<CallMedia> createState() => _CallMediaState();
}

class _CallMediaState extends State<CallMedia> {
  List<String> images = const [];
  List<Map<String, dynamic>> autres = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!Backend.ready || Backend.userId == null || widget.missionId.isEmpty) return;
    final r = await Backend.rows('need_media', 'id,kind,path,name,position,removed_at', eq: {'mission_id': widget.missionId}, order: 'position', ascending: true, limit: 12);
    final urls = <String>[];
    final reste = <Map<String, dynamic>>[];
    for (final m in r.rows) {
      if (m['removed_at'] != null) continue;
      if ('${m['kind']}' == 'image') {
        final u = await Backend.signedFileUrl('need-media', '${m['path']}');
        if (u != null) urls.add(u);
      } else {
        reste.add(m);
      }
    }
    if (!mounted) return;
    setState(() {
      images = urls;
      autres = reste;
    });
  }

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (images.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: AutoCarousel(urls: images, aspect: 16 / 9)),
        if (autres.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Wrap(spacing: 8, runSpacing: 8, children: [
              for (final m in autres)
                ActionChip(
                  avatar: Icon(needMediaIcons['${m['kind']}'] ?? Icons.attach_file_rounded, size: 16),
                  label: Text(needMediaLabels['${m['kind']}'] ?? 'Fichier', style: mst(12, w: FontWeight.w600)),
                  onPressed: () => openNeedMedia(context, m),
                ),
            ]),
          ),
      ]);
}

/// Projets de l'IUT : les projets validés, regroupés par filière.
class ProjectDeptNotifier extends Notifier<String> {
  @override
  String build() => '';
  void set(String v) => state = v;
}

final _projectDeptProvider = NotifierProvider<ProjectDeptNotifier, String>(ProjectDeptNotifier.new);

class ProjetsIutScreen extends ConsumerWidget {
  const ProjetsIutScreen({super.key});

  Future<void> _support(BuildContext context, WidgetRef ref, Map<String, dynamic> p) async {
    if (!await requireLogin(context, ref, 'soutenir un projet') || !context.mounted) return;
    final r = await marcheCall('project_upvote_toggle', {'p_project': p['id']});
    if (!context.mounted) return;
    if (r.error != null) {
      gToast(context, Backend.userMessage('${r.error}'));
      return;
    }
    ref.invalidate(marcheIutProjectsProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MarchePage(maxWidth: 820,
      title: 'Projets de l’IUT',
      child: ListView(padding: const EdgeInsets.only(bottom: 90), children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: _filtre(MDropdown(label: 'Classer', value: ref.watch(projectsSortProvider), items: projectSorts, onChanged: (v) => ref.read(projectsSortProvider.notifier).set(v))),
        ),
        mAsync<List<Map<String, dynamic>>>(ref.watch(marcheIutProjectsProvider), (all) {
          if (all.isEmpty) return mNote('Aucun projet validé pour le moment.\nLes meilleurs projets de chaque filière apparaîtront ici après validation.');
          final depts = {'': 'Toutes les filières', for (final p in all) '${p['department']}': '${p['department']}'};
          final sel = depts.containsKey(ref.watch(_projectDeptProvider)) ? ref.watch(_projectDeptProvider) : '';
          final l = [for (final p in all) if (sel.isEmpty || '${p['department']}' == sel) p];
          final byDept = <String, List<Map<String, dynamic>>>{};
          for (final p in l) {
            byDept.putIfAbsent('${p['department']}', () => []).add(p);
          }
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 4), child: _filtre(MDropdown(label: 'Filière', value: sel, items: depts, onChanged: (v) => ref.read(_projectDeptProvider.notifier).set(v)))),
            for (final e in byDept.entries) ...[
              mSectionTitle(e.key),
              for (final p in e.value)
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => showProjectSheet(context, p),
                  child: Container(
                    width: double.infinity,
                    margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(4), border: Border.all(color: kLine)),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${p['title']}', style: mst(14.5, w: FontWeight.w800)),
                      if ('${p['summary'] ?? ''}'.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text('${p['summary']}', maxLines: 3, overflow: TextOverflow.ellipsis, style: mst(12.5, c: kGrey).copyWith(height: 1.4))),
                      const SizedBox(height: 8),
                      Row(children: [
                        const Icon(Icons.verified_outlined, size: 16, color: kGreen),
                        const SizedBox(width: 6),
                        Flexible(child: Text('Projet validé par ${'${p['institution'] ?? ''}'.trim().isEmpty ? 'l’établissement' : '${p['institution']}'.trim()} · ${p['owner']}', style: mst(11.5, w: FontWeight.w700, c: kGreen))),
                      ]),
                      const SizedBox(height: 10),
                      Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, runSpacing: 4, children: [
                        if ('${p['owner_id']}' == (ref.watch(authProvider).current?.serverId ?? '')) Text('C’est votre projet · ${mInt(p['votes'])} soutien(s)', style: mst(12.5, w: FontWeight.w700, c: kGrey))
                        else mButton(p['voted'] == true ? 'Soutenu · ${mInt(p['votes'])}' : 'Soutenir · ${mInt(p['votes'])}', () => _support(context, ref, p), dark: p['voted'] != true, icon: p['voted'] == true ? Icons.thumb_up : Icons.thumb_up_outlined),
                        TextButton(onPressed: () => gOpenProfile(context, '${p['owner_id']}'), child: Text('Profil du porteur', style: mst(12, w: FontWeight.w700, c: kViolet))),
                      ]),
                    ]),
                  ),
                ),
            ],
          ]);
        }),
      ]),
    );
  }
}
