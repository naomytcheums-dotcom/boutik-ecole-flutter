import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart' hide Text;
import '../i18n.dart' show Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../gen.dart' show gAlert, gConfirm, gToast;
import 'backend.dart';
import 'dept_space.dart' show DeptCall, DeptData, Json, deptCallProvider, deptErrorText, deptList;
import 'share.dart' show openUrl;
import 'teacher_academic.dart' show EvaluationsPanel, OfferSessions;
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

Future<Map<String, String>?> _ask(BuildContext context, String title, List<(String key, String label, {int lines, String initial})> fields,
    {String ok = 'Enregistrer', Map<String, Map<String, String>> choices = const {}}) {
  final ctl = {for (final f in fields) f.$1: TextEditingController(text: f.initial)};
  Widget field((String, String, {int lines, String initial}) f) {
    final options = choices[f.$1];
    if (options == null) return TpField(f.$2, ctl[f.$1]!, lines: f.lines);
    final c = ctl[f.$1]!;
    if (!options.containsKey(c.text)) c.text = options.keys.first;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: DropdownButtonFormField<String>(
        isExpanded: true,
        initialValue: c.text,
        decoration: InputDecoration(label: Text(f.$2)),
        items: [for (final o in options.entries) DropdownMenuItem(value: o.key, child: Text(o.value, overflow: TextOverflow.ellipsis))],
        onChanged: (v) => c.text = v ?? c.text,
      ),
    );
  }

  return showDialog<Map<String, String>>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: SizedBox(width: 420, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [for (final f in fields) field(f)]))),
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
        _Offers(),
        _Notebook(),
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
            ('visibility', 'Visibilité', lines: 1, initial: 'private'),
          ], choices: const {'visibility': _vis});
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

class _Supervision extends StatelessWidget {
  const _Supervision(this.s);
  final Json s;
  @override
  Widget build(BuildContext context) => TpCard(
        child: ExpansionTile(
          tilePadding: EdgeInsets.zero,
          title: Text('${s['other']}', style: tpSt(14.5, w: FontWeight.w700)),
          subtitle: Text('${s['topic']}', style: tpSt(12, c: tpGrey)),
          children: [SupervisionExchanges(id: '${s['id']}', asTeacher: true)],
        ),
      );
}

/// Réunions, documents, fichiers et corrections d'un encadrement : le même contenu pour l'enseignant et pour l'étudiant concerné.
/// Le serveur refuse toute autre personne.
class SupervisionExchanges extends ConsumerWidget {
  const SupervisionExchanges({super.key, required this.id, this.asTeacher = false});
  final String id;
  final bool asTeacher;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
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
                    if ('${x['file_path'] ?? ''}'.isNotEmpty)
                      TextButton.icon(
                        onPressed: () async {
                          final u = await Backend.signedFileUrl('supervision-files', '${x['file_path']}');
                          if (!context.mounted) return;
                          if (u == null) {
                            gToast(context, 'Fichier indisponible pour le moment.');
                            return;
                          }
                          await openUrl(context, u);
                        },
                        icon: const Icon(Icons.attach_file_rounded, size: 18),
                        label: Text('${x['file_name'] ?? 'Fichier joint'}'),
                      ),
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
              TextButton.icon(
                onPressed: () => _uploadDocument(context, ref, id),
                icon: const Icon(Icons.upload_file_rounded, size: 18),
                label: const Text('Envoyer un fichier'),
              ),
            ]);
          }),
          const Divider(),
          EvaluationsPanel(supervisionId: id, asTeacher: asTeacher),
    ]);
  }
}

/// Sur la page d'un enseignant : ses sujets ouverts et les ressources que la personne connectée a le droit de voir.
class TeacherOpenContent extends StatelessWidget {
  const TeacherOpenContent({super.key, required this.teacherId, this.onAsk});
  final String teacherId;

  /// Demande d'encadrement sur un sujet (proposée aux étudiants seulement).
  final void Function(String topic)? onAsk;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        DeptData(DeptCall('teacher_topics_open', {'p_teacher': teacherId}), (d) {
          final rows = deptList(d);
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            tpSection('Sujets proposés'),
            if (rows.isEmpty) tpNote('Aucun sujet ouvert pour le moment.'),
            for (final t in rows)
              TpCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${t['title']}', style: tpSt(14.5, w: FontWeight.w700)),
                Text(_topicKinds['${t['kind']}'] ?? '${t['kind']}', style: tpSt(12, c: tpGrey)),
                if ('${t['description'] ?? ''}'.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text('${t['description']}', style: tpSt(13))),
                if (onAsk != null) TextButton(onPressed: () => onAsk!('${t['title']}'), child: const Text('Demander ce sujet')),
              ])),
          ]);
        }),
        DeptData(DeptCall('teacher_resources_visible', {'p_teacher': teacherId}), (d) {
          final rows = deptList(d);
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            tpSection('Ressources pédagogiques'),
            if (rows.isEmpty) tpNote('Aucune ressource accessible pour le moment.'),
            for (final r in rows)
              TpCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${r['title']}', style: tpSt(14.5, w: FontWeight.w700)),
                if (r['visibility'] == 'students') Text('Réservée aux étudiants encadrés', style: tpSt(12, c: tpGrey)),
                if ('${r['description'] ?? ''}'.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text('${r['description']}', style: tpSt(13))),
                if ('${r['url'] ?? ''}'.isNotEmpty) TextButton(onPressed: () => openUrl(context, '${r['url']}'), child: const Text('Ouvrir')),
              ])),
          ]);
        }),
      ]);
}

const _offerKinds = {'mentoring': 'Mentorat entrepreneurial', 'expertise': 'Prestation d’expertise', 'training': 'Formation ou masterclass'};
const _offerModes = {'online': 'En ligne', 'onsite': 'Sur place', 'both': 'En ligne ou sur place'};

String _price(Object? v) => v == null ? 'Prix à discuter' : '$v FCFA';

/// Offres de l'enseignant : mentorat, expertise, formations. Les demandes arrivent par notification et se traitent ici.
class _Offers extends ConsumerWidget {
  const _Offers();
  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        tpSection('Mes offres', hint: 'Mentorat entrepreneurial, prestations d’expertise, formations. Elles sont visibles des comptes connectés.'),
        TpButton('Publier une offre', () async {
          final v = await _ask(context, 'Nouvelle offre', [
            ('kind', 'Type', lines: 1, initial: 'mentoring'),
            ('title', 'Titre *', lines: 1, initial: ''),
            ('description', 'Description', lines: 4, initial: ''),
            ('price_fcfa', 'Prix en FCFA (vide = à discuter)', lines: 1, initial: ''),
            ('mode', 'Mode', lines: 1, initial: 'online'),
          ], choices: const {'kind': _offerKinds, 'mode': _offerModes});
          if (v == null || !context.mounted) return;
          await _call(context, ref, 'teacher_offer_save', {'p_id': null, 'p': v}, ok: 'Offre publiée');
        }, compact: true),
        const SizedBox(height: 8),
        DeptData(const DeptCall('teacher_offers_mine'), (d) {
          final rows = deptList(d);
          if (rows.isEmpty) return tpNote('Aucune offre pour le moment.');
          return Column(children: [
            for (final o in rows)
              TpCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${o['title']}', style: tpSt(14.5, w: FontWeight.w700)),
                  Text('${_offerKinds['${o['kind']}'] ?? o['kind']} · ${_offerModes['${o['mode']}'] ?? o['mode']} · ${_price(o['price_fcfa'])} · ${o['status'] == 'published' ? 'Publiée' : 'Fermée'}', style: tpSt(12, c: tpGrey)),
                  OfferSessions(offerId: '${o['id']}', mine: true),
                  Wrap(spacing: 8, children: [
                    TextButton(onPressed: () => _requests(context, ref, '${o['id']}'), child: Text('Demandes (${o['requests']})')),
                    TextButton(onPressed: () => context.push('/prestations'), child: const Text('Suivi des prestations')),
                    if (o['status'] == 'published') TextButton(onPressed: () => _call(context, ref, 'teacher_offer_close', {'p_id': o['id']}, ok: 'Offre fermée'), child: const Text('Fermer')),
                  ]),
                ]),
              ),
          ]);
        }),
      ]);

  Future<void> _requests(BuildContext context, WidgetRef ref, String offer) async {
    final r = await Backend.rpc('teacher_offer_requests_list', {'p_offer': offer});
    if (!context.mounted) return;
    if (r.error != null) {
      await gAlert(context, 'Action refusée', deptErrorText(r.error!));
      return;
    }
    final rows = deptList(r.data);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Demandes reçues'),
        content: SizedBox(
          width: 420,
          child: rows.isEmpty
              ? const Text('Aucune demande pour le moment.')
              : SingleChildScrollView(
                  child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                    for (final q in rows)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${q['requester']}', style: tpSt(14, w: FontWeight.w700)),
                          if ('${q['message']}'.isNotEmpty) Text('${q['message']}', style: tpSt(13, c: tpGrey)),
                          if (q['status'] == 'pending')
                            Wrap(spacing: 8, children: [
                              TextButton(onPressed: () async { Navigator.pop(ctx); await _call(context, ref, 'teacher_offer_request_decide', {'p_request': q['id'], 'p_accept': true}, ok: 'Demande acceptée'); }, child: const Text('Accepter')),
                              TextButton(onPressed: () async { Navigator.pop(ctx); await _call(context, ref, 'teacher_offer_request_decide', {'p_request': q['id'], 'p_accept': false}, ok: 'Demande refusée'); }, child: const Text('Refuser')),
                            ])
                          else
                            Text(q['status'] == 'accepted' ? 'Acceptée' : 'Refusée', style: tpSt(12, c: tpGrey)),
                        ]),
                      ),
                  ]),
                ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Fermer'))],
      ),
    );
  }
}

/// Carnet privé d'idées et d'inventions : jamais visible des autres.
class _Notebook extends ConsumerWidget {
  const _Notebook();
  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        tpSection('Carnet d’idées et d’inventions', hint: 'Privé : vous seul pouvez lire ces notes.'),
        TpButton('Nouvelle note', () async {
          final v = await _ask(context, 'Nouvelle note', [
            ('kind', 'Type', lines: 1, initial: 'idea'),
            ('title', 'Titre *', lines: 1, initial: ''),
            ('body', 'Contenu', lines: 6, initial: ''),
          ], choices: const {'kind': {'idea': 'Idée', 'invention': 'Invention'}});
          if (v == null || !context.mounted) return;
          await _call(context, ref, 'teacher_note_save', {'p_id': null, 'p': v}, ok: 'Note enregistrée');
        }, compact: true),
        const SizedBox(height: 8),
        DeptData(const DeptCall('teacher_notes_mine'), (d) {
          final rows = deptList(d);
          if (rows.isEmpty) return tpNote('Aucune note pour le moment.');
          return Column(children: [
            for (final n in rows)
              TpCard(child: Row(children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${n['title']}', style: tpSt(14.5, w: FontWeight.w700)),
                  TextButton(onPressed: () => context.push('/carnet/${n['id']}'), child: const Text('Versions, preuves et coauteurs')),
                  Text(n['kind'] == 'invention' ? 'Invention' : 'Idée', style: tpSt(12, c: tpGrey)),
                  if ('${n['body']}'.isNotEmpty) Text('${n['body']}', maxLines: 3, overflow: TextOverflow.ellipsis, style: tpSt(13, c: tpGrey)),
                ])),
                IconButton(
                  tooltip: 'Modifier (nouvelle version)',
                  icon: const Icon(Icons.edit_outlined, size: 20),
                  onPressed: () async {
                    final v = await _ask(context, 'Modifier la note', [
                      ('title', 'Titre *', lines: 1, initial: '${n['title']}'),
                      ('body', 'Contenu', lines: 6, initial: '${n['body']}'),
                    ]);
                    if (v == null || !context.mounted) return;
                    await _call(context, ref, 'teacher_note_save', {'p_id': n['id'], 'p': {...v, 'kind': n['kind']}}, ok: 'Nouvelle version enregistrée');
                  },
                ),
                IconButton(
                  tooltip: 'Supprimer',
                  icon: const Icon(Icons.delete_outline_rounded, size: 20),
                  onPressed: () async {
                    if (!await gConfirm(context, 'Supprimer cette note ?', 'Cette action est définitive.')) return;
                    if (!context.mounted) return;
                    await _call(context, ref, 'teacher_note_delete', {'p_id': n['id']}, ok: 'Note supprimée');
                  },
                ),
              ])),
          ]);
        }),
      ]);
}

/// Route /enseignants/offres : offres des enseignants validés (mentorat, expertise, formations), avec envoi d'une demande.
class TeacherOffersPublicScreen extends ConsumerWidget {
  const TeacherOffersPublicScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => TpPage(title: 'Offres des enseignants', subtitle: 'Mentorat, expertise, formations', children: [
        DeptData(const DeptCall('teacher_offers_public', {'p_teacher': null, 'p_kind': ''}), (d) {
          final rows = deptList(d);
          if (rows.isEmpty) return tpNote('Aucune offre publiée pour le moment.');
          return Column(children: [
            for (final o in rows)
              TpCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${o['title']}', style: tpSt(15, w: FontWeight.w800)),
                  Text('${o['teacher']} · ${_offerKinds['${o['kind']}'] ?? o['kind']} · ${_offerModes['${o['mode']}'] ?? o['mode']} · ${_price(o['price_fcfa'])}', style: tpSt(12, c: tpGrey)),
                  if ('${o['description']}'.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text('${o['description']}', style: tpSt(13))),
                  OfferSessions(offerId: '${o['id']}'),
                  const SizedBox(height: 8),
                  if (o['requested'] == true)
                    Text('Demande envoyée', style: tpSt(12.5, w: FontWeight.w700, c: tpGrey))
                  else
                    TpButton('Envoyer une demande', () async {
                      final v = await _ask(context, 'Votre demande', [('message', 'Message (facultatif)', lines: 3, initial: '')], ok: 'Envoyer');
                      if (v == null || !context.mounted) return;
                      await _call(context, ref, 'teacher_offer_request', {'p_offer': o['id'], 'p_message': v['message']}, ok: 'Demande envoyée');
                    }, compact: true),
                ]),
              ),
          ]);
        }),
      ]);
}

const _docMimes = {
  'jpg': 'image/jpeg',
  'jpeg': 'image/jpeg',
  'png': 'image/png',
  'webp': 'image/webp',
  'pdf': 'application/pdf',
  'doc': 'application/msword',
  'docx': 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
  'txt': 'text/plain',
};

/// Choix du fichier (remplacé dans les tests).
Future<PlatformFile?> Function() teacherPickFile = () async {
  final r = await FilePicker.pickFiles();
  return r.isEmpty ? null : r.first;
};

/// Dépose un fichier dans le dossier de l'encadrement puis l'enregistre comme nouveau document (ou nouvelle version).
Future<void> _uploadDocument(BuildContext context, WidgetRef ref, String sup) async {
  final f = await teacherPickFile();
  if (f == null || !context.mounted) return;
  final dot = f.name.lastIndexOf('.');
  final ext = dot < 0 ? '' : f.name.substring(dot + 1).toLowerCase();
  final mime = _docMimes[ext];
  if (mime == null) {
    gToast(context, 'Format non accepté : PDF, Word, texte ou image.');
    return;
  }
  final v = await _ask(context, 'Document à envoyer', [
    ('title', 'Titre * (même titre = nouvelle version)', lines: 1, initial: dot > 0 ? f.name.substring(0, dot) : f.name),
    ('note', 'Note', lines: 2, initial: ''),
  ], ok: 'Envoyer');
  if (v == null || !context.mounted) return;
  final bytes = await f.readAsBytes();
  if (bytes.length > 15 * 1024 * 1024) {
    if (context.mounted) gToast(context, 'Fichier trop lourd : 15 Mo au plus.');
    return;
  }
  final safe = f.name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
  final path = '$sup/${DateTime.now().millisecondsSinceEpoch}-$safe';
  final err = await Backend.uploadFile('supervision-files', path, bytes, mime);
  if (!context.mounted) return;
  if (err != null) {
    await gAlert(context, 'Envoi impossible', err);
    return;
  }
  await _call(context, ref, 'supervision_document_add', {'p_sup': sup, 'p_title': v['title'], 'p_url': '', 'p_note': v['note'], 'p_path': path, 'p_file_name': f.name}, ok: 'Document envoyé');
}
