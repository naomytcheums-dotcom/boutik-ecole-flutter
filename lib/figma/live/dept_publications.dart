import 'package:flutter/material.dart' hide Text;
import '../i18n.dart' show Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../gen.dart' show gAlert, gConfirm, gToast;
import 'backend.dart';
import 'dept_space.dart' show DeptCall, DeptData, DeptShell, Json, deptCallProvider, deptErrorText, deptList, deptMap;
import 'media_access.dart';
import 'share.dart' show openUrl;
import 'social_posts.dart' show uploadPostMedia;
import 'teacher_workspace.dart' show teacherPickFile;
import 'tp_ui.dart';

/// Page officielle du département, publications avec validation, contributeurs et projets d'innovation.
/// Les droits sont vérifiés par le serveur (migrations 20261209120000 et 20261210020000) : un département ne lit ni n'écrit jamais un autre.

const _kinds = {'news': 'Actualité', 'event': 'Événement', 'project': 'Projet étudiant', 'innovation': 'Innovation', 'publication': 'Publication scientifique', 'opportunity': 'Opportunité', 'collaboration': 'Collaboration', 'achievement': 'Réalisation', 'official': 'Information officielle'};
const _statuses = {'draft': 'Brouillon', 'pending': 'En attente de validation', 'published': 'Publiée', 'refused': 'Refusée', 'archived': 'Archivée'};
const _audiences = {'public': 'Tout le monde (aussi dans le réseau social)', 'university': 'Les membres de l’université', 'department': 'Les membres du département'};
const _innovationStatuses = {
  'submitted': 'Déposé', 'in_review': 'En examen', 'changes_requested': 'Corrections demandées', 'approved': 'Avis favorable du département',
  'rejected': 'Refusé', 'forwarded': 'Transmis à la direction', 'direction_accepted': 'Retenu par la direction', 'direction_declined': 'Non retenu par la direction',
};
const _docMimes = {
  'pdf': 'application/pdf', 'doc': 'application/msword', 'docx': 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
  'txt': 'text/plain', 'jpg': 'image/jpeg', 'jpeg': 'image/jpeg', 'png': 'image/png', 'webp': 'image/webp',
};

Future<bool> _call(BuildContext context, WidgetRef ref, String fn, Json args, {String? ok}) async {
  final r = await Backend.rpc(fn, args);
  if (!context.mounted) return false;
  if (r.error != null) {
    await gAlert(context, 'Action refusée', deptErrorText(r.error!));
    return false;
  }
  ref.invalidate(deptCallProvider);
  if (ok != null) gToast(context, ok);
  return true;
}

Future<Map<String, String>?> _ask(BuildContext context, String title, List<(String key, String label, {int lines, String initial})> fields, {String ok = 'Enregistrer'}) {
  final ctl = {for (final f in fields) f.$1: TextEditingController(text: f.initial)};
  return showDialog<Map<String, String>>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: SizedBox(width: 420, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [for (final f in fields) TpField(f.$2, ctl[f.$1]!, lines: f.lines)]))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
        TextButton(onPressed: () => Navigator.pop(ctx, {for (final e in ctl.entries) e.key: e.value.text.trim()}), child: Text(ok)),
      ],
    ),
  );
}

Widget _chip(String t, {Color c = tpViolet}) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(color: c.withValues(alpha: .12), borderRadius: BorderRadius.circular(100)),
      child: Text(t, style: tpSt(11.5, w: FontWeight.w700, c: c)),
    );

/// Images, vidéos et documents d'une publication.
Widget _files(BuildContext context, Json x) {
  final media = deptList(x['media']);
  final docs = deptList(x['attachments']);
  if (media.isEmpty && docs.isEmpty) return const SizedBox.shrink();
  return Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final m in media)
          if (m['kind'] == 'image')
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.network(MediaAccess.urlFor('${m['path']}'), width: 160, height: 110, fit: BoxFit.cover, errorBuilder: (_, _, _) => const Icon(Icons.broken_image_outlined, color: tpGrey)),
            )
          else
            TextButton.icon(onPressed: () => openUrl(context, MediaAccess.urlFor('${m['path']}')), icon: const Icon(Icons.play_circle_outline_rounded), label: const Text('Voir la vidéo')),
      ]),
      for (final f in docs)
        TextButton.icon(
          icon: const Icon(Icons.attach_file_rounded, size: 18),
          label: Text('${f['name']}'),
          onPressed: () async {
            final u = await Backend.signedFileUrl('dept-files', '${f['path']}');
            if (!context.mounted) return;
            if (u == null) {
              gToast(context, 'Document indisponible pour le moment.');
              return;
            }
            await openUrl(context, u);
          },
        ),
    ]),
  );
}

/// Saisie d'une publication (type, portée, texte, images, vidéos, documents).
class _PostDialog extends StatefulWidget {
  const _PostDialog({required this.dept, required this.head, this.old});
  final String dept;
  final bool head;
  final Json? old;
  @override
  State<_PostDialog> createState() => _PostDialogState();
}

class _PostDialogState extends State<_PostDialog> {
  late final _title = TextEditingController(text: '${widget.old?['title'] ?? ''}');
  late final _body = TextEditingController(text: '${widget.old?['body'] ?? ''}');
  late String _kind = _kinds.containsKey(widget.old?['kind']) ? '${widget.old!['kind']}' : 'news';
  late String _audience = _audiences.containsKey(widget.old?['audience']) ? '${widget.old!['audience']}' : 'public';
  late final List<Json> _media = deptList(widget.old?['media']);
  late final List<Json> _docs = deptList(widget.old?['attachments']);
  bool _busy = false;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _addMedia() async {
    final f = await teacherPickFile();
    if (f == null || !mounted) return;
    setState(() => _busy = true);
    final up = await uploadPostMedia(context, f);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (up != null) _media.add({'path': up.path, 'kind': up.kind});
    });
  }

  Future<void> _addDocument() async {
    final f = await teacherPickFile();
    if (f == null || !mounted) return;
    final mime = _docMimes[f.name.split('.').last.toLowerCase()];
    if (mime == null) {
      gToast(context, 'Format non accepté : PDF, Word, texte ou image.');
      return;
    }
    final bytes = await f.readAsBytes();
    if (!mounted) return;
    if (bytes.length > 15 * 1024 * 1024) {
      gToast(context, 'Document trop lourd : 15 Mo au plus.');
      return;
    }
    setState(() => _busy = true);
    final path = '${widget.dept}/${DateTime.now().millisecondsSinceEpoch}-${f.name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_')}';
    final err = await Backend.uploadFile('dept-files', path, bytes, mime);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (err == null) _docs.add({'path': path, 'name': f.name});
    });
    if (err != null) await gAlert(context, 'Envoi impossible', err);
  }

  void _close(bool submit) {
    if (_title.text.trim().length < 3) {
      gToast(context, 'Indiquez un titre d’au moins 3 caractères.');
      return;
    }
    Navigator.pop(context, (
      submit: submit,
      p: <String, dynamic>{'kind': _kind, 'audience': _audience, 'title': _title.text.trim(), 'body': _body.text.trim(), 'media': _audience == 'public' ? _media : <Json>[], 'attachments': _docs},
    ));
  }

  Widget _select(String label, Map<String, String> options, String value, ValueChanged<String> set) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: DropdownButtonFormField<String>(
          isExpanded: true,
          initialValue: value,
          decoration: InputDecoration(label: Text(label)),
          items: [for (final o in options.entries) DropdownMenuItem(value: o.key, child: Text(o.value, overflow: TextOverflow.ellipsis))],
          onChanged: (v) => set(v ?? value),
        ),
      );

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.old == null ? 'Nouvelle publication' : 'Corriger la publication'),
        content: SizedBox(
          width: 440,
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              _select('Type', _kinds, _kind, (v) => setState(() => _kind = v)),
              _select('Visible par', _audiences, _audience, (v) => setState(() => _audience = v)),
              TpField('Titre *', _title),
              TpField('Texte', _body, lines: 5),
              if (_audience == 'public')
                TextButton.icon(onPressed: _busy || _media.length >= 6 ? null : _addMedia, icon: const Icon(Icons.image_outlined, size: 18), label: const Text('Ajouter une image ou une vidéo'))
              else
                tpNote('Images et vidéos : publications publiques seulement.'),
              TextButton.icon(onPressed: _busy || _docs.length >= 5 ? null : _addDocument, icon: const Icon(Icons.upload_file_rounded, size: 18), label: const Text('Joindre un document')),
              if (_audience == 'public')
                for (final m in List<Json>.of(_media)) InputChip(label: Text(m['kind'] == 'video' ? 'Vidéo' : 'Image'), onDeleted: () => setState(() => _media.remove(m))),
              for (final d in List<Json>.of(_docs)) InputChip(label: Text('${d['name']}'), onDeleted: () => setState(() => _docs.remove(d))),
              if (_busy) const LinearProgressIndicator(),
            ]),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
          TextButton(onPressed: _busy ? null : () => _close(false), child: const Text('Garder en brouillon')),
          TextButton(onPressed: _busy ? null : () => _close(true), child: Text(widget.head && _kind != 'official' ? 'Publier' : 'Soumettre')),
        ],
      );
}

/// Route /departement/page : page officielle, publications, contributeurs.
class DepartmentPageScreen extends StatelessWidget {
  const DepartmentPageScreen({super.key});
  @override
  Widget build(BuildContext context) => DeptShell(
        title: 'Page du département',
        needDepartment: true,
        builder: (context, c) {
          final id = c.target.isNotEmpty ? c.target : '';
          return [
            DeptData(const DeptCall('my_department'), (d) {
              final dept = c.isDept ? '${deptMap(d)['department_id'] ?? ''}' : id;
              if (dept.isEmpty) return tpNote('Aucun département sélectionné.');
              return _Content(dept, c.canWrite);
            }),
          ];
        },
      );
}

class _Content extends ConsumerWidget {
  const _Content(this.dept, this.head);
  final String dept;
  final bool head;
  @override
  Widget build(BuildContext context, WidgetRef ref) => DeptData(DeptCall('dept_page_mine', {'p_dept': dept}), (d) {
        final p = deptMap(d);
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          TpCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text('${p['name']}', style: tpSt(18, w: FontWeight.w800))),
                _chip(p['public_page'] == true ? 'Page publique activée' : 'Page publique masquée', c: p['public_page'] == true ? const Color(0xFF1B8A5A) : tpGrey),
              ]),
              if ('${p['description']}'.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text('${p['description']}', style: tpSt(13, c: tpGrey))),
              if (p['status'] != 'verified') tpNote('Le département doit être vérifié par l’administrateur avant d’activer sa page publique.'),
              const SizedBox(height: 12),
              Wrap(spacing: 10, runSpacing: 10, children: [
                if (head)
                  TpButton('Modifier la présentation', () async {
                    final v = await _ask(context, 'Présentation officielle', [
                      ('description', 'Présentation', lines: 4, initial: '${p['description']}'),
                      ('mission', 'Mission', lines: 3, initial: '${p['mission']}'),
                      ('contact_email', 'E-mail du département', lines: 1, initial: '${p['contact_email']}'),
                      ('website', 'Site Internet', lines: 1, initial: '${p['website']}'),
                    ]);
                    if (v == null || !context.mounted) return;
                    await _call(context, ref, 'dept_page_update', {'p_dept': dept, 'p': v}, ok: 'Présentation enregistrée');
                  }, dark: false, compact: true),
                if (head && p['status'] == 'verified')
                  TpButton(p['public_page'] == true ? 'Masquer la page publique' : 'Activer la page publique', () async {
                    final on = p['public_page'] != true;
                    if (on && !await gConfirm(context, 'Activer la page publique ?', 'La présentation et les publications « publiées » seront visibles.')) return;
                    if (!context.mounted) return;
                    await _call(context, ref, 'dept_page_publish', {'p_dept': dept, 'p_public': on}, ok: on ? 'Page publique activée' : 'Page publique masquée');
                  }, compact: true),
                if (p['public_page'] == true) TpButton('Voir la page', () => context.push('/departements/$dept'), dark: false, compact: true),
                TpButton('Projets d’innovation', () => context.push('/projets-innovation'), dark: false, compact: true),
              ]),
            ]),
          ),
          tpSection('Statistiques des publications'),
          DeptData(DeptCall('dept_posts_stats', {'p_dept': dept}), (d) {
            final st = deptMap(d);
            final byKind = st['by_kind'] is Map ? Map<String, dynamic>.from(st['by_kind'] as Map) : <String, dynamic>{};
            return TpCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Wrap(spacing: 8, runSpacing: 8, children: [
                  _chip('${st['total'] ?? 0} au total'),
                  _chip('${st['published'] ?? 0} publiées', c: const Color(0xFF1B8A5A)),
                  _chip('${st['pending'] ?? 0} en attente'),
                  _chip('${st['refused'] ?? 0} refusées', c: tpRed),
                  if (st['contributors'] != null) _chip('${st['contributors']} contributeurs', c: tpGrey),
                ]),
                if (byKind.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text('Par type : ${byKind.entries.map((e) => '${_kinds[e.key] ?? e.key} (${e.value})').join(', ')}', style: tpSt(12.5, c: tpGrey)),
                ],
              ]),
            );
          }),
          tpSection('Publications', hint: 'Une publication en attente n’est jamais visible du public.'),
          TpButton('Nouvelle publication', () => _edit(context, ref), compact: true),
          const SizedBox(height: 10),
          DeptData(DeptCall('dept_posts_manage', {'p_dept': dept}), (rows) {
            final list = deptList(rows);
            if (list.isEmpty) return tpNote('Aucune publication pour le moment.');
            return Column(children: [
              for (final x in list)
                TpCard(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(child: Text('${x['title']}', style: tpSt(14.5, w: FontWeight.w700))),
                      _chip(_statuses['${x['status']}'] ?? '${x['status']}', c: x['status'] == 'refused' ? tpRed : tpViolet),
                    ]),
                    Text('${_kinds['${x['kind']}'] ?? x['kind']} · ${x['author']}', style: tpSt(12, c: tpGrey)),
                    if ('${x['decision_reason'] ?? ''}'.isNotEmpty) Text('Motif du refus : ${x['decision_reason']}', style: tpSt(12, c: tpRed)),
                    if (x['kind'] == 'official' && x['status'] == 'pending') tpNote('Information officielle : elle doit être validée par l’université.'),
                    _files(context, x),
                    Wrap(spacing: 8, children: [
                      if ((x['status'] == 'draft' || x['status'] == 'refused') && (head || x['mine'] == true))
                        TextButton(onPressed: () => _edit(context, ref, x), child: const Text('Corriger et soumettre')),
                      if (x['status'] == 'pending' && head && x['kind'] != 'official') ...[
                        TextButton(onPressed: () => _call(context, ref, 'dept_post_review', {'p_post': x['id'], 'p_decision': 'validate'}, ok: 'Publication validée'), child: const Text('Valider')),
                        TextButton(
                          onPressed: () async {
                            final v = await _ask(context, 'Refuser la publication', [('reason', 'Motif du refus', lines: 2, initial: '')], ok: 'Refuser');
                            if (v == null || !context.mounted) return;
                            await _call(context, ref, 'dept_post_review', {'p_post': x['id'], 'p_decision': 'refuse', 'p_reason': v['reason']}, ok: 'Publication refusée');
                          },
                          child: const Text('Refuser'),
                        ),
                      ],
                      if (x['status'] == 'published' && head) TextButton(onPressed: () => _call(context, ref, 'dept_post_review', {'p_post': x['id'], 'p_decision': 'archive'}, ok: 'Publication archivée'), child: const Text('Archiver')),
                    ]),
                  ]),
                ),
            ]);
          }),
          if (head) _Contributors(dept),
        ]);
      });

  Future<void> _edit(BuildContext context, WidgetRef ref, [Json? old]) async {
    final v = await showDialog<({bool submit, Map<String, dynamic> p})>(context: context, builder: (_) => _PostDialog(dept: dept, head: head, old: old));
    if (v == null || !context.mounted) return;
    final done = !v.submit ? 'Brouillon enregistré' : (head && v.p['kind'] != 'official' ? 'Publication publiée' : 'Publication envoyée pour validation');
    await _call(context, ref, 'dept_post_save', {'p_dept': dept, 'p_id': old?['id'], 'p': v.p, 'p_submit': v.submit}, ok: done);
  }
}

class _Contributors extends ConsumerWidget {
  const _Contributors(this.dept);
  final String dept;

  Future<void> _rights(BuildContext context, WidgetRef ref, Json x) async {
    final kinds = {for (final k in (x['kinds'] as List? ?? const [])) '$k'};
    var attach = x['can_attach'] != false;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: Text('Droits de ${x['name']}'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                tpNote('Aucune case cochée : tous les types sont autorisés.'),
                for (final k in _kinds.entries)
                  CheckboxListTile(dense: true, value: kinds.contains(k.key), title: Text(k.value), onChanged: (v) => set(() => v == true ? kinds.add(k.key) : kinds.remove(k.key))),
                SwitchListTile(value: attach, title: const Text('Peut joindre des fichiers'), onChanged: (v) => set(() => attach = v)),
              ]),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Enregistrer')),
          ],
        ),
      ),
    );
    if (ok != true || !context.mounted) return;
    await _call(context, ref, 'dept_contributor_rights_set', {'p_dept': dept, 'p_user': x['user_id'], 'p_kinds': kinds.toList(), 'p_can_attach': attach}, ok: 'Droits enregistrés');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        tpSection('Contributeurs', hint: 'Des personnes de votre département autorisées à proposer des publications (vous les validez).'),
        DeptData(DeptCall('dept_contributors_list', {'p_dept': dept}), (d) {
          final rows = deptList(d);
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (final x in rows)
              TpCard(child: Row(children: [
                Expanded(child: Text('${x['name']}', style: tpSt(14, w: FontWeight.w700))),
                IconButton(tooltip: 'Droits', icon: const Icon(Icons.tune_rounded, size: 20), onPressed: () => _rights(context, ref, x)),
                IconButton(
                  tooltip: 'Retirer',
                  icon: const Icon(Icons.person_remove_outlined, size: 20),
                  onPressed: () => _call(context, ref, 'dept_contributor_set', {'p_dept': dept, 'p_user': x['user_id'], 'p_grant': false}, ok: 'Contributeur retiré'),
                ),
              ])),
            if (rows.isEmpty) tpNote('Aucun contributeur.'),
            TpButton('Ajouter un contributeur', () async {
              final r = await Backend.rpc('dept_candidates', {'p_dept': dept});
              if (!context.mounted) return;
              if (r.error != null) {
                await gAlert(context, 'Lecture impossible', deptErrorText(r.error!));
                return;
              }
              final cands = deptList(r.data);
              if (cands.isEmpty) {
                await gAlert(context, 'Aucune personne', 'Aucun autre compte n’est rattaché à votre département pour le moment.');
                return;
              }
              final pick = await showDialog<String>(
                context: context,
                builder: (ctx) => SimpleDialog(title: const Text('Choisir une personne'), children: [
                  for (final c in cands) SimpleDialogOption(onPressed: () => Navigator.pop(ctx, '${c['user_id']}'), child: Text('${c['name']}')),
                ]),
              );
              if (pick == null || !context.mounted) return;
              await _call(context, ref, 'dept_contributor_set', {'p_dept': dept, 'p_user': pick, 'p_grant': true}, ok: 'Contributeur ajouté');
            }, dark: false, compact: true),
          ]);
        }),
      ]);
}

/// Route /departements : recherche des départements qui ont une page publique.
class DepartmentSearchScreen extends StatefulWidget {
  const DepartmentSearchScreen({super.key});
  @override
  State<DepartmentSearchScreen> createState() => _DepartmentSearchState();
}

class _DepartmentSearchState extends State<DepartmentSearchScreen> {
  final _q = TextEditingController();

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TpPage(title: 'Départements', subtitle: 'Pages officielles', children: [
        TextField(controller: _q, textInputAction: TextInputAction.search, onSubmitted: (_) => setState(() {}), decoration: InputDecoration(hintText: 'Nom du département ou de l’université', suffixIcon: IconButton(tooltip: 'Chercher', icon: const Icon(Icons.search_rounded), onPressed: () => setState(() {})))),
        const SizedBox(height: 12),
        DeptData(DeptCall('dept_search', {'p_query': _q.text.trim()}), (d) {
          final rows = deptList(d);
          if (rows.isEmpty) return const TpEmpty(title: 'Aucun département trouvé', text: 'Seuls les départements vérifiés dont la page est activée apparaissent ici.', icon: Icons.search_off_rounded);
          return Column(children: [
            for (final x in rows)
              TpCard(
                onTap: () => context.push('/departements/${x['id']}'),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${x['name']}', style: tpSt(15, w: FontWeight.w700)),
                  if ('${x['institution'] ?? ''}'.isNotEmpty) Text('${x['institution']}', style: tpSt(12, c: tpGrey)),
                ]),
              ),
          ]);
        }),
      ]);
}

/// Route /departements/:id : page publique officielle d'un département (vérifié, page activée), par onglets.
class DepartmentPublicScreen extends ConsumerStatefulWidget {
  const DepartmentPublicScreen({super.key, required this.id});
  final String id;
  @override
  ConsumerState<DepartmentPublicScreen> createState() => _DepartmentPublicState();
}

class _DepartmentPublicState extends ConsumerState<DepartmentPublicScreen> {
  static const _tabs = <String, Set<String>>{
    'Présentation': {},
    'Actualités': {'news', 'official', 'opportunity'},
    'Filières': {},
    'Enseignants': {},
    'Projets': {'project', 'innovation', 'publication'},
    'Événements': {'event'},
    'Réalisations': {'achievement'},
    'Collaborations': {'collaboration'},
  };
  String _tab = 'Présentation';

  Widget _post(Json x) => TpCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${x['title']}', style: tpSt(14.5, w: FontWeight.w700)),
          Text('${_kinds['${x['kind']}'] ?? x['kind']} · ${'${x['published_at']}'.split('T').first}', style: tpSt(12, c: tpGrey)),
          if ('${x['body']}'.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text('${x['body']}', style: tpSt(13))),
          _files(context, x),
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(['Publié par : ${x['published_by']}', if (x['validated_by'] != null) 'Validé par : ${x['validated_by']}'].join('\n'), style: tpSt(11.5, c: tpGrey)),
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) => TpPage(title: 'Département', children: [
        DeptData(DeptCall('dept_page_public', {'p_dept': widget.id}), (d) {
          final p = deptMap(d);
          if (p.isEmpty) return const TpEmpty(title: 'Page introuvable', text: 'Ce département n’a pas de page publique active.', icon: Icons.search_off_rounded);
          final following = p['following'] == true;
          final posts = [for (final x in deptList(p['posts'])) if (_tabs[_tab]!.contains(x['kind'])) x];
          List<Widget> content() {
            switch (_tab) {
              case 'Présentation':
                return [
                  if ('${p['description']}'.isNotEmpty) Text('${p['description']}', style: tpSt(14, c: tpGrey, h: 1.5)),
                  if ('${p['mission']}'.isNotEmpty) ...[tpSection('Mission'), Text('${p['mission']}', style: tpSt(14, h: 1.5))],
                  tpSection('Contact'),
                  if ('${p['contact_email']}'.isNotEmpty) tpNote('${p['contact_email']}'),
                  if ('${p['website']}'.isNotEmpty) tpNote('${p['website']}'),
                ];
              case 'Filières':
                final rows = deptList(p['programs']);
                if (rows.isEmpty) return [tpNote('Aucune filière enregistrée.')];
                return [
                  for (final g in rows)
                    TpCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${g['name']}', style: tpSt(14, w: FontWeight.w700)),
                      if ('${g['level']}'.isNotEmpty) Text('${g['level']}', style: tpSt(12, c: tpGrey)),
                      if ('${g['description']}'.isNotEmpty) Text('${g['description']}', style: tpSt(12.5)),
                    ])),
                ];
              case 'Enseignants':
                final rows = deptList(p['teachers']);
                if (rows.isEmpty) return [tpNote('Aucun enseignant à montrer pour le moment.')];
                return [
                  for (final t in rows)
                    TpCard(
                      onTap: () => context.push('/etudiant/${t['id']}'),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('${t['name']}', style: tpSt(14, w: FontWeight.w700)),
                        Text(['${t['grade']}', '${t['field']}'].where((e) => e.isNotEmpty).join(' · '), style: tpSt(12, c: tpGrey)),
                      ]),
                    ),
                ];
              default:
                return posts.isEmpty ? [tpNote('Rien à montrer dans cette rubrique pour le moment.')] : [for (final x in posts) _post(x)];
            }
          }

          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${p['name']}', style: tpSt(24, w: FontWeight.w800)),
            if ('${p['institution'] ?? ''}'.isNotEmpty) Text('${p['institution']}', style: tpSt(13, c: tpGrey)),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Wrap(spacing: 10, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
                TpButton(following ? 'Ne plus suivre' : 'Suivre ce département', () async {
                  if (Backend.userId == null) {
                    gToast(context, 'Connectez-vous pour suivre ce département.');
                    return;
                  }
                  await _call(context, ref, 'dept_follow', {'p_dept': widget.id, 'p_follow': !following}, ok: following ? 'Vous ne suivez plus ce département' : 'Département suivi');
                }, dark: !following, compact: true),
                Text('${p['followers'] ?? 0} abonné(s)', style: tpSt(12.5, c: tpGrey)),
              ]),
            ),
            Wrap(spacing: 8, runSpacing: 8, children: [for (final t in _tabs.keys) ChoiceChip(label: Text(t), selected: _tab == t, onSelected: (_) => setState(() => _tab = t))]),
            const SizedBox(height: 12),
            ...content(),
          ]);
        }),
      ]);
}

/// Route /projets-innovation : mes projets déposés au département, et ceux que je dois examiner (responsable ou direction).
class InnovationCircuitScreen extends ConsumerWidget {
  const InnovationCircuitScreen({super.key});

  Future<void> _submit(BuildContext context, WidgetRef ref, [Json? old]) async {
    final v = await _ask(context, old == null ? 'Déposer un projet' : 'Corriger mon projet', [
      ('title', 'Titre *', lines: 1, initial: '${old?['title'] ?? ''}'),
      ('summary', 'Description (20 caractères au moins) *', lines: 6, initial: '${old?['summary'] ?? ''}'),
    ], ok: 'Envoyer');
    if (v == null || !context.mounted) return;
    if (v['title']!.length < 3 || v['summary']!.length < 20) {
      await gAlert(context, 'Informations manquantes', 'Indiquez un titre et une description d’au moins 20 caractères.');
      return;
    }
    await _call(context, ref, 'dept_innovation_submit', {'p_id': old?['id'], 'p_title': v['title'], 'p_summary': v['summary']}, ok: 'Projet envoyé au département');
  }

  Future<void> _decide(BuildContext context, WidgetRef ref, Json x, String status, {bool note = false}) async {
    var why = '';
    if (note) {
      final v = await _ask(context, 'Motif ou corrections attendues', [('note', 'Message', lines: 3, initial: '')], ok: 'Envoyer');
      if (v == null || !context.mounted) return;
      why = v['note']!;
    }
    await _call(context, ref, 'dept_innovation_decide', {'p_id': x['id'], 'p_status': status, 'p_note': why}, ok: _innovationStatuses[status]);
  }

  Widget _card(BuildContext context, WidgetRef ref, Json x, {required bool mine}) {
    final s = '${x['status']}';
    final head = x['as_head'] == true && (s == 'submitted' || s == 'in_review');
    return TpCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text('${x['title']}', style: tpSt(14.5, w: FontWeight.w700))),
          _chip(_innovationStatuses[s] ?? s),
        ]),
        if (!mine) Text(['${x['owner']}', '${x['department'] ?? ''}'].where((e) => e.isNotEmpty).join(' · '), style: tpSt(12, c: tpGrey)),
        Padding(padding: const EdgeInsets.only(top: 6), child: Text('${x['summary']}', style: tpSt(13))),
        for (final h in deptList(x['history']))
          Text('${'${h['at']}'.split('T').first} · ${_innovationStatuses['${h['status']}'] ?? h['status']} · ${h['by']}${'${h['note'] ?? ''}'.isEmpty ? '' : ' : ${h['note']}'}', style: tpSt(11.5, c: tpGrey)),
        Wrap(spacing: 8, children: [
          if (mine && s == 'changes_requested') TextButton(onPressed: () => _submit(context, ref, x), child: const Text('Corriger et renvoyer')),
          if (!mine && head) ...[
            if (s == 'submitted') TextButton(onPressed: () => _decide(context, ref, x, 'in_review'), child: const Text('Examiner')),
            TextButton(onPressed: () => _decide(context, ref, x, 'changes_requested', note: true), child: const Text('Demander des corrections')),
            TextButton(onPressed: () => _decide(context, ref, x, 'approved'), child: const Text('Avis favorable')),
            TextButton(onPressed: () => _decide(context, ref, x, 'rejected', note: true), child: const Text('Refuser')),
          ],
          if (!mine && x['as_head'] == true && s == 'approved') TextButton(onPressed: () => _decide(context, ref, x, 'forwarded'), child: const Text('Transmettre à la direction')),
          if (!mine && x['as_direction'] == true && s == 'forwarded') ...[
            TextButton(onPressed: () => _decide(context, ref, x, 'direction_accepted'), child: const Text('Retenir')),
            TextButton(onPressed: () => _decide(context, ref, x, 'direction_declined', note: true), child: const Text('Ne pas retenir')),
          ],
        ]),
      ]),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => TpPage(title: 'Projets d’innovation', subtitle: 'Département puis direction', children: [
        tpSection('Mes projets déposés'),
        TpButton('Déposer un projet', () => _submit(context, ref), compact: true),
        const SizedBox(height: 8),
        DeptData(const DeptCall('dept_innovations_list'), (d) {
          final rows = deptList(d);
          if (rows.isEmpty) return tpNote('Aucun projet déposé. Votre compte doit être rattaché à un département.');
          return Column(children: [for (final x in rows) _card(context, ref, x, mine: true)]);
        }),
        tpSection('À examiner', hint: 'Responsables de département et direction.'),
        DeptData(const DeptCall('dept_innovations_inbox'), (d) {
          final rows = deptList(d);
          if (rows.isEmpty) return tpNote('Aucun projet à examiner.');
          return Column(children: [for (final x in rows) _card(context, ref, x, mine: false)]);
        }),
      ]);
}
