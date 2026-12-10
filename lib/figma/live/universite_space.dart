import 'package:flutter/material.dart' hide Text;
import '../i18n.dart' show Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../gen.dart' show gAlert, gConfirm, gToast;
import 'backend.dart';
import 'dept_space.dart' show DeptCall, DeptData, Json, deptCallProvider, deptErrorText, deptInt, deptList, deptMap;
import 'share.dart' show openUrl;
import 'teacher_workspace.dart' show teacherPickFile;
import 'tp_ui.dart';

/// Espace « Université » : compte institutionnel d'une université ou d'un établissement d'enseignement supérieur.
/// Toutes les lectures et écritures passent par des fonctions serveur qui contrôlent les droits (migration 20261209110000) :
/// l'interface ne fait que masquer ce que le serveur refuserait de toute façon. Aucune donnée de maquette.

const _levels = {'universite': 'Université', 'etablissement': 'Établissement', 'faculte': 'Faculté', 'ecole': 'École', 'institut': 'Institut'};
const _roles = {'admin': 'Administrateur', 'head': 'Responsable', 'manager': 'Gestionnaire', 'faculty_head': 'Responsable de faculté ou d’école', 'dept_head': 'Chef de département', 'program_head': 'Responsable de filière', 'teacher': 'Enseignant contributeur'};
const _kinds = {'news': 'Actualité', 'announcement': 'Annonce', 'official': 'Communiqué officiel', 'event': 'Événement', 'project': 'Projet', 'innovation': 'Innovation', 'call': 'Appel à projets', 'opportunity': 'Opportunité', 'publication': 'Publication scientifique', 'production': 'Production'};
const _statuses = {'draft': 'Brouillon', 'pending': 'En attente de validation', 'validated': 'Validée', 'published': 'Publiée', 'refused': 'Refusée', 'archived': 'Archivée'};
const _requestStatuses = {'submitted': 'En attente de vérification', 'in_review': 'En cours de vérification', 'approved': 'Validée', 'rejected': 'Refusée'};

String _label(Map<String, String> m, Object? k) => m['$k'] ?? '$k';

const _unitLevels = {'faculte': 'Faculté', 'ecole': 'École', 'institut': 'Institut'};
const _partnerKinds = {'collaboration': 'Collaboration', 'research': 'Recherche', 'company': 'Entreprise', 'incubator': 'Incubateur', 'exchange': 'Échange'};
const _partnerStatuses = {'proposed': 'Proposée', 'active': 'Active', 'declined': 'Refusée', 'ended': 'Terminée'};
const _actions = {
  'demande_inscription': 'Demande d’inscription', 'demande_refusee': 'Demande refusée', 'universite_validee': 'Université validée',
  'universite_suspendue': 'Université suspendue', 'universite_retablie': 'Université rétablie', 'informations_modifiees': 'Informations modifiées',
  'departement_ajoute': 'Département ajouté', 'structure_ajoutee': 'Structure ajoutée', 'filiere_enregistree': 'Filière enregistrée', 'filiere_supprimee': 'Filière supprimée',
  'publication_draft': 'Brouillon enregistré', 'publication_pending': 'Publication soumise', 'publication_published': 'Publication publiée',
  'publication_validate': 'Publication validée', 'publication_refuse': 'Publication refusée', 'publication_archive': 'Publication archivée',
  'partenariat_propose': 'Collaboration proposée', 'partenariat_accept': 'Collaboration acceptée', 'partenariat_decline': 'Collaboration refusée', 'partenariat_end': 'Collaboration terminée',
};

const _imageMimes = {'jpg': 'image/jpeg', 'jpeg': 'image/jpeg', 'png': 'image/png', 'webp': 'image/webp'};

/// Choisit un fichier (formats [mimes], [maxMo] Mo au plus) et le dépose sous [folder] ; renvoie (chemin, nom) ou null.
Future<(String, String)?> _upload(BuildContext context, String bucket, String folder, Map<String, String> mimes, int maxMo) async {
  final f = await teacherPickFile();
  if (f == null || !context.mounted) return null;
  final mime = mimes[f.name.split('.').last.toLowerCase()];
  if (mime == null) {
    gToast(context, 'Format non accepté : ${mimes.keys.join(', ')}.');
    return null;
  }
  final bytes = await f.readAsBytes();
  if (!context.mounted) return null;
  if (bytes.length > maxMo * 1024 * 1024) {
    gToast(context, 'Fichier trop lourd : $maxMo Mo au plus.');
    return null;
  }
  final path = '$folder/${DateTime.now().millisecondsSinceEpoch}-${f.name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_')}';
  final err = await Backend.uploadFile(bucket, path, bytes, mime);
  if (!context.mounted) return null;
  if (err != null) {
    await gAlert(context, 'Envoi impossible', err);
    return null;
  }
  return (path, f.name);
}

Widget _logo(Object? path, double size) {
  final url = '${path ?? ''}'.isEmpty ? '' : Backend.publicFileUrl('inst-logos', '$path');
  final fallback = Icon(Icons.account_balance_outlined, color: tpViolet, size: size * .7);
  return SizedBox(width: size, height: size, child: url.isEmpty ? fallback : ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.network(url, fit: BoxFit.contain, errorBuilder: (_, _, _) => fallback)));
}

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

/// Petite fenêtre de saisie : un champ par entrée ; renvoie les valeurs saisies ou null.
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
        items: [for (final o in options.entries) DropdownMenuItem(value: o.key, child: Text(o.value))],
        onChanged: (v) => c.text = v ?? c.text,
      ),
    );
  }

  return showDialog<Map<String, String>>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [for (final f in fields) field(f)])),
      ),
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

/// Espace privé de l'université (route /universite).
class UniversiteEspaceScreen extends ConsumerStatefulWidget {
  const UniversiteEspaceScreen({super.key});
  @override
  ConsumerState<UniversiteEspaceScreen> createState() => _UniversiteEspaceState();
}

class _UniversiteEspaceState extends ConsumerState<UniversiteEspaceScreen> {
  String _id = '';

  Future<void> _request() async {
    final v = await _ask(context, 'Inscrire mon université', [
      ('name', 'Nom officiel *', lines: 1, initial: ''),
      ('parent_name', 'Université de rattachement (si établissement)', lines: 1, initial: ''),
      ('city', 'Ville', lines: 1, initial: ''),
      ('country', 'Pays', lines: 1, initial: ''),
      ('website', 'Site Internet officiel', lines: 1, initial: ''),
      ('contact_email', 'E-mail institutionnel', lines: 1, initial: ''),
      ('contact_phone', 'Téléphone', lines: 1, initial: ''),
      ('applicant_title', 'Votre fonction dans l’université *', lines: 1, initial: ''),
    ], ok: 'Envoyer la demande');
    if (v == null || !mounted) return;
    if (v['name']!.length < 3 || v['applicant_title']!.isEmpty) {
      await gAlert(context, 'Informations manquantes', 'Indiquez le nom officiel et votre fonction.');
      return;
    }
    await _call(context, ref, 'inst_request_create', {'p': {...v, 'level': 'universite'}}, ok: 'Demande envoyée : l’équipe Boutik-École la vérifie.');
  }

  @override
  Widget build(BuildContext context) => TpPage(title: 'Mon université', subtitle: 'Espace institutionnel', children: [
        DeptData(const DeptCall('inst_my'), (d) {
          final mine = deptList(d);
          if (mine.isEmpty) {
            return DeptData(const DeptCall('inst_request_my'), (r) {
              final reqs = deptList(r);
              return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                TpEmpty(
                  title: 'Aucune université rattachée à votre compte',
                  text: 'Une université obtient son espace après vérification de sa demande par l’équipe Boutik-École. Elle n’est jamais considérée comme vérifiée sur simple déclaration.',
                  icon: Icons.account_balance_outlined,
                  action: reqs.any((x) => x['status'] == 'submitted' || x['status'] == 'in_review') ? null : 'Inscrire mon université',
                  onAction: _request,
                ),
                for (final x in reqs)
                  TpCard(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Expanded(child: Text('${x['name']}', style: tpSt(14.5, w: FontWeight.w700))),
                        _chip(_label(_requestStatuses, x['status']), c: x['status'] == 'rejected' ? tpRed : tpViolet),
                      ]),
                      if ('${x['decision_reason'] ?? ''}'.isNotEmpty) Text('Motif : ${x['decision_reason']}', style: tpSt(12, c: tpGrey)),
                      for (final f in deptList(x['proofs'])) Text('Justificatif joint : ${f['name']}', style: tpSt(12, c: tpGrey)),
                      if ((x['status'] == 'submitted' || x['status'] == 'in_review') && deptList(x['proofs']).length < 5)
                        TextButton.icon(
                          icon: const Icon(Icons.upload_file_rounded, size: 18),
                          label: const Text('Joindre un justificatif (PDF ou image, 10 Mo au plus)'),
                          onPressed: () async {
                            final me = Backend.userId;
                            if (me == null) return;
                            final up = await _upload(context, 'inst-proofs', me, const {..._imageMimes, 'pdf': 'application/pdf'}, 10);
                            if (up == null || !context.mounted) return;
                            await _call(context, ref, 'inst_request_attach', {'p_id': x['id'], 'p_path': up.$1, 'p_name': up.$2}, ok: 'Justificatif ajouté');
                          },
                        ),
                    ]),
                  ),
              ]);
            });
          }
          final cur = mine.firstWhere((x) => '${x['id']}' == _id, orElse: () => mine.first);
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (mine.length > 1)
              TpSelect('Université', '${cur['name']}', [for (final x in mine) '${x['name']}'], (v) => setState(() => _id = '${mine.firstWhere((x) => x['name'] == v)['id']}'), allowCustom: false),
            _Header(cur),
            if (cur['account_status'] == 'suspended')
              TpCard(child: Text('Université suspendue : ${cur['suspended_reason']}. La page publique et les actions sont fermées.', style: tpSt(13.5, w: FontWeight.w700, c: tpRed)))
            else ...[
              _Stats('${cur['id']}'),
              if (const {'admin', 'head', 'manager'}.contains(cur['role'])) _DeptOfficial('${cur['id']}'),
              _Posts('${cur['id']}', '${cur['role']}'),
              _Structure('${cur['id']}', '${cur['role']}'),
              _Partnerships('${cur['id']}', '${cur['role']}'),
              if (cur['role'] == 'admin' || cur['role'] == 'head') _Journal('${cur['id']}'),
            ],
          ]);
        }),
      ]);
}

class _Header extends ConsumerWidget {
  const _Header(this.u);
  final Json u;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = '${u['id']}';
    final canEdit = u['role'] == 'admin' || u['role'] == 'head';
    return TpCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          _logo(u['logo_path'], 44),
          const SizedBox(width: 10),
          Expanded(child: Text('${u['name']}', style: tpSt(18, w: FontWeight.w800))),
          _chip(_label(_levels, u['level'])),
        ]),
        const SizedBox(height: 6),
        Wrap(spacing: 8, runSpacing: 6, children: [
          _chip('Votre rôle : ${_label(_roles, u['role'])}', c: tpGrey),
          _chip(u['public_page'] == true ? 'Page publique activée' : 'Page publique masquée', c: u['public_page'] == true ? const Color(0xFF1B8A5A) : tpGrey),
        ]),
        if ('${u['description']}'.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text('${u['description']}', style: tpSt(13, c: tpGrey))),
        if (canEdit) ...[
          const SizedBox(height: 12),
          Wrap(spacing: 10, runSpacing: 10, children: [
            TpButton('Modifier les informations', () async {
              final v = await _ask(context, 'Informations officielles', [
                ('description', 'Présentation', lines: 4, initial: '${u['description']}'),
                ('history', 'Historique', lines: 4, initial: '${u['history'] ?? ''}'),
                ('mission', 'Mission', lines: 3, initial: '${u['mission'] ?? ''}'),
                ('address', 'Adresse', lines: 1, initial: '${u['address']}'),
                ('website', 'Site Internet', lines: 1, initial: '${u['website']}'),
                ('contact_email', 'E-mail', lines: 1, initial: '${u['contact_email']}'),
                ('contact_phone', 'Téléphone', lines: 1, initial: '${u['contact_phone']}'),
              ]);
              if (v == null || !context.mounted) return;
              await _call(context, ref, 'inst_update', {'p_inst': id, 'p': v}, ok: 'Informations enregistrées');
            }, dark: false, compact: true),
            TpButton('Changer le logo', () async {
              final up = await _upload(context, 'inst-logos', id, _imageMimes, 2);
              if (up == null || !context.mounted) return;
              await _call(context, ref, 'inst_update', {'p_inst': id, 'p': {'logo_path': up.$1}}, ok: 'Logo enregistré');
            }, dark: false, compact: true),
            TpButton(u['public_page'] == true ? 'Masquer la page publique' : 'Activer la page publique', () async {
              final on = u['public_page'] != true;
              if (on && !await gConfirm(context, 'Activer la page publique ?', 'La présentation, les départements et les publications « publiées » seront visibles par tous.')) return;
              if (!context.mounted) return;
              await _call(context, ref, 'inst_public_set', {'p_inst': id, 'p_public': on}, ok: on ? 'Page publique activée' : 'Page publique masquée');
            }, compact: true),
            if (u['public_page'] == true) TpButton('Voir ma page', () => context.push('/universites/$id'), dark: false, compact: true),
          ]),
        ],
      ]),
    );
  }
}

class _Stats extends StatelessWidget {
  const _Stats(this.id);
  final String id;
  @override
  Widget build(BuildContext context) => DeptData(DeptCall('inst_stats', {'p_inst': id}), (d) {
        final s = deptMap(d);
        final items = [
          ('Départements', s['departments']),
          ('Publications publiées', s['posts_published']),
          ('En attente de validation', s['posts_pending']),
          ('Responsables et contributeurs', s['members']),
          ('Collaborations actives', s['partnerships_active']),
          ('Collaborations proposées', s['partnerships_proposed']),
        ];
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          tpSection('Vue d’ensemble', hint: 'Chiffres calculés sur les données réellement enregistrées.'),
          tpGrid([for (final i in items) TpCard(margin: EdgeInsets.zero, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('${deptInt(i.$2)}', style: tpSt(24, w: FontWeight.w800)), Text(i.$1, style: tpSt(12, c: tpGrey))]))], minWidth: 160),
        ]);
      });
}

class _Posts extends ConsumerWidget {
  const _Posts(this.id, this.role);
  final String id, role;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final validator = role == 'admin' || role == 'head' || role == 'manager';
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      tpSection('Publications', hint: 'Une publication en attente n’est jamais visible du public.'),
      DeptData(DeptCall('inst_posts_manage', {'p_inst': id}), (d) {
        final rows = deptList(d);
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          TpButton('Nouvelle publication', () => _edit(context, ref), compact: true),
          const SizedBox(height: 10),
          if (rows.isEmpty) tpNote('Aucune publication pour le moment.'),
          for (final p in rows)
            TpCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Text('${p['title']}', style: tpSt(14.5, w: FontWeight.w700))),
                  _chip(_label(_statuses, p['status']), c: p['status'] == 'refused' ? tpRed : tpViolet),
                ]),
                Text('${_label(_kinds, p['kind'])} · ${p['author']}', style: tpSt(12, c: tpGrey)),
                if ('${p['decision_reason'] ?? ''}'.isNotEmpty) Text('Motif du refus : ${p['decision_reason']}', style: tpSt(12, c: tpRed)),
                Wrap(spacing: 8, children: [
                  if (p['status'] == 'pending' && validator) ...[
                    TextButton(onPressed: () => _call(context, ref, 'inst_post_review', {'p_post': p['id'], 'p_decision': 'validate'}, ok: 'Publication validée et publiée'), child: const Text('Valider')),
                    TextButton(
                      onPressed: () async {
                        final v = await _ask(context, 'Refuser la publication', [('reason', 'Motif du refus', lines: 2, initial: '')], ok: 'Refuser');
                        if (v == null || !context.mounted) return;
                        await _call(context, ref, 'inst_post_review', {'p_post': p['id'], 'p_decision': 'refuse', 'p_reason': v['reason']}, ok: 'Publication refusée');
                      },
                      child: const Text('Refuser'),
                    ),
                  ],
                  if ((p['status'] == 'draft' || p['status'] == 'refused') && (validator || p['mine'] == true)) TextButton(onPressed: () => _edit(context, ref, p), child: const Text('Corriger et soumettre')),
                  if (p['status'] == 'published' && validator) TextButton(onPressed: () => _call(context, ref, 'inst_post_review', {'p_post': p['id'], 'p_decision': 'archive'}, ok: 'Publication archivée'), child: const Text('Archiver')),
                ]),
              ]),
            ),
        ]);
      }),
    ]);
  }

  Future<void> _edit(BuildContext context, WidgetRef ref, [Json? old]) async {
    final st = await Backend.rpc('inst_structure', {'p_inst': id});
    if (!context.mounted) return;
    final deps = {'': 'Toute l’université', for (final d in deptList(deptMap(st.data)['departments'])) '${d['id']}': '${d['name']}'};
    final v = await _ask(context, old == null ? 'Nouvelle publication' : 'Corriger la publication', [
      ('kind', 'Type', lines: 1, initial: '${old?['kind'] ?? 'news'}'),
      ('department_id', 'Département concerné', lines: 1, initial: '${old?['department_id'] ?? ''}'),
      ('title', 'Titre *', lines: 1, initial: '${old?['title'] ?? ''}'),
      ('body', 'Texte', lines: 5, initial: '${old?['body'] ?? ''}'),
      ('send', 'Envoi', lines: 1, initial: 'submit'),
    ], ok: 'Enregistrer', choices: {'kind': _kinds, 'department_id': deps, 'send': const {'submit': 'Publier ou soumettre à validation', 'draft': 'Garder en brouillon'}});
    if (v == null || !context.mounted) return;
    if (v['title']!.length < 3) {
      await gAlert(context, 'Titre manquant', 'Indiquez un titre d’au moins 3 caractères.');
      return;
    }
    await _call(context, ref, 'inst_post_save', {'p_inst': id, 'p_id': old?['id'], 'p': {...v}..remove('send'), 'p_submit': v['send'] == 'submit'}, ok: 'Publication enregistrée');
  }
}

class _Structure extends ConsumerWidget {
  const _Structure(this.id, this.role);
  final String id;
  final String role;
  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        tpSection('Structure et responsables', hint: 'Départements et rôles de votre université uniquement.'),
        DeptData(DeptCall('inst_structure', {'p_inst': id}), (d) {
          final m = deptMap(d);
          final deps = deptList(m['departments']);
          final members = deptList(m['members']);
          final canAdd = role == 'admin' || role == 'head' || role == 'manager';
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (canAdd)
              TpButton('Ajouter un département', () async {
                final v = await _ask(context, 'Nouveau département', [('name', 'Nom du département *', lines: 1, initial: '')], ok: 'Ajouter');
                if (v == null || !context.mounted) return;
                await _call(context, ref, 'inst_department_add', {'p_inst': id, 'p_name': v['name']}, ok: 'Département ajouté');
              }, dark: false, compact: true),
            if (canAdd)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: TpButton('Ajouter une faculté, école ou institut', () async {
                  final v = await _ask(context, 'Nouvelle structure', [('name', 'Nom *', lines: 1, initial: ''), ('level', 'Niveau', lines: 1, initial: 'faculte')], ok: 'Ajouter', choices: const {'level': _unitLevels});
                  if (v == null || !context.mounted) return;
                  await _call(context, ref, 'inst_unit_add', {'p_inst': id, 'p_name': v['name'], 'p_level': v['level']}, ok: 'Structure ajoutée');
                }, dark: false, compact: true),
              ),
            if (canAdd) ...[
              const SizedBox(height: 8),
              TpButton('Attribuer un rôle', () => _grant(context, ref, deps), dark: false, compact: true),
            ],
            const SizedBox(height: 8),
            for (final u in deptList(m['units'])) TpCard(child: Row(children: [Expanded(child: Text('${u['name']}', style: tpSt(14, w: FontWeight.w700))), _chip(_label(_levels, u['level']), c: tpGrey)])),
            if (deps.isEmpty) tpNote('Aucun département configuré.'),
            for (final x in deps) TpCard(child: Text('${x['name']}', style: tpSt(14, w: FontWeight.w700))),
            tpSection('Filières'),
            if (canAdd) TpButton('Ajouter une filière', () => _program(context, ref, deps, null), dark: false, compact: true),
            const SizedBox(height: 8),
            if (deptList(m['programs']).isEmpty) tpNote('Aucune filière enregistrée.'),
            for (final g in deptList(m['programs']))
              TpCard(child: Row(children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${g['name']}', style: tpSt(14, w: FontWeight.w700)),
                  Text(['${g['level']}', '${g['department'] ?? ''}'].where((e) => e.isNotEmpty).join(' · '), style: tpSt(12, c: tpGrey)),
                ])),
                if (canAdd) IconButton(tooltip: 'Modifier la filière', icon: const Icon(Icons.edit_outlined, size: 20), onPressed: () => _program(context, ref, deps, g)),
                if (canAdd)
                  IconButton(
                    tooltip: 'Supprimer la filière',
                    icon: const Icon(Icons.delete_outline_rounded, size: 20),
                    onPressed: () async {
                      if (!await gConfirm(context, 'Supprimer cette filière ?', '« ${g['name']} » ne sera plus affichée.', yes: 'Supprimer')) return;
                      if (!context.mounted) return;
                      await _call(context, ref, 'inst_program_delete', {'p_inst': id, 'p_id': g['id']}, ok: 'Filière supprimée');
                    },
                  ),
              ])),
            if (members.isNotEmpty) tpSection('Responsables et contributeurs'),
            for (final x in members)
              TpCard(child: Row(children: [
                Expanded(child: Text('${x['name']}', style: tpSt(14, w: FontWeight.w700))),
                _chip(_label(_roles, x['role']), c: tpGrey),
                if (role == 'admin' || role == 'head' || role == 'manager')
                  IconButton(
                    tooltip: 'Retirer ce rôle',
                    icon: const Icon(Icons.person_remove_outlined, size: 20),
                    onPressed: () async {
                      if (!await gConfirm(context, 'Retirer ce rôle ?', '${x['name']} perdra le rôle « ${_label(_roles, x['role'])} ».')) return;
                      if (!context.mounted) return;
                      await _call(context, ref, 'inst_member_set', {'p_inst': id, 'p_user': x['user_id'], 'p_role': x['role'], 'p_scope': x['scope_id'], 'p_grant': false}, ok: 'Rôle retiré');
                    },
                  ),
              ])),
          ]);
        }),
      ]);
}

extension on _Structure {
  Future<void> _program(BuildContext context, WidgetRef ref, List<Json> deps, Json? old) async {
    final v = await _ask(context, old == null ? 'Nouvelle filière' : 'Modifier la filière', [
      ('name', 'Nom de la filière *', lines: 1, initial: '${old?['name'] ?? ''}'),
      ('level', 'Diplôme ou niveau (Licence, Master, BTS…)', lines: 1, initial: '${old?['level'] ?? ''}'),
      ('department_id', 'Département', lines: 1, initial: '${old?['department_id'] ?? ''}'),
      ('description', 'Description', lines: 3, initial: '${old?['description'] ?? ''}'),
    ], choices: {'department_id': {'': 'Aucun département', for (final d in deps) '${d['id']}': '${d['name']}'}});
    if (v == null || !context.mounted) return;
    if (v['name']!.length < 2) {
      await gAlert(context, 'Nom manquant', 'Indiquez le nom de la filière.');
      return;
    }
    await _call(context, ref, 'inst_program_save', {'p_inst': id, 'p_id': old?['id'], 'p': v}, ok: 'Filière enregistrée');
  }

  /// Recherche un compte (nom ou e-mail exact), puis lui attribue un rôle ; le serveur refuse tout rôle égal ou supérieur au sien.
  Future<void> _grant(BuildContext context, WidgetRef ref, List<Json> deps) async {
    final q = await _ask(context, 'Trouver le compte', [('q', 'Nom ou e-mail exact (3 caractères au moins)', lines: 1, initial: '')], ok: 'Chercher');
    if (q == null || !context.mounted) return;
    final r = await Backend.rpc('inst_user_find', {'p_inst': id, 'p_query': q['q']});
    if (!context.mounted) return;
    if (r.error != null) {
      await gAlert(context, 'Recherche refusée', deptErrorText(r.error!));
      return;
    }
    final found = deptList(r.data);
    if (found.isEmpty) {
      await gAlert(context, 'Aucun compte', 'Aucun compte ne correspond à cette recherche.');
      return;
    }
    String? user = '${found.first['id']}';
    String pick = role == 'admin' ? 'head' : 'manager';
    String? scope;
    final roles = _roles.keys.where((k) => role == 'admin' || k != 'admin').toList();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: const Text('Attribuer un rôle'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                for (final f in found)
                  RadioListTile<String>(value: '${f['id']}', groupValue: user, onChanged: (v) => set(() => user = v), title: Text('${f['name']}'), subtitle: Text('${f['hint']}')),
                const SizedBox(height: 8),
                DropdownButton<String>(isExpanded: true, value: pick, items: [for (final k in roles) DropdownMenuItem(value: k, child: Text(_label(_roles, k)))], onChanged: (v) => set(() => pick = v ?? pick)),
                DropdownButton<String?>(
                  isExpanded: true,
                  value: scope,
                  hint: const Text('Tout l’établissement'),
                  items: [const DropdownMenuItem<String?>(value: null, child: Text('Tout l’établissement')), for (final d in deps) DropdownMenuItem<String?>(value: '${d['id']}', child: Text('${d['name']}'))],
                  onChanged: (v) => set(() => scope = v),
                ),
              ]),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Attribuer')),
          ],
        ),
      ),
    );
    if (ok != true || !context.mounted) return;
    await _call(context, ref, 'inst_member_set', {'p_inst': id, 'p_user': user, 'p_role': pick, 'p_scope': scope, 'p_grant': true}, ok: 'Rôle attribué');
  }
}

class _Partnerships extends ConsumerWidget {
  const _Partnerships(this.id, this.role);
  final String id, role;

  Future<void> _propose(BuildContext context, WidgetRef ref) async {
    final dir = await Backend.rpc('inst_directory', const <String, dynamic>{});
    if (!context.mounted) return;
    final others = {'': 'Partenaire non inscrit (nom à saisir)', for (final x in deptList(dir.data)) if ('${x['id']}' != id) '${x['id']}': '${x['name']}'};
    final v = await _ask(context, 'Proposer une collaboration', [
      ('partner', 'Université inscrite', lines: 1, initial: ''),
      ('name', 'Nom du partenaire non inscrit', lines: 1, initial: ''),
      ('kind', 'Nature', lines: 1, initial: 'collaboration'),
      ('note', 'Objet de la collaboration', lines: 3, initial: ''),
    ], ok: 'Proposer', choices: {'partner': others, 'kind': _partnerKinds});
    if (v == null || !context.mounted) return;
    await _call(context, ref, 'inst_partnership_propose', {'p_inst': id, 'p_partner': v['partner']!.isEmpty ? null : v['partner'], 'p_partner_name': v['name'], 'p_kind': v['kind'], 'p_note': v['note']}, ok: 'Collaboration proposée');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        tpSection('Collaborations', hint: 'Une collaboration entre universités devient active quand l’autre université l’accepte.'),
        if (role == 'admin' || role == 'head') TpButton('Proposer une collaboration', () => _propose(context, ref), dark: false, compact: true),
        const SizedBox(height: 8),
        DeptData(DeptCall('inst_partnerships_list', {'p_inst': id}), (d) {
          final rows = deptList(d);
          if (rows.isEmpty) return tpNote('Aucune collaboration pour le moment.');
          Future<void> decide(Json x, String decision, String done) => _call(context, ref, 'inst_partnership_decide', {'p_id': x['id'], 'p_decision': decision}, ok: done);
          return Column(children: [
            for (final x in rows)
              TpCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Text('${x['partner']}', style: tpSt(14.5, w: FontWeight.w700))),
                  _chip(_label(_partnerStatuses, x['status']), c: tpGrey),
                ]),
                Text('${_label(_partnerKinds, x['kind'])} · ${x['incoming'] == true ? 'reçue' : 'envoyée'}', style: tpSt(12, c: tpGrey)),
                if ('${x['note']}'.isNotEmpty) Text('${x['note']}', style: tpSt(12.5)),
                Wrap(spacing: 8, children: [
                  if (x['can_decide'] == true) ...[
                    TextButton(onPressed: () => decide(x, 'accept', 'Collaboration acceptée'), child: const Text('Accepter')),
                    TextButton(onPressed: () => decide(x, 'decline', 'Collaboration refusée'), child: const Text('Refuser')),
                  ],
                  if (x['can_end'] == true) TextButton(onPressed: () => decide(x, 'end', 'Collaboration terminée'), child: const Text('Mettre fin')),
                ]),
              ])),
          ]);
        }),
      ]);
}

/// Communiqués officiels des départements, qui attendent la validation de l'université.
class _DeptOfficial extends ConsumerWidget {
  const _DeptOfficial(this.id);
  final String id;
  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        tpSection('Communiqués officiels des départements à valider'),
        DeptData(DeptCall('inst_dept_posts_pending', {'p_inst': id}), (d) {
          final rows = deptList(d);
          if (rows.isEmpty) return tpNote('Aucun communiqué en attente.');
          return Column(children: [
            for (final p in rows)
              TpCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${p['title']}', style: tpSt(14.5, w: FontWeight.w700)),
                Text('${p['department']} · ${p['author']}', style: tpSt(12, c: tpGrey)),
                if ('${p['body']}'.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text('${p['body']}', style: tpSt(13))),
                Wrap(spacing: 8, children: [
                  TextButton(onPressed: () => _call(context, ref, 'dept_post_review', {'p_post': p['id'], 'p_decision': 'validate'}, ok: 'Communiqué validé et publié'), child: const Text('Valider')),
                  TextButton(
                    onPressed: () async {
                      final v = await _ask(context, 'Refuser le communiqué', [('reason', 'Motif du refus', lines: 2, initial: '')], ok: 'Refuser');
                      if (v == null || !context.mounted) return;
                      await _call(context, ref, 'dept_post_review', {'p_post': p['id'], 'p_decision': 'refuse', 'p_reason': v['reason']}, ok: 'Communiqué refusé');
                    },
                    child: const Text('Refuser'),
                  ),
                ]),
              ])),
          ]);
        }),
      ]);
}

class _Journal extends StatelessWidget {
  const _Journal(this.id);
  final String id;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        tpSection('Journal des actions', hint: 'Qui a fait quoi : réservé aux responsables.'),
        DeptData(DeptCall('inst_audit_list', {'p_inst': id, 'p_limit': 50}), (d) {
          final rows = deptList(d);
          if (rows.isEmpty) return tpNote('Aucune action enregistrée.');
          return Column(children: [for (final a in rows) TpCard(child: Text('${_label(_actions, a['action'])} · ${a['actor'] ?? ''} · ${'${a['at']}'.split('T').first}', style: tpSt(12.5)))]);
        }),
      ]);
}

/// Annuaire public des universités (route /universites) : seulement les universités vérifiées dont la page est activée.
class UniversiteAnnuaireScreen extends StatelessWidget {
  const UniversiteAnnuaireScreen({super.key});
  @override
  Widget build(BuildContext context) => TpPage(title: 'Universités', subtitle: 'Universités et établissements présents sur Boutik-École', children: [
        DeptData(const DeptCall('inst_directory'), (d) {
          final rows = deptList(d);
          if (rows.isEmpty) return const TpEmpty(title: 'Aucune page publique pour le moment', text: 'Les universités apparaissent ici après vérification et activation de leur page.', icon: Icons.account_balance_outlined);
          return Column(children: [
            for (final u in rows)
              TpCard(
                onTap: () => context.push('/universites/${u['id']}'),
                child: Row(children: [
                  const Icon(Icons.account_balance_outlined, color: tpViolet),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${u['name']}', style: tpSt(15, w: FontWeight.w700)),
                    Text('${_label(_levels, u['level'])}${'${u['city'] ?? ''}'.isEmpty ? '' : ' · ${u['city']}'}', style: tpSt(12, c: tpGrey)),
                  ])),
                ]),
              ),
          ]);
        }),
      ]);
}

/// Page publique d'une université (route /universites/:id). Aucune donnée inventée : tout vient de l'enregistrement de l'université.
/// Une rubrique sans contenu n'est pas affichée.
class UniversitePubliqueScreen extends StatelessWidget {
  const UniversitePubliqueScreen({super.key, required this.id});
  final String id;

  static const _sections = <(String, Set<String>)>[
    ('Actualités et annonces', {'news', 'announcement'}),
    ('Communiqués officiels', {'official'}),
    ('Événements', {'event'}),
    ('Projets', {'project'}),
    ('Innovations', {'innovation'}),
    ('Appels à projets', {'call'}),
    ('Opportunités', {'opportunity'}),
    ('Publications scientifiques', {'publication'}),
    ('Productions', {'production'}),
  ];

  @override
  Widget build(BuildContext context) => TpPage(title: 'Université', children: [
        DeptData(DeptCall('inst_public_get', {'p_inst': id}), (d) {
          final u = deptMap(d);
          if (u.isEmpty) return const TpEmpty(title: 'Page introuvable', text: 'Cette université n’a pas de page publique active.', icon: Icons.search_off_rounded);
          final posts = deptList(u['posts']);
          List<Widget> text(String title, Object? v) => '${v ?? ''}'.isEmpty ? const [] : [tpSection(title), Text('$v', style: tpSt(14, c: tpGrey, h: 1.5))];
          List<Widget> list(String title, Object? v, Widget Function(Json) row) {
            final rows = deptList(v);
            return rows.isEmpty ? const [] : [tpSection(title), for (final x in rows) row(x)];
          }

          Widget simple(Json x, [String sub = '', VoidCallback? onTap]) => TpCard(
                onTap: onTap,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${x['name']}', style: tpSt(14, w: FontWeight.w700)),
                  if (sub.isNotEmpty) Text(sub, style: tpSt(12, c: tpGrey)),
                ]),
              );
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [_logo(u['logo_path'], 56), const SizedBox(width: 12), Expanded(child: Text('${u['name']}', style: tpSt(24, w: FontWeight.w800)))]),
            Padding(padding: const EdgeInsets.only(top: 6, bottom: 8), child: Wrap(spacing: 8, children: [_chip(_label(_levels, u['level'])), _chip('Université vérifiée', c: const Color(0xFF1B8A5A))])),
            ...text('Présentation', u['description']),
            ...text('Mission', u['mission']),
            ...text('Historique', u['history']),
            ...list('Facultés, écoles et instituts', u['units'], (x) => simple(x, _label(_levels, x['level']))),
            ...list('Départements', u['departments'], (x) => simple(x, 'Voir la page du département', () => context.push('/departements/${x['id']}'))),
            ...list('Filières', u['programs'], (x) => simple(x, ['${x['level']}', '${x['description']}'].where((e) => e.isNotEmpty).join(' · '))),
            for (final section in _sections)
              if (posts.any((p) => section.$2.contains(p['kind']))) ...[
                tpSection(section.$1),
                for (final p in posts.where((p) => section.$2.contains(p['kind'])))
                  TpCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${p['title']}', style: tpSt(14.5, w: FontWeight.w700)),
                    Text('${p['published_at']}'.split('T').first, style: tpSt(12, c: tpGrey)),
                    if ('${p['body']}'.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text('${p['body']}', style: tpSt(13))),
                  ])),
              ],
            ...list('Collaborations', u['partnerships'], (x) => simple(x, _label(_partnerKinds, x['kind']))),
            tpSection('Contact'),
            for (final k in const ['address', 'website', 'contact_email', 'contact_phone'])
              if ('${u[k] ?? ''}'.isNotEmpty) tpNote('${u[k]}'),
          ]);
        }),
      ]);
}

/// Demandes d'inscription à examiner (route /admin/universites) : réservé à l'équipe d'administration (le serveur le vérifie aussi).
class UniversiteDemandesScreen extends ConsumerWidget {
  const UniversiteDemandesScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => TpPage(title: 'Demandes des universités', subtitle: 'Vérification avant création de l’espace', children: [
        for (final s in const ['submitted', 'in_review'])
          DeptData(DeptCall('inst_request_list', {'p_status': s}), (d) {
            final rows = deptList(d);
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              tpSection(_label(_requestStatuses, s)),
              if (rows.isEmpty) tpNote('Aucune demande.'),
              for (final r in rows)
                TpCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${r['name']}', style: tpSt(15, w: FontWeight.w700)),
                  Text('${_label(_levels, r['level'])} · ${r['city'] ?? ''} ${r['country'] ?? ''}'.trim(), style: tpSt(12, c: tpGrey)),
                  Text('Demandeur : ${r['applicant_name']} (${r['applicant_title']})', style: tpSt(12.5)),
                  if ('${r['website']}'.isNotEmpty) Text('Site : ${r['website']}', style: tpSt(12.5)),
                  if ('${r['contact_email']}'.isNotEmpty) Text('E-mail : ${r['contact_email']}', style: tpSt(12.5)),
                  if (deptList(r['proofs']).isEmpty) Text('Aucun justificatif joint.', style: tpSt(12.5, c: tpRed)),
                  for (final f in deptList(r['proofs']))
                    TextButton.icon(
                      icon: const Icon(Icons.attach_file_rounded, size: 18),
                      label: Text('${f['name']}'),
                      onPressed: () async {
                        final url = await Backend.signedFileUrl('inst-proofs', '${f['path']}');
                        if (!context.mounted) return;
                        if (url == null) {
                          gToast(context, 'Fichier indisponible pour le moment.');
                          return;
                        }
                        await openUrl(context, url);
                      },
                    ),
                  Wrap(spacing: 8, children: [
                    if (s == 'submitted') TextButton(onPressed: () => _call(context, ref, 'inst_request_review', {'p_id': r['id'], 'p_decision': 'in_review'}, ok: 'Demande en cours de vérification'), child: const Text('Commencer la vérification')),
                    TextButton(
                      onPressed: () async {
                        if (!await gConfirm(context, 'Valider cette université ?', 'L’espace sera créé et le demandeur deviendra administrateur. À faire seulement après vérification des justificatifs.', yes: 'Valider')) return;
                        if (!context.mounted) return;
                        await _call(context, ref, 'inst_request_review', {'p_id': r['id'], 'p_decision': 'approve'}, ok: 'Université validée');
                      },
                      child: const Text('Valider'),
                    ),
                    TextButton(
                      onPressed: () async {
                        final v = await _ask(context, 'Refuser la demande', [('reason', 'Motif du refus *', lines: 2, initial: '')], ok: 'Refuser');
                        if (v == null || !context.mounted) return;
                        await _call(context, ref, 'inst_request_review', {'p_id': r['id'], 'p_decision': 'reject', 'p_reason': v['reason']}, ok: 'Demande refusée');
                      },
                      child: const Text('Refuser'),
                    ),
                  ]),
                ])),
            ]);
          }),
        DeptData(const DeptCall('inst_admin_list'), (d) {
          final rows = deptList(d);
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            tpSection('Universités enregistrées'),
            if (rows.isEmpty) tpNote('Aucune université validée.'),
            for (final x in rows)
              TpCard(child: Row(children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${x['name']}', style: tpSt(14.5, w: FontWeight.w700)),
                  if (x['account_status'] == 'suspended') Text('Suspendue : ${x['reason']}', style: tpSt(12, c: tpRed)),
                ])),
                TextButton(
                  onPressed: () async {
                    if (x['account_status'] == 'suspended') {
                      if (!await gConfirm(context, 'Rétablir cette université ?', 'Ses membres retrouvent leurs droits.', yes: 'Rétablir')) return;
                      if (!context.mounted) return;
                      await _call(context, ref, 'inst_suspend', {'p_inst': x['id'], 'p_suspend': false}, ok: 'Université rétablie');
                      return;
                    }
                    final v = await _ask(context, 'Suspendre l’université', [('reason', 'Motif de la suspension *', lines: 2, initial: '')], ok: 'Suspendre');
                    if (v == null || !context.mounted) return;
                    await _call(context, ref, 'inst_suspend', {'p_inst': x['id'], 'p_suspend': true, 'p_reason': v['reason']}, ok: 'Université suspendue');
                  },
                  child: Text(x['account_status'] == 'suspended' ? 'Rétablir' : 'Suspendre'),
                ),
              ])),
          ]);
        }),
      ]);
}
