import 'package:flutter/material.dart' hide Text;
import '../i18n.dart' show Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../gen.dart' show gAlert, gConfirm, gToast;
import 'backend.dart';
import 'dept_space.dart' show DeptCall, DeptData, Json, deptCallProvider, deptErrorText, deptList;
import 'tp_ui.dart';

/// Espace de travail de l'enseignant (route /enseignant/travail) : sujets proposés, ressources, projets de recherche,
/// et, pour chaque encadrement accepté, réunions, documents versionnés et commentaires.
/// Les droits sont vérifiés par le serveur (migration 20261209130000) : un enseignant n'agit que sur ses contenus et ses encadrements.

const _vis = {'private': 'Privée', 'students': 'Étudiants que j’encadre', 'public': 'Publique'};
const _topicKinds = {'memoire': 'Mémoire', 'projet': 'Projet', 'recherche': 'Recherche'};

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

class TeacherWorkspaceScreen extends StatelessWidget {
  const TeacherWorkspaceScreen({super.key});
  @override
  Widget build(BuildContext context) => TpPage(title: 'Mon espace de travail', subtitle: 'Enseignant', children: const [
        _Topics(),
        _Resources(),
        _Research(),
        _Supervisions(),
      ]);
}

class _Topics extends ConsumerWidget {
  const _Topics();
  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        tpSection('Sujets proposés', hint: 'Les étudiants voient vos sujets ouverts et peuvent demander votre encadrement.'),
        TpButton('Proposer un sujet', () async {
          final v = await _ask(context, 'Nouveau sujet', [
            ('title', 'Intitulé *', lines: 1, initial: ''),
            ('description', 'Description', lines: 4, initial: ''),
            ('kind', 'Type (memoire, projet, recherche)', lines: 1, initial: 'memoire'),
          ]);
          if (v == null || !context.mounted) return;
          await _call(context, ref, 'teacher_topic_save', {'p_id': null, 'p': v}, ok: 'Sujet publié');
        }, compact: true),
        const SizedBox(height: 8),
        DeptData(const DeptCall('teacher_topics_mine'), (d) {
          final rows = deptList(d);
          if (rows.isEmpty) return tpNote('Aucun sujet proposé pour le moment.');
          return Column(children: [
            for (final t in rows)
              TpCard(child: Row(children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${t['title']}', style: tpSt(14.5, w: FontWeight.w700)),
                  Text('${_topicKinds['${t['kind']}'] ?? t['kind']} · ${t['status'] == 'open' ? 'Ouvert' : 'Fermé'}', style: tpSt(12, c: tpGrey)),
                ])),
                TextButton(
                  onPressed: () => _call(context, ref, 'teacher_topic_save', {'p_id': t['id'], 'p': {'status': t['status'] == 'open' ? 'closed' : 'open'}}, ok: t['status'] == 'open' ? 'Sujet fermé' : 'Sujet rouvert'),
                  child: Text(t['status'] == 'open' ? 'Fermer' : 'Rouvrir'),
                ),
              ])),
          ]);
        }),
      ]);
}

class _Resources extends ConsumerWidget {
  const _Resources();
  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        tpSection('Ressources pédagogiques', hint: 'Privée : vous seul. Étudiants : ceux que vous encadrez. Publique : tout le monde.'),
        TpButton('Ajouter une ressource', () async {
          final v = await _ask(context, 'Nouvelle ressource', [
            ('title', 'Titre *', lines: 1, initial: ''),
            ('url', 'Lien (document, vidéo, dépôt…)', lines: 1, initial: ''),
            ('description', 'Description', lines: 3, initial: ''),
            ('visibility', 'Visibilité (private, students, public)', lines: 1, initial: 'private'),
          ]);
          if (v == null || !context.mounted) return;
          await _call(context, ref, 'teacher_resource_save', {'p_id': null, 'p': v}, ok: 'Ressource enregistrée');
        }, compact: true),
        const SizedBox(height: 8),
        DeptData(const DeptCall('teacher_resources_mine'), (d) {
          final rows = deptList(d);
          if (rows.isEmpty) return tpNote('Aucune ressource pour le moment.');
          return Column(children: [
            for (final r in rows)
              TpCard(child: Row(children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${r['title']}', style: tpSt(14.5, w: FontWeight.w700)),
                  Text(_vis['${r['visibility']}'] ?? '${r['visibility']}', style: tpSt(12, c: tpGrey)),
                  if ('${r['url']}'.isNotEmpty) Text('${r['url']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: tpSt(12, c: tpViolet)),
                ])),
                IconButton(
                  tooltip: 'Supprimer',
                  icon: const Icon(Icons.delete_outline_rounded, size: 20),
                  onPressed: () async {
                    if (!await gConfirm(context, 'Supprimer cette ressource ?', 'Elle ne sera plus disponible.', yes: 'Supprimer')) return;
                    if (!context.mounted) return;
                    await _call(context, ref, 'teacher_resource_delete', {'p_id': r['id']}, ok: 'Ressource supprimée');
                  },
                ),
              ])),
          ]);
        }),
      ]);
}

class _Research extends ConsumerWidget {
  const _Research();
  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        tpSection('Projets de recherche', hint: 'Un projet reste privé tant que vous ne le rendez pas public.'),
        TpButton('Nouveau projet de recherche', () async {
          final v = await _ask(context, 'Projet de recherche', [
            ('title', 'Intitulé *', lines: 1, initial: ''),
            ('summary', 'Résumé', lines: 4, initial: ''),
            ('partner', 'Partenaire (laboratoire, entreprise…)', lines: 1, initial: ''),
            ('visibility', 'Visibilité (private, public)', lines: 1, initial: 'private'),
          ]);
          if (v == null || !context.mounted) return;
          await _call(context, ref, 'teacher_research_save', {'p_id': null, 'p': v}, ok: 'Projet enregistré');
        }, dark: false, compact: true),
        const SizedBox(height: 8),
        DeptData(const DeptCall('teacher_research_mine'), (d) {
          final rows = deptList(d);
          if (rows.isEmpty) return tpNote('Aucun projet de recherche pour le moment.');
          return Column(children: [
            for (final r in rows)
              TpCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${r['title']}', style: tpSt(14.5, w: FontWeight.w700)),
                Text('${const {'ongoing': 'En cours', 'done': 'Terminé', 'paused': 'En pause'}['${r['status']}'] ?? r['status']} · ${r['visibility'] == 'public' ? 'Public' : 'Privé'}${'${r['partner']}'.isEmpty ? '' : ' · ${r['partner']}'}', style: tpSt(12, c: tpGrey)),
                if ('${r['summary']}'.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text('${r['summary']}', style: tpSt(13))),
              ])),
          ]);
        }),
      ]);
}

class _Supervisions extends StatelessWidget {
  const _Supervisions();
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        tpSection('Encadrements en cours', hint: 'Réunions, documents et corrections de chaque étudiant encadré.'),
        DeptData(const DeptCall('supervision_list'), (d) {
          final rows = deptList(d).where((s) => s['status'] == 'accepted').toList();
          if (rows.isEmpty) return tpNote('Aucun encadrement accepté pour le moment.');
          return Column(children: [for (final s in rows) _Supervision(s)]);
        }),
      ]);
}

class _Supervision extends ConsumerWidget {
  const _Supervision(this.s);
  final Json s;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = '${s['id']}';
    return TpCard(
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        title: Text('${s['other']}', style: tpSt(14.5, w: FontWeight.w700)),
        subtitle: Text('${s['topic']}', style: tpSt(12, c: tpGrey)),
        children: [
          Align(alignment: Alignment.centerLeft, child: Text('Réunions', style: tpSt(13, w: FontWeight.w700))),
          DeptData(DeptCall('supervision_meetings_list', {'p_sup': id}), (d) {
            final rows = deptList(d);
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (final m in rows)
                Row(children: [
                  Expanded(child: Text('${'${m['scheduled_at']}'.replaceFirst('T', ' ').split('.').first} · ${m['place']} · ${const {'proposed': 'Proposée', 'confirmed': 'Confirmée', 'cancelled': 'Annulée'}['${m['status']}']}', style: tpSt(12.5))),
                  if (m['status'] == 'proposed' && m['mine'] != true) ...[
                    TextButton(onPressed: () => _call(context, ref, 'supervision_meeting_respond', {'p_id': m['id'], 'p_confirm': true}, ok: 'Réunion confirmée'), child: const Text('Confirmer')),
                    TextButton(onPressed: () => _call(context, ref, 'supervision_meeting_respond', {'p_id': m['id'], 'p_confirm': false}, ok: 'Réunion refusée'), child: const Text('Refuser')),
                  ],
                ]),
              TextButton(
                onPressed: () async {
                  final v = await _ask(context, 'Proposer une réunion', [
                    ('at', 'Date et heure (AAAA-MM-JJ HH:MM) *', lines: 1, initial: ''),
                    ('place', 'Lieu ou lien', lines: 1, initial: ''),
                    ('agenda', 'Ordre du jour', lines: 2, initial: ''),
                  ], ok: 'Proposer');
                  if (v == null || !context.mounted) return;
                  final at = DateTime.tryParse(v['at']!.replaceFirst(' ', 'T'));
                  if (at == null) {
                    await gAlert(context, 'Date invalide', 'Écrivez la date ainsi : 2026-12-20 14:30');
                    return;
                  }
                  await _call(context, ref, 'supervision_meeting_propose', {'p_sup': id, 'p_at': at.toUtc().toIso8601String(), 'p_place': v['place'], 'p_agenda': v['agenda']}, ok: 'Réunion proposée');
                },
                child: const Text('Proposer une réunion'),
              ),
            ]);
          }),
          const Divider(),
          Align(alignment: Alignment.centerLeft, child: Text('Documents et corrections', style: tpSt(13, w: FontWeight.w700))),
          DeptData(DeptCall('supervision_documents_list', {'p_sup': id}), (d) {
            final rows = deptList(d);
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (final x in rows)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${x['title']} · version ${x['version']} · ${x['author']}', style: tpSt(13, w: FontWeight.w600)),
                    if ('${x['url']}'.isNotEmpty) Text('${x['url']}', style: tpSt(12, c: tpViolet)),
                    if ('${x['note']}'.isNotEmpty) Text('${x['note']}', style: tpSt(12.5, c: tpGrey)),
                    for (final c in deptList(x['comments'])) Padding(padding: const EdgeInsets.only(left: 12, top: 2), child: Text('${c['author']} : ${c['body']}', style: tpSt(12.5))),
                    TextButton(
                      onPressed: () async {
                        final v = await _ask(context, 'Commenter ou corriger', [('body', 'Commentaire', lines: 3, initial: '')], ok: 'Envoyer');
                        if (v == null || !context.mounted) return;
                        await _call(context, ref, 'supervision_comment_add', {'p_doc': x['id'], 'p_body': v['body']}, ok: 'Commentaire ajouté');
                      },
                      child: const Text('Commenter'),
                    ),
                  ]),
                ),
              TextButton(
                onPressed: () async {
                  final v = await _ask(context, 'Ajouter un document (nouvelle version si le titre existe)', [
                    ('title', 'Titre *', lines: 1, initial: ''),
                    ('url', 'Lien du document', lines: 1, initial: ''),
                    ('note', 'Note', lines: 2, initial: ''),
                  ]);
                  if (v == null || !context.mounted) return;
                  await _call(context, ref, 'supervision_document_add', {'p_sup': id, 'p_title': v['title'], 'p_url': v['url'], 'p_note': v['note']}, ok: 'Document ajouté');
                },
                child: const Text('Ajouter un document'),
              ),
            ]);
          }),
        ],
      ),
    );
  }
}
