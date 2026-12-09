import 'package:flutter/material.dart' hide Text;
import '../i18n.dart' show Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../gen.dart' show gAlert, gConfirm, gToast;
import 'backend.dart';
import 'dept_space.dart' show DeptCall, DeptData, DeptShell, Json, deptCallProvider, deptErrorText, deptList, deptMap;
import 'tp_ui.dart';

/// Page officielle du département et publications avec validation (lot département).
/// Les droits sont vérifiés par le serveur (migration 20261209120000) : un département ne lit ni n'écrit jamais un autre département.

const _kinds = {'news': 'Actualité', 'event': 'Événement', 'project': 'Projet étudiant', 'innovation': 'Innovation', 'publication': 'Publication scientifique', 'opportunity': 'Opportunité', 'collaboration': 'Collaboration', 'official': 'Information officielle'};
const _statuses = {'draft': 'Brouillon', 'pending': 'En attente de validation', 'published': 'Publiée', 'refused': 'Refusée', 'archived': 'Archivée'};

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
              if (head) ...[
                const SizedBox(height: 12),
                Wrap(spacing: 10, runSpacing: 10, children: [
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
                  if (p['status'] == 'verified')
                    TpButton(p['public_page'] == true ? 'Masquer la page publique' : 'Activer la page publique', () async {
                      final on = p['public_page'] != true;
                      if (on && !await gConfirm(context, 'Activer la page publique ?', 'La présentation et les publications « publiées » seront visibles par tous.')) return;
                      if (!context.mounted) return;
                      await _call(context, ref, 'dept_page_publish', {'p_dept': dept, 'p_public': on}, ok: on ? 'Page publique activée' : 'Page publique masquée');
                    }, compact: true),
                  if (p['public_page'] == true) TpButton('Voir la page', () => context.push('/departements/$dept'), dark: false, compact: true),
                ]),
              ],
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
                    Wrap(spacing: 8, children: [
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

  Future<void> _edit(BuildContext context, WidgetRef ref) async {
    final v = await _ask(context, 'Nouvelle publication', [
      ('kind', 'Type (news, event, project, innovation, publication, opportunity, collaboration, official)', lines: 1, initial: 'news'),
      ('title', 'Titre *', lines: 1, initial: ''),
      ('body', 'Texte', lines: 5, initial: ''),
    ], ok: head ? 'Publier' : 'Proposer');
    if (v == null || !context.mounted) return;
    if (v['title']!.length < 3) {
      await gAlert(context, 'Titre manquant', 'Indiquez un titre d’au moins 3 caractères.');
      return;
    }
    await _call(context, ref, 'dept_post_save', {'p_dept': dept, 'p_id': null, 'p': v, 'p_submit': true}, ok: head && v['kind'] != 'official' ? 'Publication publiée' : 'Publication envoyée pour validation');
  }
}

class _Contributors extends ConsumerWidget {
  const _Contributors(this.dept);
  final String dept;
  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        tpSection('Contributeurs', hint: 'Des personnes de votre département autorisées à proposer des publications (vous les validez).'),
        DeptData(DeptCall('dept_contributors_list', {'p_dept': dept}), (d) {
          final rows = deptList(d);
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (final x in rows)
              TpCard(child: Row(children: [
                Expanded(child: Text('${x['name']}', style: tpSt(14, w: FontWeight.w700))),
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

/// Route /departements/:id : page publique officielle d'un département (vérifié, page activée).
class DepartmentPublicScreen extends StatelessWidget {
  const DepartmentPublicScreen({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context) => TpPage(title: 'Département', children: [
        DeptData(DeptCall('dept_page_public', {'p_dept': id}), (d) {
          final p = deptMap(d);
          if (p.isEmpty) return const TpEmpty(title: 'Page introuvable', text: 'Ce département n’a pas de page publique active.', icon: Icons.search_off_rounded);
          final posts = deptList(p['posts']);
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${p['name']}', style: tpSt(24, w: FontWeight.w800)),
            if ('${p['institution'] ?? ''}'.isNotEmpty) Text('${p['institution']}', style: tpSt(13, c: tpGrey)),
            if ('${p['description']}'.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: Text('${p['description']}', style: tpSt(14, c: tpGrey, h: 1.5))),
            if ('${p['mission']}'.isNotEmpty) ...[tpSection('Mission'), Text('${p['mission']}', style: tpSt(14, h: 1.5))],
            if (posts.isNotEmpty) tpSection('Actualités et publications'),
            for (final x in posts)
              TpCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${x['title']}', style: tpSt(14.5, w: FontWeight.w700)),
                Text('${_kinds['${x['kind']}'] ?? x['kind']} · ${'${x['published_at']}'.split('T').first}', style: tpSt(12, c: tpGrey)),
                if ('${x['body']}'.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text('${x['body']}', style: tpSt(13))),
              ])),
            tpSection('Contact'),
            if ('${p['contact_email']}'.isNotEmpty) tpNote('${p['contact_email']}'),
            if ('${p['website']}'.isNotEmpty) tpNote('${p['website']}'),
          ]);
        }),
      ]);
}
