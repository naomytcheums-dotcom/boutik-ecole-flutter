import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../gen.dart' show gToast;
import '../i18n.dart' show Text;
import 'auth.dart';
import 'backend.dart';
import 'marche/marche_data.dart';
import 'marche/marche_widgets.dart';
import 'share.dart' show openUrl;

/// Pages des établissements, mise en relation expliquée et passeport des autres acteurs (migration 20261209080000).
/// Tout ce qui s'affiche vient d'un fait enregistré ; une rubrique vide ne s'affiche pas.

String _error(Object? e) => e == 'missing' ? 'Cette page n’est pas encore installée sur le serveur.' : Backend.userMessage('$e');

Future<Object?> _read(String fn, [Map<String, dynamic> params = const {}]) async {
  final r = await marcheCall(fn, params);
  if (r.error != null) throw Exception(_error(r.error));
  return r.data;
}

List<Map<String, dynamic>> _maps(Object? d) => [for (final x in (d as List? ?? const [])) Map<String, dynamic>.from(x as Map)];

final institutionsDirectoryProvider = FutureProvider.autoDispose.family<List<Map<String, dynamic>>, String>(
    (ref, query) async => _maps(await _read('institutions_directory', {'p_query': query})),
    retry: (_, _) => null);

final institutionPublicProvider = FutureProvider.autoDispose.family<Map<String, dynamic>?, String>((ref, id) async {
  ref.watch(authProvider.select((a) => a.current?.serverId));
  final d = await _read('institution_public', {'p_id': id});
  return d is Map ? Map<String, dynamic>.from(d) : null;
}, retry: (_, _) => null);

final suggestionsProvider = FutureProvider.autoDispose<Map<String, dynamic>>((ref) async {
  ref.watch(authProvider.select((a) => a.current?.serverId));
  return Map<String, dynamic>.from(await _read('suggestions') as Map);
}, retry: (_, _) => null);

final actorRecordProvider = FutureProvider.autoDispose.family<List<Map<String, dynamic>>, String>((ref, id) async {
  ref.watch(authProvider.select((a) => a.current?.serverId));
  return _maps(await _read('actor_record', {'p_user': id}));
}, retry: (_, _) => null);

Widget _failed(Object e, VoidCallback retry) => Column(mainAxisSize: MainAxisSize.min, children: [mNote('$e'.replaceFirst('Exception: ', '')), mButton('Réessayer', retry, dark: false)]);

const _loading = Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()));

Widget _row(String title, {String subtitle = '', List<String> reasons = const [], IconData icon = Icons.school_outlined, VoidCallback? onTap, Key? key}) => Container(
      key: key,
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: kLine)),
      child: Material(
        type: MaterialType.transparency,
        child: ListTile(
          leading: Icon(icon, color: kViolet),
          title: Text(title, style: mst(14, w: FontWeight.w700)),
          subtitle: subtitle.isEmpty && reasons.isEmpty
              ? null
              : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  if (subtitle.isNotEmpty) Text(subtitle, style: mst(12, c: kGrey)),
                  if (reasons.isNotEmpty) Text('En commun : ${reasons.join(', ')}', style: mst(12, c: kViolet)),
                ]),
          trailing: onTap == null ? null : const Icon(Icons.chevron_right, color: kGrey),
          onTap: onTap,
        ),
      ),
    );

String _date(Object? iso) {
  final d = DateTime.tryParse('${iso ?? ''}')?.toLocal();
  if (d == null) return '';
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.day)}/${two(d.month)}/${d.year}';
}

/// Annuaire des établissements vérifiés (visible sans compte).
class InstitutionsScreen extends ConsumerStatefulWidget {
  const InstitutionsScreen({super.key});

  @override
  ConsumerState<InstitutionsScreen> createState() => _InstitutionsScreenState();
}

class _InstitutionsScreenState extends ConsumerState<InstitutionsScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final list = ref.watch(institutionsDirectoryProvider(_query));
    return MarchePage(
      title: 'Établissements',
      maxWidth: 720,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        TextField(
          key: const Key('institutions-search'),
          textInputAction: TextInputAction.search,
          decoration: const InputDecoration(labelText: 'Nom ou ville (puis Entrée)', prefixIcon: Icon(Icons.search), border: OutlineInputBorder(), isDense: true),
          onSubmitted: (v) => setState(() => _query = v.trim()),
        ),
        const SizedBox(height: 12),
        list.when(
          loading: () => _loading,
          error: (e, _) => _failed(e, () => ref.invalidate(institutionsDirectoryProvider(_query))),
          data: (rows) => rows.isEmpty
              ? mNote(_query.isEmpty ? 'Aucun établissement vérifié pour le moment.' : 'Aucun établissement ne correspond.')
              : Column(children: [for (final i in rows) _row('${i['name']}', subtitle: '${i['city'] ?? ''}', onTap: () => context.push('/etablissement/${i['id']}'))]),
        ),
      ]),
    );
  }
}

/// Page publique d'un établissement ; la direction de cet établissement et l'administration peuvent la présenter.
class InstitutionScreen extends ConsumerWidget {
  const InstitutionScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final page = ref.watch(institutionPublicProvider(id));
    return MarchePage(
      title: 'Établissement',
      maxWidth: 720,
      child: page.when(
        loading: () => _loading,
        error: (e, _) => _failed(e, () => ref.invalidate(institutionPublicProvider(id))),
        data: (i) => i == null ? mNote('Établissement introuvable.') : _body(context, ref, i),
      ),
    );
  }

  Widget _body(BuildContext context, WidgetRef ref, Map<String, dynamic> i) {
    final presentation = '${i['presentation'] ?? ''}', website = '${i['website'] ?? ''}';
    final departments = [for (final d in (i['departments'] as List? ?? const [])) '$d'];
    final programs = [for (final d in (i['programs'] as List? ?? const [])) '$d'];
    final students = mInt(i['students']);
    List<Widget> section(String title, String key, Widget Function(Map<String, dynamic>) row) {
      final rows = _maps(i[key]);
      if (rows.isEmpty) return const [];
      return [mSectionTitle(title, h: 0), for (final x in rows) row(x)];
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('${i['name']}', style: mst(22, w: FontWeight.w800)),
      Text(['${i['short_name'] ?? ''}', '${i['city'] ?? ''}', if (students > 0) '$students étudiant${students > 1 ? 's' : ''} vérifié${students > 1 ? 's' : ''}'].where((e) => e.isNotEmpty).join(' · '), style: mst(12.5, c: kGrey)),
      const SizedBox(height: 12),
      if (presentation.isNotEmpty) Text(presentation, style: mst(14).copyWith(height: 1.5)) else mNote('L’établissement n’a pas encore rédigé sa présentation.'),
      const SizedBox(height: 10),
      Wrap(spacing: 10, runSpacing: 10, children: [
        if (website.isNotEmpty) mButton('Site officiel', () => openUrl(context, website), dark: false, width: 200, icon: Icons.language_rounded),
        if (i['can_edit'] == true) mButton('Modifier la page', () => _edit(context, ref, presentation, website), width: 200, icon: Icons.edit_outlined),
      ]),
      if (departments.isNotEmpty) ...[
        mSectionTitle('Départements', h: 0),
        Wrap(spacing: 8, runSpacing: 8, children: [for (final d in departments) Chip(label: Text(d, style: mst(12, w: FontWeight.w600)))]),
      ],
      if (programs.isNotEmpty) ...[
        mSectionTitle('Filières', h: 0),
        Wrap(spacing: 8, runSpacing: 8, children: [for (final d in programs) Chip(label: Text(d, style: mst(12, w: FontWeight.w600)))]),
      ],
      ...section('Enseignants validés', 'teachers', (t) => _row('${t['name']}', subtitle: '${t['department'] ?? ''}', icon: Icons.person_outline, onTap: () => context.push('/etudiant/${t['id']}'))),
      ...section('Projets publiés', 'projects', (p) => _row('${p['title']}', icon: Icons.lightbulb_outline, onTap: () => context.push('/projet/${p['id']}'))),
      ...section('Événements', 'events', (e) => _row('${e['title']}', subtitle: _date(e['at']), icon: Icons.event_outlined)),
      ...section('Annonces', 'announcements', (a) => _row('${a['title']}', icon: Icons.campaign_outlined)),
      ...section('Publications', 'posts', (p) => _row('${p['title']}', icon: Icons.article_outlined, onTap: () => context.push('/etudiant/${p['author']}'))),
      ...section('Partenaires', 'partners', (p) => _row('${p['name']}', icon: Icons.handshake_outlined, onTap: () => context.push('/etudiant/${p['id']}'))),
    ]);
  }

  Future<void> _edit(BuildContext context, WidgetRef ref, String presentation, String website) async {
    final saved = await showDialog<bool>(context: context, builder: (_) => _EditDialog(id: id, presentation: presentation, website: website));
    if (saved == true) ref.invalidate(institutionPublicProvider(id));
  }
}

class _EditDialog extends StatefulWidget {
  const _EditDialog({required this.id, required this.presentation, required this.website});
  final String id, presentation, website;

  @override
  State<_EditDialog> createState() => _EditDialogState();
}

class _EditDialogState extends State<_EditDialog> {
  late final _presentation = TextEditingController(text: widget.presentation);
  late final _website = TextEditingController(text: widget.website);
  bool _busy = false;
  String _message = '';

  @override
  void dispose() {
    _presentation.dispose();
    _website.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    final r = await marcheCall('institution_page_save', {'p_id': widget.id, 'p_presentation': _presentation.text.trim(), 'p_website': _website.text.trim()});
    if (!mounted) return;
    if (r.error != null) {
      setState(() {
        _busy = false;
        _message = _error(r.error);
      });
      return;
    }
    gToast(context, 'Page enregistrée.');
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text('Présenter l’établissement', style: mst(18, w: FontWeight.w800)),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const SizedBox(height: 6),
              TextField(key: const Key('institution-presentation'), controller: _presentation, minLines: 4, maxLines: 10, maxLength: 3000, decoration: const InputDecoration(labelText: 'Présentation', border: OutlineInputBorder())),
              const SizedBox(height: 8),
              TextField(key: const Key('institution-website'), controller: _website, keyboardType: TextInputType.url, decoration: const InputDecoration(labelText: 'Site officiel (https://…)', border: OutlineInputBorder(), isDense: true)),
              if (_message.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: Text(_message, style: mst(12.5, c: kRed))),
            ]),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Annuler')),
          TextButton(onPressed: _busy ? null : _save, child: const Text('Enregistrer')),
        ],
      );
}

/// Mise en relation : uniquement des points communs réels, affichés tels quels, sans note ni score.
class SuggestionsScreen extends ConsumerWidget {
  const SuggestionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(suggestionsProvider);
    return MarchePage(
      title: 'Suggestions pour moi',
      maxWidth: 720,
      child: data.when(
        loading: () => _loading,
        error: (e, _) => _failed(e, () => ref.invalidate(suggestionsProvider)),
        data: (d) {
          final groups = <(String, String, IconData, String Function(Map<String, dynamic>))>[
            ('Talents', 'talents', Icons.school_outlined, (x) => '/etudiant/${x['id']}'),
            ('Entreprises', 'organisations', Icons.business_outlined, (x) => '/entreprise/fiche/${x['id']}'),
            ('Projets', 'projects', Icons.lightbulb_outline, (x) => '/projet/${x['id']}'),
            ('Enseignants', 'teachers', Icons.person_outline, (x) => '/etudiant/${x['id']}'),
          ];
          final empty = groups.every((g) => _maps(d[g.$2]).isEmpty);
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            mNote('Proposé d’après les secteurs, compétences et domaines que vous partagez. Aucun classement payant.'),
            if (empty) mNote(d['has_terms'] == true ? 'Rien en commun pour le moment. Les propositions apparaîtront avec les nouveaux profils.' : 'Indiquez vos centres d’intérêt pour recevoir des propositions.'),
            for (final g in groups)
              if (_maps(d[g.$2]).isNotEmpty) ...[
                mSectionTitle(g.$1, h: 0),
                for (final x in _maps(d[g.$2]))
                  _row('${x['title']}', subtitle: '${x['subtitle'] ?? ''}', reasons: [for (final r in (x['reasons'] as List? ?? const [])) '$r'], icon: g.$3, onTap: () => context.push(g.$4(x))),
              ],
            const SizedBox(height: 8),
            mButton('Mes centres d’intérêt', () async {
              await context.push('/mes-interets');
              ref.invalidate(suggestionsProvider);
            }, dark: false, icon: Icons.tune),
          ]);
        },
      ),
    );
  }
}

/// Passeport d'un acteur qui n'est pas étudiant (les étudiants gardent leur Talent Passport).
class ActorRecordScreen extends ConsumerWidget {
  const ActorRecordScreen({super.key, required this.userId});
  final String userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final record = ref.watch(actorRecordProvider(userId));
    return MarchePage(
      title: 'Passeport',
      maxWidth: 720,
      child: record.when(
        loading: () => _loading,
        error: (e, _) => _failed(e, () => ref.invalidate(actorRecordProvider(userId))),
        data: (sections) => sections.isEmpty
            ? mNote('Rien d’enregistré pour le moment : le passeport se remplit avec les activités réelles sur Boutik-École.')
            : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                for (final s in sections) ...[
                  mSectionTitle('${s['title']}', h: 0),
                  Text('${s['origin']}', style: mst(12, c: kGrey)),
                  const SizedBox(height: 6),
                  for (final x in _maps(s['items']))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(_date(x['at']).isEmpty ? '• ${x['label']}' : '• ${x['label']} — ${_date(x['at'])}', style: mst(13.5)),
                    ),
                ],
              ]),
      ),
    );
  }
}
