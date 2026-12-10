import 'package:flutter/material.dart' hide Text;
import '../i18n.dart' show Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../gen.dart' show gAlert, gConfirm, gToast;
import 'backend.dart';
import 'dept_space.dart' show DeptCall, DeptData, Json, deptCallProvider, deptErrorText, deptInt, deptList, deptMap;
import 'share.dart' show openUrl;
import 'teacher_workspace.dart' show TeacherOpenContent, teacherPickFile;
import 'tp_ui.dart';

/// Compléments de l'enseignant (migration 20261210030000) : tableau de bord et agenda, recherche et laboratoire, entreprises et investisseurs,
/// soutenances et jurys, prestations et séances, carnet versionné, profil académique public. Les droits sont vérifiés par le serveur.

const _pubKinds = {'article': 'Article', 'communication': 'Communication', 'book': 'Livre', 'chapter': 'Chapitre', 'patent': 'Brevet', 'report': 'Rapport'};
const _pubStages = {'in_progress': 'En préparation', 'submitted': 'Soumise', 'published': 'Parue'};
const _visibility = {'public': 'Publique', 'private': 'Privée'};
const _protoStages = {'idea': 'Idée', 'design': 'Conception', 'prototype': 'Prototype', 'testing': 'Essais', 'transfer': 'Transfert'};
const _partnerStatuses = {'proposed': 'Proposée', 'accepted': 'Acceptée', 'declined': 'Refusée', 'ended': 'Terminée'};
const _juryRoles = {'president': 'Président du jury', 'rapporteur': 'Rapporteur', 'examiner': 'Examinateur'};
const _juryStatuses = {'invited': 'Invitation envoyée', 'accepted': 'Présence confirmée', 'declined': 'Invitation refusée'};
const _defenseStatuses = {'planned': 'Programmée', 'held': 'Tenue', 'cancelled': 'Annulée'};
const _progress = {'todo': 'À démarrer', 'in_progress': 'En cours', 'delivered': 'Livrée', 'closed': 'Clôturée'};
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

/// Petite fenêtre de saisie ; les clés présentes dans [choices] sont des listes à choisir.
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

DateTime? _parseWhen(String s) => DateTime.tryParse(s.trim().replaceFirst(' ', 'T'));
String _when(Object? iso) {
  final d = DateTime.tryParse('$iso')?.toLocal();
  if (d == null) return '';
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.day)}/${two(d.month)}/${d.year} ${two(d.hour)}:${two(d.minute)}';
}

Widget _chip(String t) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(color: tpViolet.withValues(alpha: .12), borderRadius: BorderRadius.circular(100)),
      child: Text(t, style: tpSt(11.5, w: FontWeight.w700, c: tpViolet)),
    );

Widget _title(String t, [String? chip]) => Row(children: [Expanded(child: Text(t, style: tpSt(14.5, w: FontWeight.w700))), if (chip != null) _chip(chip)]);
Widget _sub(String t) => t.isEmpty ? const SizedBox.shrink() : Padding(padding: const EdgeInsets.only(top: 3), child: Text(t, style: tpSt(12.5, c: tpGrey)));
Widget _link(BuildContext context, Object? url) => '${url ?? ''}'.isEmpty ? const SizedBox.shrink() : TextButton(onPressed: () => openUrl(context, '$url'), child: const Text('Ouvrir le lien'));

Widget _facts(Json f) => tpGrid([
      for (final i in const [
        ('supervisions_running', 'Encadrements en cours'),
        ('supervisions_ended', 'Encadrements terminés'),
        ('juries', 'Jurys tenus'),
        ('defenses_organised', 'Soutenances organisées'),
        ('sessions_done', 'Séances données'),
        ('collaborations', 'Collaborations'),
      ])
        TpCard(margin: const EdgeInsets.only(bottom: 8), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('${deptInt(f[i.$1])}', style: tpSt(22, w: FontWeight.w800)), Text(i.$2, style: tpSt(12, c: tpGrey))])),
    ], minWidth: 150);

/// Route /enseignant/tableau : ce qui attend une réponse, les prochaines dates et l'accès à chaque module.
class TeacherHomeScreen extends StatelessWidget {
  const TeacherHomeScreen({super.key});
  @override
  Widget build(BuildContext context) => TpPage(title: 'Tableau de bord', subtitle: 'Enseignant', children: [
        DeptData(const DeptCall('teacher_dashboard'), (d) {
          final m = deptMap(d);
          const waiting = [
            ('supervision_requests', 'demande(s) d’encadrement', '/enseignant'),
            ('offer_requests', 'demande(s) sur vos offres', '/enseignant/travail'),
            ('partner_requests', 'proposition(s) de collaboration', '/collaborations-enseignants'),
            ('jury_invitations', 'invitation(s) à un jury', '/soutenances'),
          ];
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            tpSection('À traiter'),
            if (waiting.every((w) => deptInt(m[w.$1]) == 0)) tpNote('Rien n’attend votre réponse.'),
            for (final w in waiting)
              if (deptInt(m[w.$1]) > 0) TpCard(onTap: () => context.push(w.$3), child: _title('${deptInt(m[w.$1])} ${w.$2}')),
            tpSection('Votre activité', hint: 'Chiffres calculés sur les données enregistrées.'),
            _facts(m),
          ]);
        }),
        tpSection('Agenda'),
        const AgendaList(),
        tpSection('Modules'),
        for (final l in const [
          ('Sujets, ressources, offres, carnet et encadrements', '/enseignant/travail'),
          ('Publications, laboratoire et expertise', '/enseignant/recherche'),
          ('Entreprises et investisseurs', '/collaborations-enseignants'),
          ('Soutenances et jurys', '/soutenances'),
          ('Prestations et séances', '/prestations'),
        ])
          TpCard(onTap: () => context.push(l.$2), child: _title(l.$1)),
        TpCard(onTap: () => context.push('/enseignants/${Backend.userId}/profil'), child: _title('Mon profil académique public')),
      ]);
}

class AgendaList extends StatelessWidget {
  const AgendaList({super.key});
  @override
  Widget build(BuildContext context) => DeptData(const DeptCall('teacher_agenda'), (d) {
        final rows = deptList(d);
        if (rows.isEmpty) return tpNote('Aucune date à venir.');
        return Column(children: [
          for (final x in rows) TpCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [_title('${x['title']}', '${x['kind']}'), _sub([_when(x['at']), '${x['place']}'].where((e) => e.isNotEmpty).join(' · '))])),
        ]);
      });
}

/// Route /enseignant/recherche : publications scientifiques, prototypes du laboratoire, domaines d'expertise.
class TeacherResearchLabScreen extends ConsumerWidget {
  const TeacherResearchLabScreen({super.key});

  Future<void> _publication(BuildContext context, WidgetRef ref, [Json? o]) async {
    final v = await _ask(context, o == null ? 'Nouvelle publication scientifique' : 'Modifier la publication', [
      ('kind', 'Type', lines: 1, initial: '${o?['kind'] ?? 'article'}'),
      ('title', 'Titre *', lines: 2, initial: '${o?['title'] ?? ''}'),
      ('authors', 'Auteurs', lines: 1, initial: '${o?['authors'] ?? ''}'),
      ('venue', 'Revue, conférence ou éditeur', lines: 1, initial: '${o?['venue'] ?? ''}'),
      ('year', 'Année', lines: 1, initial: '${o?['year'] ?? ''}'),
      ('link', 'Lien (https://…)', lines: 1, initial: '${o?['link'] ?? ''}'),
      ('abstract', 'Résumé', lines: 4, initial: '${o?['abstract'] ?? ''}'),
      ('stage', 'État', lines: 1, initial: '${o?['stage'] ?? 'published'}'),
      ('visibility', 'Visibilité', lines: 1, initial: '${o?['visibility'] ?? 'public'}'),
    ], choices: {'kind': _pubKinds, 'stage': _pubStages, 'visibility': _visibility});
    if (v == null || !context.mounted) return;
    await _call(context, ref, 'teacher_publication_save', {'p_id': o?['id'], 'p': v}, ok: 'Publication enregistrée');
  }

  Future<void> _prototype(BuildContext context, WidgetRef ref, [Json? o]) async {
    final v = await _ask(context, o == null ? 'Nouveau prototype' : 'Mettre à jour le prototype', [
      ('title', 'Nom *', lines: 1, initial: '${o?['title'] ?? ''}'),
      ('description', 'Description', lines: 4, initial: '${o?['description'] ?? ''}'),
      ('stage', 'Étape', lines: 1, initial: '${o?['stage'] ?? 'idea'}'),
      ('visibility', 'Visibilité', lines: 1, initial: '${o?['visibility'] ?? 'private'}'),
      ('entry', 'Ajouter une note au journal', lines: 2, initial: ''),
    ], choices: {'stage': _protoStages, 'visibility': _visibility});
    if (v == null || !context.mounted) return;
    await _call(context, ref, 'teacher_prototype_save', {'p_id': o?['id'], 'p': v}, ok: 'Prototype enregistré');
  }

  Future<void> _expertise(BuildContext context, WidgetRef ref, [Json? o]) async {
    final v = await _ask(context, 'Domaine d’expertise', [
      ('domain', 'Domaine *', lines: 1, initial: '${o?['domain'] ?? ''}'),
      ('description', 'Description', lines: 3, initial: '${o?['description'] ?? ''}'),
      ('proof_link', 'Lien justificatif (https://…)', lines: 1, initial: '${o?['proof_link'] ?? ''}'),
    ]);
    if (v == null || !context.mounted) return;
    await _call(context, ref, 'teacher_expertise_save', {'p_id': o?['id'], 'p': v}, ok: 'Domaine enregistré');
  }

  Widget _actions(BuildContext context, WidgetRef ref, String table, Json x, VoidCallback edit) => Wrap(spacing: 8, children: [
        TextButton(onPressed: edit, child: const Text('Modifier')),
        TextButton(
          onPressed: () async {
            if (!await gConfirm(context, 'Supprimer ?', 'Cet élément sera retiré.', yes: 'Supprimer')) return;
            if (!context.mounted) return;
            await _call(context, ref, 'teacher_item_delete', {'p_table': table, 'p_id': x['id']}, ok: 'Supprimé');
          },
          child: const Text('Supprimer'),
        ),
      ]);

  @override
  Widget build(BuildContext context, WidgetRef ref) => TpPage(title: 'Recherche et innovation', subtitle: 'Publications, laboratoire, expertise', children: [
        DeptData(const DeptCall('teacher_lab_mine'), (d) {
          final m = deptMap(d);
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            tpSection('Publications scientifiques'),
            TpButton('Ajouter une publication', () => _publication(context, ref), compact: true),
            const SizedBox(height: 8),
            if (deptList(m['publications']).isEmpty) tpNote('Aucune publication enregistrée.'),
            for (final x in deptList(m['publications']))
              TpCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _title('${x['title']}', _pubStages['${x['stage']}']),
                _sub([_pubKinds['${x['kind']}'] ?? '', '${x['authors']}', '${x['venue']}', '${x['year'] ?? ''}', _visibility['${x['visibility']}'] ?? ''].where((e) => e.isNotEmpty).join(' · ')),
                _link(context, x['link']),
                _actions(context, ref, 'publication', x, () => _publication(context, ref, x)),
              ])),
            tpSection('Laboratoire et prototypes', hint: 'Privé par défaut.'),
            TpButton('Ajouter un prototype', () => _prototype(context, ref), compact: true),
            const SizedBox(height: 8),
            if (deptList(m['prototypes']).isEmpty) tpNote('Aucun prototype.'),
            for (final x in deptList(m['prototypes']))
              TpCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _title('${x['title']}', _protoStages['${x['stage']}']),
                _sub(_visibility['${x['visibility']}'] ?? ''),
                _sub('${x['description']}'),
                for (final j in deptList(x['journal'])) _sub('${_when(j['at'])} : ${j['text']}'),
                _actions(context, ref, 'prototype', x, () => _prototype(context, ref, x)),
              ])),
            tpSection('Expertise'),
            TpButton('Ajouter un domaine', () => _expertise(context, ref), compact: true),
            const SizedBox(height: 8),
            if (deptList(m['expertise']).isEmpty) tpNote('Aucun domaine déclaré.'),
            for (final x in deptList(m['expertise']))
              TpCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _title('${x['domain']}'),
                _sub('${x['description']}'),
                _link(context, x['proof_link']),
                _actions(context, ref, 'expertise', x, () => _expertise(context, ref, x)),
              ])),
          ]);
        }),
      ]);
}

/// Route /collaborations-enseignants : propositions entre enseignants, entreprises et investisseurs validés.
class TeacherPartnersScreen extends ConsumerWidget {
  const TeacherPartnersScreen({super.key});

  Future<void> _propose(BuildContext context, WidgetRef ref) async {
    final r = await Backend.rpc('teacher_partners_search', {'p_query': ''});
    if (!context.mounted) return;
    if (r.error != null) {
      await gAlert(context, 'Recherche réservée', deptErrorText(r.error!));
      return;
    }
    final found = {for (final x in deptList(r.data)) '${x['id']}': '${x['name']} (${x['kind'] == 'investor' ? 'investisseur' : 'entreprise'})'};
    if (found.isEmpty) {
      await gAlert(context, 'Aucun partenaire', 'Aucune entreprise ni aucun investisseur validé n’est visible pour le moment.');
      return;
    }
    final v = await _ask(context, 'Proposer une collaboration', [
      ('partner', 'Partenaire', lines: 1, initial: ''),
      ('subject', 'Objet *', lines: 1, initial: ''),
      ('message', 'Message', lines: 4, initial: ''),
    ], ok: 'Envoyer', choices: {'partner': found});
    if (v == null || !context.mounted) return;
    await _call(context, ref, 'teacher_partner_propose', {'p_other': v['partner'], 'p_subject': v['subject'], 'p_message': v['message']}, ok: 'Proposition envoyée');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => TpPage(title: 'Collaborations', subtitle: 'Enseignants, entreprises, investisseurs', children: [
        TpButton('Proposer à une entreprise ou un investisseur', () => _propose(context, ref), compact: true),
        const SizedBox(height: 6),
        tpNote('Entreprise ou investisseur : proposez depuis le profil académique d’un enseignant.'),
        DeptData(const DeptCall('teacher_partners_mine'), (d) {
          final rows = deptList(d);
          if (rows.isEmpty) return tpNote('Aucune collaboration pour le moment.');
          Future<void> decide(Json x, String s) => _call(context, ref, 'teacher_partner_decide', {'p_id': x['id'], 'p_decision': s}, ok: 'Enregistré');
          return Column(children: [
            for (final x in rows)
              TpCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _title('${x['subject']}', _partnerStatuses['${x['status']}']),
                _sub('${x['other']} · ${x['kind'] == 'investor' ? 'investisseur' : 'entreprise'}'),
                _sub('${x['message']}'),
                Wrap(spacing: 8, children: [
                  if (x['can_answer'] == true) ...[
                    TextButton(onPressed: () => decide(x, 'accept'), child: const Text('Accepter')),
                    TextButton(onPressed: () => decide(x, 'decline'), child: const Text('Refuser')),
                  ],
                  if (x['status'] == 'accepted') TextButton(onPressed: () => decide(x, 'end'), child: const Text('Terminer')),
                ]),
              ])),
          ]);
        }),
      ]);
}

/// Route /soutenances : programmation, préparation, jury, notes et résultat.
class DefensesScreen extends ConsumerWidget {
  const DefensesScreen({super.key});

  Future<void> _plan(BuildContext context, WidgetRef ref) async {
    final r = await Backend.rpc('supervision_list', const <String, dynamic>{});
    if (!context.mounted) return;
    final mine = {for (final s in deptList(r.data)) if (s['as_teacher'] == true && s['status'] == 'accepted') '${s['id']}': '${s['other']} · ${s['topic']}'};
    if (mine.isEmpty) {
      await gAlert(context, 'Aucun encadrement en cours', 'Une soutenance se programme à partir d’un encadrement accepté.');
      return;
    }
    final v = await _ask(context, 'Programmer une soutenance', [
      ('sup', 'Étudiant', lines: 1, initial: ''),
      ('title', 'Intitulé *', lines: 1, initial: ''),
      ('at', 'Date et heure (AAAA-MM-JJ HH:MM) *', lines: 1, initial: ''),
      ('place', 'Lieu ou lien', lines: 1, initial: ''),
      ('preparation', 'Consignes de préparation', lines: 4, initial: ''),
    ], ok: 'Programmer', choices: {'sup': mine});
    if (v == null || !context.mounted) return;
    final at = _parseWhen(v['at']!);
    if (at == null || v['title']!.length < 3) {
      await gAlert(context, 'Informations incomplètes', 'Indiquez un intitulé et la date ainsi : 2026-12-20 14:30');
      return;
    }
    await _call(context, ref, 'defense_save', {'p_id': null, 'p_sup': v['sup'], 'p': {'title': v['title'], 'scheduled_at': at.toUtc().toIso8601String(), 'place': v['place'], 'preparation': v['preparation']}}, ok: 'Soutenance programmée');
  }

  Future<void> _invite(BuildContext context, WidgetRef ref, Json x) async {
    final r = await Backend.rpc('teacher_directory', {'p_query': ''});
    if (!context.mounted) return;
    final teachers = {for (final t in deptList(r.data)) '${t['user_id']}': '${t['name']} · ${t['department']}'};
    if (Backend.userId != null) teachers[Backend.userId!] = 'Moi';
    if (teachers.isEmpty) {
      await gAlert(context, 'Aucun enseignant', 'Aucun enseignant validé n’est visible pour le moment.');
      return;
    }
    final v = await _ask(context, 'Inviter au jury', [('member', 'Enseignant', lines: 1, initial: ''), ('role', 'Rôle', lines: 1, initial: 'examiner')], ok: 'Inviter', choices: {'member': teachers, 'role': _juryRoles});
    if (v == null || !context.mounted) return;
    await _call(context, ref, 'defense_jury_invite', {'p_defense': x['id'], 'p_member': v['member'], 'p_role': v['role']}, ok: 'Invitation envoyée');
  }

  Future<void> _score(BuildContext context, WidgetRef ref, Json x) async {
    final v = await _ask(context, 'Ma note', [('score', 'Note sur 20 *', lines: 1, initial: '${x['my_score'] ?? ''}'), ('comment', 'Appréciation', lines: 3, initial: '')]);
    if (v == null || !context.mounted) return;
    final n = num.tryParse(v['score']!.replaceAll(',', '.'));
    if (n == null) {
      await gAlert(context, 'Note invalide', 'Écrivez un nombre entre 0 et 20.');
      return;
    }
    await _call(context, ref, 'defense_score', {'p_defense': x['id'], 'p_score': n, 'p_comment': v['comment']}, ok: 'Note enregistrée');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => TpPage(title: 'Soutenances et jurys', children: [
        TpButton('Programmer une soutenance', () => _plan(context, ref), compact: true),
        const SizedBox(height: 8),
        DeptData(const DeptCall('defenses_mine'), (d) {
          final rows = deptList(d);
          if (rows.isEmpty) return tpNote('Aucune soutenance pour le moment.');
          return Column(children: [
            for (final x in rows)
              TpCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _title('${x['title']}', _defenseStatuses['${x['status']}']),
                _sub(['${x['student']}', _when(x['scheduled_at']), '${x['place']}'].where((e) => e.isNotEmpty).join(' · ')),
                _sub('${x['preparation']}'),
                for (final j in deptList(x['jury']))
                  _sub('${_juryRoles['${j['role']}']} : ${j['name']} · ${_juryStatuses['${j['status']}']}${j['score'] == null ? '' : ' · ${j['score']}/20'}${'${j['comment'] ?? ''}'.isEmpty ? '' : ' · ${j['comment']}'}'),
                if (x['average'] != null) _sub('Moyenne : ${x['average']}/20${x['result_published'] == true ? ' (publiée)' : ' (non publiée)'}'),
                Wrap(spacing: 8, children: [
                  if (x['my_invitation'] == 'invited') ...[
                    TextButton(onPressed: () => _call(context, ref, 'defense_jury_respond', {'p_defense': x['id'], 'p_accept': true}, ok: 'Présence confirmée'), child: const Text('Accepter le jury')),
                    TextButton(onPressed: () => _call(context, ref, 'defense_jury_respond', {'p_defense': x['id'], 'p_accept': false}, ok: 'Invitation refusée'), child: const Text('Refuser le jury')),
                  ],
                  if (x['my_invitation'] == 'accepted' && x['result_published'] != true && x['status'] != 'cancelled') TextButton(onPressed: () => _score(context, ref, x), child: const Text('Noter')),
                  if (x['as_organizer'] == true && x['status'] == 'planned') ...[
                    TextButton(onPressed: () => _invite(context, ref, x), child: const Text('Inviter au jury')),
                    TextButton(onPressed: () => _call(context, ref, 'defense_save', {'p_id': x['id'], 'p_sup': null, 'p': {'status': 'held'}}, ok: 'Soutenance marquée tenue'), child: const Text('Marquer tenue')),
                    TextButton(onPressed: () => _call(context, ref, 'defense_save', {'p_id': x['id'], 'p_sup': null, 'p': {'status': 'cancelled'}}, ok: 'Soutenance annulée'), child: const Text('Annuler')),
                  ],
                  if (x['as_organizer'] == true && x['status'] == 'held' && x['result_published'] != true)
                    TextButton(onPressed: () => _call(context, ref, 'defense_save', {'p_id': x['id'], 'p_sup': null, 'p': {'result_published': true}}, ok: 'Résultat publié à l’étudiant'), child: const Text('Publier le résultat')),
                ]),
              ])),
          ]);
        }),
      ]);
}

/// Évaluations d'un encadrement : l'enseignant les rédige, l'étudiant ne voit que celles qui lui sont partagées.
class EvaluationsPanel extends ConsumerWidget {
  const EvaluationsPanel({super.key, required this.supervisionId, required this.asTeacher});
  final String supervisionId;
  final bool asTeacher;

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final v = await _ask(context, 'Nouvelle évaluation', [
      ('title', 'Intitulé *', lines: 1, initial: ''),
      ('criteria', 'Un critère par ligne : nom ; note ; maximum', lines: 5, initial: ''),
      ('comment', 'Appréciation', lines: 3, initial: ''),
      ('share', 'Partage', lines: 1, initial: 'no'),
    ], choices: const {'share': {'no': 'Gardée pour moi', 'yes': 'Partagée avec l’étudiant'}});
    if (v == null || !context.mounted) return;
    final criteria = <Map<String, dynamic>>[];
    for (final line in v['criteria']!.split('\n').where((l) => l.trim().isNotEmpty)) {
      final p = line.split(';').map((e) => e.trim()).toList();
      final score = p.length == 3 ? num.tryParse(p[1].replaceAll(',', '.')) : null;
      final max = p.length == 3 ? num.tryParse(p[2].replaceAll(',', '.')) : null;
      if (score == null || max == null) {
        await gAlert(context, 'Critère mal écrit', 'Écrivez par exemple : Rédaction ; 14 ; 20');
        return;
      }
      criteria.add({'label': p[0], 'score': score, 'max': max});
    }
    await _call(context, ref, 'evaluation_save', {'p_sup': supervisionId, 'p_title': v['title'], 'p_criteria': criteria, 'p_comment': v['comment'], 'p_shared': v['share'] == 'yes'}, ok: 'Évaluation enregistrée');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Évaluations', style: tpSt(13, w: FontWeight.w700)),
        DeptData(DeptCall('evaluations_list', {'p_sup': supervisionId}), (d) {
          final rows = deptList(d);
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (rows.isEmpty) tpNote('Aucune évaluation.'),
            for (final e in rows)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${e['title']}${e['shared'] == true ? '' : ' (non partagée)'}', style: tpSt(13, w: FontWeight.w600)),
                  for (final c in deptList(e['criteria'])) _sub('${c['label']} : ${c['score']}/${c['max']}'),
                  _sub('${e['comment']}'),
                ]),
              ),
            if (asTeacher) TextButton(onPressed: () => _add(context, ref), child: const Text('Évaluer')),
          ]);
        }),
      ]);
}

/// Séances d'une offre : l'enseignant les programme, les personnes autorisées s'inscrivent.
class OfferSessions extends ConsumerWidget {
  const OfferSessions({super.key, required this.offerId, this.mine = false});
  final String offerId;
  final bool mine;

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final v = await _ask(context, 'Nouvelle séance', [
      ('at', 'Date et heure (AAAA-MM-JJ HH:MM) *', lines: 1, initial: ''),
      ('place', 'Lieu ou lien', lines: 1, initial: ''),
      ('capacity', 'Nombre de places', lines: 1, initial: '10'),
    ]);
    if (v == null || !context.mounted) return;
    final at = _parseWhen(v['at']!);
    if (at == null) {
      await gAlert(context, 'Date invalide', 'Écrivez la date ainsi : 2026-12-20 14:30');
      return;
    }
    await _call(context, ref, 'teacher_session_add', {'p_offer': offerId, 'p_at': at.toUtc().toIso8601String(), 'p_place': v['place'], 'p_capacity': int.tryParse(v['capacity']!) ?? 10}, ok: 'Séance ajoutée');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => DeptData(DeptCall('teacher_sessions_list', {'p_offer': offerId}), (d) {
        final rows = deptList(d);
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final s in rows)
            Wrap(spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
              Text('${_when(s['starts_at'])} · ${s['place']} · ${deptInt(s['registered'])}/${deptInt(s['capacity'])}${s['status'] == 'open' ? '' : (s['status'] == 'done' ? ' · terminée' : ' · annulée')}', style: tpSt(12.5)),
              if (mine && s['status'] == 'open') ...[
                TextButton(onPressed: () => _call(context, ref, 'teacher_session_status', {'p_session': s['id'], 'p_status': 'done'}, ok: 'Séance terminée'), child: const Text('Terminée')),
                TextButton(onPressed: () => _call(context, ref, 'teacher_session_status', {'p_session': s['id'], 'p_status': 'cancelled'}, ok: 'Séance annulée'), child: const Text('Annuler la séance')),
              ],
              if (!mine && s['status'] == 'open')
                TextButton(
                  onPressed: () => _call(context, ref, 'teacher_session_register', {'p_session': s['id'], 'p_join': s['joined'] != true}, ok: s['joined'] == true ? 'Inscription annulée' : 'Inscription enregistrée'),
                  child: Text(s['joined'] == true ? 'Me désinscrire' : 'M’inscrire'),
                ),
              if (mine && (s['members'] as List? ?? const []).isNotEmpty) _sub('Inscrits : ${(s['members'] as List).join(', ')}'),
            ]),
          if (mine) TextButton(onPressed: () => _add(context, ref), child: const Text('Ajouter une séance')),
        ]);
      });
}

/// Route /prestations : prestations acceptées et leur suivi (aucun paiement n'est géré ici).
class MissionsScreen extends ConsumerWidget {
  const MissionsScreen({super.key});

  Future<void> _update(BuildContext context, WidgetRef ref, Json x, String progress, {bool ask = false}) async {
    var note = '';
    if (ask) {
      final v = await _ask(context, 'Note de suivi', [('note', 'Message', lines: 3, initial: '')], ok: 'Ajouter');
      if (v == null || !context.mounted) return;
      note = v['note']!;
    }
    await _call(context, ref, 'teacher_mission_update', {'p_request': x['id'], 'p_progress': progress, 'p_note': note}, ok: 'Suivi mis à jour');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => TpPage(title: 'Prestations et séances', subtitle: 'Suivi des demandes acceptées', children: [
        DeptData(const DeptCall('teacher_missions_mine'), (d) {
          final rows = deptList(d);
          if (rows.isEmpty) return tpNote('Aucune prestation en cours. Les demandes acceptées apparaissent ici.');
          return Column(children: [
            for (final x in rows)
              TpCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _title('${x['title']}', _progress['${x['progress']}']),
                _sub('${x['other']}'),
                for (final t in deptList(x['tracking'])) _sub('${_when(t['at'])} · ${t['by']}${t['progress'] == null ? '' : ' · ${_progress['${t['progress']}']}'}${'${t['note']}'.isEmpty ? '' : ' : ${t['note']}'}'),
                OfferSessions(offerId: '${x['offer_id']}', mine: x['as_teacher'] == true),
                Wrap(spacing: 8, children: [
                  if (x['as_teacher'] == true && x['progress'] == 'todo') TextButton(onPressed: () => _update(context, ref, x, 'in_progress'), child: const Text('Démarrer')),
                  if (x['as_teacher'] == true && x['progress'] == 'in_progress') TextButton(onPressed: () => _update(context, ref, x, 'delivered'), child: const Text('Marquer livrée')),
                  if (x['as_teacher'] != true && x['progress'] == 'delivered') TextButton(onPressed: () => _update(context, ref, x, 'closed'), child: const Text('Confirmer et clôturer')),
                  TextButton(onPressed: () => _update(context, ref, x, '', ask: true), child: const Text('Ajouter une note')),
                ]),
              ])),
          ]);
        }),
        tpSection('Mon agenda'),
        const AgendaList(),
      ]);
}

/// Route /carnet/:id : une note du carnet avec ses versions, ses preuves et ses coauteurs.
class NoteDetailScreen extends ConsumerWidget {
  const NoteDetailScreen({super.key, required this.id});
  final String id;

  Future<void> _proof(BuildContext context, WidgetRef ref) async {
    final f = await teacherPickFile();
    if (f == null || !context.mounted) return;
    final mime = _docMimes[f.name.split('.').last.toLowerCase()];
    if (mime == null) {
      gToast(context, 'Format non accepté : PDF, Word, texte ou image.');
      return;
    }
    final bytes = await f.readAsBytes();
    if (!context.mounted) return;
    if (bytes.length > 15 * 1024 * 1024) {
      gToast(context, 'Fichier trop lourd : 15 Mo au plus.');
      return;
    }
    final path = '$id/${DateTime.now().millisecondsSinceEpoch}-${f.name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_')}';
    final err = await Backend.uploadFile('teacher-proofs', path, bytes, mime);
    if (!context.mounted) return;
    if (err != null) {
      await gAlert(context, 'Envoi impossible', err);
      return;
    }
    await _call(context, ref, 'teacher_note_proof_add', {'p_note': id, 'p_path': path, 'p_name': f.name}, ok: 'Preuve ajoutée');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => TpPage(title: 'Carnet d’invention', subtitle: 'Confidentiel', children: [
        DeptData(DeptCall('teacher_note_detail', {'p_note': id}), (d) {
          final n = deptMap(d);
          final mine = n['mine'] == true;
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${n['title']}', style: tpSt(20, w: FontWeight.w800)),
            _sub('Auteur : ${n['owner']}'),
            const SizedBox(height: 8),
            Text('${n['body']}', style: tpSt(13.5, h: 1.5)),
            tpSection('Versions', hint: 'Chaque enregistrement est conservé avec sa date et son empreinte. Ce n’est pas un dépôt de brevet.'),
            for (final v in deptList(n['versions']))
              TpCard(
                onTap: () => gAlert(context, 'Version ${v['version']}', '${v['title']}\n\n${v['body']}'),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [_title('Version ${v['version']}'), _sub('${_when(v['saved_at'])} · empreinte ${v['fingerprint']}')]),
              ),
            tpSection('Preuves'),
            if (deptList(n['proofs']).isEmpty) tpNote('Aucune preuve jointe.'),
            for (final f in deptList(n['proofs']))
              TextButton.icon(
                icon: const Icon(Icons.attach_file_rounded, size: 18),
                label: Text('${f['name']} · ${_when(f['created_at'])}'),
                onPressed: () async {
                  final u = await Backend.signedFileUrl('teacher-proofs', '${f['path']}');
                  if (!context.mounted) return;
                  if (u == null) {
                    gToast(context, 'Fichier indisponible pour le moment.');
                    return;
                  }
                  await openUrl(context, u);
                },
              ),
            TpButton('Joindre une preuve', () => _proof(context, ref), dark: false, compact: true),
            tpSection('Coauteurs', hint: 'Ils peuvent lire la note et ajouter des preuves.'),
            for (final c in deptList(n['coauthors']))
              Row(children: [
                Expanded(child: Text('${c['name']}', style: tpSt(13.5))),
                if (mine) IconButton(tooltip: 'Retirer', icon: const Icon(Icons.person_remove_outlined, size: 20), onPressed: () => _call(context, ref, 'teacher_note_coauthor_set', {'p_note': id, 'p_email': '', 'p_user': c['id'], 'p_add': false}, ok: 'Coauteur retiré')),
              ]),
            if (mine)
              TpButton('Ajouter un coauteur', () async {
                final v = await _ask(context, 'Ajouter un coauteur', [('email', 'E-mail exact de son compte', lines: 1, initial: '')], ok: 'Ajouter');
                if (v == null || !context.mounted) return;
                await _call(context, ref, 'teacher_note_coauthor_set', {'p_note': id, 'p_email': v['email'], 'p_user': null, 'p_add': true}, ok: 'Coauteur ajouté');
              }, dark: false, compact: true),
          ]);
        }),
      ]);
}

/// Route /enseignants/:id/profil : profil académique public, par onglets.
class TeacherAcademicProfileScreen extends ConsumerStatefulWidget {
  const TeacherAcademicProfileScreen({super.key, required this.id});
  final String id;
  @override
  ConsumerState<TeacherAcademicProfileScreen> createState() => _TeacherAcademicProfileState();
}

class _TeacherAcademicProfileState extends ConsumerState<TeacherAcademicProfileScreen> {
  static const _tabs = ['Parcours', 'Sujets et ressources', 'Publications', 'Travaux', 'Innovations', 'Expertise', 'Encadrements', 'Offres', 'Événements', 'Activité'];
  String _tab = 'Parcours';

  Future<void> _contact() async {
    final v = await _ask(context, 'Proposer une collaboration', [('subject', 'Objet *', lines: 1, initial: ''), ('message', 'Message', lines: 4, initial: '')], ok: 'Envoyer');
    if (v == null || !mounted) return;
    await _call(context, ref, 'teacher_partner_propose', {'p_other': widget.id, 'p_subject': v['subject'], 'p_message': v['message']}, ok: 'Proposition envoyée');
  }

  List<Widget> _list(Object? v, String empty, Widget Function(Json) row) {
    final rows = deptList(v);
    return rows.isEmpty ? [tpNote(empty)] : [for (final x in rows) TpCard(child: row(x))];
  }

  @override
  Widget build(BuildContext context) => TpPage(title: 'Profil académique', children: [
        DeptData(DeptCall('teacher_public', {'p_user': widget.id}), (d) {
          final t = deptMap(d);
          if (t.isEmpty) return const TpEmpty(title: 'Profil non visible', text: 'Ce profil enseignant n’est pas public.', icon: Icons.search_off_rounded);
          return DeptData(DeptCall('teacher_profile_extras', {'p_user': widget.id}), (e) {
            final x = deptMap(e);
            List<Widget> content() {
              switch (_tab) {
                case 'Sujets et ressources':
                  return [Backend.userId == null ? tpNote('Connectez-vous pour voir les sujets et les ressources.') : TeacherOpenContent(teacherId: widget.id)];
                case 'Publications':
                  return _list(x['publications'], 'Aucune publication.', (p) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        _title('${p['title']}'),
                        _sub([_pubKinds['${p['kind']}'] ?? '', '${p['authors']}', '${p['venue']}', '${p['year'] ?? ''}'].where((s) => s.isNotEmpty).join(' · ')),
                        _sub('${p['abstract']}'),
                        _link(context, p['link']),
                      ]));
                case 'Travaux':
                  return _list(t['works'], 'Aucun travail déclaré.', (w) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [_title('${w['title']}'), _sub('${w['summary'] ?? ''}'), _link(context, w['link'])]));
                case 'Innovations':
                  return _list(x['prototypes'], 'Aucun prototype public.', (p) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [_title('${p['title']}', _protoStages['${p['stage']}']), _sub('${p['description']}')]));
                case 'Expertise':
                  return _list(x['expertise'], 'Aucun domaine déclaré.', (p) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [_title('${p['domain']}'), _sub('${p['description']}'), _sub('Déclaré par l’enseignant'), _link(context, p['proof_link'])]));
                case 'Encadrements':
                  return _list(t['supervised'], 'Aucun projet encadré à montrer.', (p) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [_title('${p['title']}'), _sub('${p['student']}')]));
                case 'Offres':
                  if (Backend.userId == null) return [tpNote('Connectez-vous pour voir les offres.')];
                  return [
                    DeptData(DeptCall('teacher_offers_public', {'p_teacher': widget.id, 'p_kind': ''}), (o) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: _list(o, 'Aucune offre.', (f) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          _title('${f['title']}'),
                          _sub('${f['description']}'),
                          OfferSessions(offerId: '${f['id']}', mine: widget.id == Backend.userId),
                        ])))),
                    TpButton('Toutes les offres', () => context.push('/enseignants/offres'), dark: false, compact: true),
                  ];
                case 'Événements':
                  return _list(t['events'], 'Aucun événement à venir.', (p) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [_title('${p['title']}'), _sub([_when(p['starts_at']), '${p['place']}'].where((s) => s.isNotEmpty).join(' · '))]));
                case 'Activité':
                  return [tpNote('Constaté par la plateforme (rien n’est déclaratif ici).'), _facts(deptMap(x['facts']))];
                default:
                  return [
                    _sub(['${t['grade']}', '${t['department']}', '${t['institution']}', '${t['field']}'].where((s) => s.isNotEmpty).join(' · ')),
                    if ('${t['bio']}'.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: Text('${t['bio']}', style: tpSt(14, h: 1.5))),
                    Wrap(spacing: 8, runSpacing: 8, children: [for (final s in (t['specialties'] as List? ?? const [])) Chip(label: Text('$s'))]),
                  ];
              }
            }

            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${x['name'] ?? ''}', style: tpSt(24, w: FontWeight.w800)),
              if (t['verified'] == true) _chip('Enseignant vérifié par l’établissement'),
              const SizedBox(height: 8),
              if (Backend.userId != null && Backend.userId != widget.id) TpButton('Proposer une collaboration (entreprise, investisseur)', _contact, dark: false, compact: true),
              const SizedBox(height: 10),
              Wrap(spacing: 8, runSpacing: 8, children: [for (final k in _tabs) ChoiceChip(label: Text(k), selected: _tab == k, onSelected: (_) => setState(() => _tab = k))]),
              const SizedBox(height: 12),
              ...content(),
            ]);
          });
        }),
      ]);
}
