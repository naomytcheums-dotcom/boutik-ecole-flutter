import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../gen.dart' show gAlert, gConfirm, gDialog, gToast;
import '../i18n.dart' show Text;
import 'date_pick.dart' show pickDateInto;
import '../nav.dart' show gOpen;
import 'auth.dart';
import 'avatars.dart' show PersonPhoto;
import 'backend.dart';
import 'interests.dart' show TermsField;
import 'marche/marche_data.dart';
import 'marche/marche_widgets.dart';
import 'share.dart' show openUrl;
import 'talents.dart' show askText;
import 'teacher_workspace.dart' show SupervisionExchanges, TeacherOpenContent;

/// Lot 3 : espace enseignant (migration 20261209020000). Le profil est demandé par la personne puis validé par le chef du département ou
/// l'administration ; il n'accorde aucun droit d'administration. Publications et travaux sont déclarés par l'enseignant et présentés comme tels.

const teacherWorkKinds = {'publication': 'Publication', 'travail': 'Travail', 'collaboration': 'Collaboration'};

const _statusLabels = {
  'pending': 'En attente de validation',
  'approved': 'Profil validé',
  'rejected': 'Demande refusée',
  'suspended': 'Profil suspendu',
};

const _stepLabels = {'todo': 'À faire', 'done': 'Réalisée, à valider', 'validated': 'Validée', 'redo': 'À reprendre'};
const _supervisionLabels = {'pending': 'En attente', 'accepted': 'Encadrement en cours', 'refused': 'Refusée', 'ended': 'Terminé'};

String teacherError(Object? e) => e == 'missing' ? 'L’espace enseignant n’est pas encore installé sur le serveur.' : Backend.userMessage('$e');

Future<Object?> _read(String fn, [Map<String, dynamic> params = const {}]) async {
  final r = await marcheCall(fn, params);
  if (r.error != null) throw Exception(teacherError(r.error));
  return r.data;
}

List<Map<String, dynamic>> _maps(Object? d) => [for (final x in (d as List? ?? const [])) Map<String, dynamic>.from(x as Map)];

final teacherMeProvider = FutureProvider.autoDispose<Map<String, dynamic>?>((ref) async {
  ref.watch(authProvider.select((a) => a.current?.serverId));
  final d = await _read('teacher_me');
  return d is Map ? Map<String, dynamic>.from(d) : null;
}, retry: (_, _) => null);

final teacherPublicProvider = FutureProvider.autoDispose.family<Map<String, dynamic>?, String>((ref, id) async {
  final d = await _read('teacher_public', {'p_user': id});
  return d is Map ? Map<String, dynamic>.from(d) : null;
}, retry: (_, _) => null);

final supervisionsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  ref.watch(authProvider.select((a) => a.current?.serverId));
  return _maps(await _read('supervision_list'));
}, retry: (_, _) => null);

final supervisionStepsProvider = FutureProvider.autoDispose.family<Map<String, dynamic>, String>((ref, id) async {
  final d = await _read('supervision_steps_list', {'p_supervision': id});
  return Map<String, dynamic>.from(d as Map);
}, retry: (_, _) => null);

final teacherReviewProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async => _maps(await _read('teacher_review_list')), retry: (_, _) => null);

Widget _card(Widget child) => Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: kLine)),
      child: Material(type: MaterialType.transparency, child: child), // le retour au toucher reste visible sur la carte
    );

Widget _failed(Object e, VoidCallback retry) => Column(mainAxisSize: MainAxisSize.min, children: [mNote('$e'.replaceFirst('Exception: ', '')), mButton('Réessayer', retry, dark: false)]);

InputDecoration _deco(String label) => InputDecoration(labelText: label, border: const OutlineInputBorder(), isDense: true);

/// Espace privé de l'enseignant : demande de validation, travaux, encadrements, événements.
class TeacherSpaceScreen extends ConsumerStatefulWidget {
  const TeacherSpaceScreen({super.key});

  @override
  ConsumerState<TeacherSpaceScreen> createState() => _TeacherSpaceScreenState();
}

class _TeacherSpaceScreenState extends ConsumerState<TeacherSpaceScreen> {
  final _grade = TextEditingController(), _institution = TextEditingController(), _department = TextEditingController(), _field = TextEditingController(), _bio = TextEditingController();
  final List<String> _specialties = [];
  bool _filled = false, _busy = false, _editing = false;

  @override
  void dispose() {
    for (final c in [_grade, _institution, _department, _field, _bio]) {
      c.dispose();
    }
    super.dispose();
  }

  void _fill(Map<String, dynamic>? t) {
    if (_filled) return;
    _filled = true;
    final me = ref.read(authProvider).current;
    // pré-remplissage seulement depuis un rattachement réel : jamais les valeurs par défaut d'un compte
    final rattache = (me?.departmentId ?? '').isNotEmpty;
    _grade.text = '${t?['grade'] ?? ''}';
    _institution.text = '${t?['institution'] ?? (rattache ? me!.institution : '')}';
    _department.text = '${t?['department'] ?? (rattache ? me!.department : '')}';
    _field.text = '${t?['field'] ?? ''}';
    _bio.text = '${t?['bio'] ?? ''}';
    _specialties.addAll([for (final x in (t?['specialties'] as List? ?? const [])) '$x']);
  }

  Future<void> _save() async {
    if (_institution.text.trim().length < 2) return gToast(context, 'Indiquez votre établissement.');
    if (_department.text.trim().length < 2) return gToast(context, 'Indiquez votre département.');
    setState(() => _busy = true);
    final r = await marcheCall('teacher_apply', {
      'p': {'grade': _grade.text.trim(), 'institution': _institution.text.trim(), 'department': _department.text.trim(), 'field': _field.text.trim(), 'specialties': _specialties, 'bio': _bio.text.trim()},
    });
    if (!mounted) return;
    setState(() => _busy = false);
    if (r.error != null) return gAlert(context, 'Enregistrement impossible', teacherError(r.error));
    setState(() => _editing = false);
    ref.invalidate(teacherMeProvider);
    gToast(context, r.data is Map && (r.data as Map)['status'] == 'approved' ? 'Profil enregistré.' : 'Demande envoyée pour validation.');
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(teacherMeProvider);
    return MarchePage(
      title: 'Espace enseignant',
      maxWidth: 760,
      child: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => _failed(e, () => ref.invalidate(teacherMeProvider)),
        data: (t) {
          _fill(t);
          final status = '${t?['status'] ?? ''}';
          final showForm = t == null || _editing || status == 'rejected';
          return ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 60), children: [
            if (t == null)
              Text('Demandez votre profil enseignant. Le chef de votre département ou l’administration le vérifie avant sa mise en ligne.', style: mst(13.5, c: kGrey).copyWith(height: 1.45))
            else
              _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_statusLabels[status] ?? status, style: mst(15, w: FontWeight.w800, c: status == 'approved' ? kGreen : (status == 'pending' ? kInk : kRed))),
                if ('${t['review_note'] ?? ''}'.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text('${t['review_note']}', style: mst(13, c: kGrey))),
                const SizedBox(height: 4),
                Text('${t['department']} · ${t['institution']}', style: mst(13, c: kGrey)),
              ])),
            if (status == 'approved') const _TeacherDashboard(),
            if (showForm && status != 'suspended') ...[
              const SizedBox(height: 10),
              TextField(controller: _grade, maxLength: 80, decoration: _deco('Grade ou fonction')),
              TextField(controller: _institution, key: const Key('teacher-institution'), maxLength: 120, decoration: _deco('Établissement')),
              TextField(controller: _department, key: const Key('teacher-department'), maxLength: 120, decoration: _deco('Département')),
              TextField(controller: _field, maxLength: 120, decoration: _deco('Filière')),
              TermsField(id: 'specialties', label: 'Spécialités', hint: 'Réseaux, béton armé…', values: _specialties, onChanged: () => setState(() {})),
              const SizedBox(height: 10),
              TextField(controller: _bio, minLines: 3, maxLines: 6, maxLength: 1500, decoration: _deco('Présentation académique et professionnelle')),
              mButton(t == null ? 'Envoyer ma demande' : 'Enregistrer', _busy ? null : _save, busy: _busy),
            ],
            if (t != null && !showForm && status != 'suspended') ...[
              mButton('Modifier mon profil', () => setState(() => _editing = true), dark: false, icon: Icons.edit_outlined),
              const SizedBox(height: 8),
              mButton('Voir ma page publique', () => context.push('/etudiant/${Backend.userId}?apercu=1'), dark: false, icon: Icons.visibility_outlined),
              if (status == 'approved') ...[
                const SizedBox(height: 8),
                mButton('Tableau de bord et agenda', () => context.push('/enseignant/tableau'), icon: Icons.dashboard_outlined),
                const SizedBox(height: 8),
                mButton('Mon espace de travail (sujets, ressources, encadrements)', () => context.push('/enseignant/travail'), icon: Icons.work_outline_rounded),
                mButton('Mes ateliers et conférences', () => context.push('/enseignant/evenements'), dark: false, icon: Icons.event_outlined),
              ],
            ],
            if (status == 'approved' || status == 'pending') const TeacherWorksEditor(),
            if (status == 'approved') ...[mSectionTitle('Encadrements', h: 0), const SupervisionList()],
          ]);
        },
      ),
    );
  }
}

/// Tableau de bord académique : des comptes calculés sur les données lues, et les raccourcis de l'enseignant.
class _TeacherDashboard extends ConsumerWidget {
  const _TeacherDashboard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final supervisions = ref.watch(supervisionsProvider).asData?.value;
    final works = ref.watch(teacherPublicProvider(Backend.userId ?? '')).asData?.value?['works'] as List?;
    int count(String status) => supervisions!.where((s) => s['as_teacher'] == true && s['status'] == status).length;
    Widget figure(String value, String label) => Container(
          width: 150,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: kLine)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(value, style: mst(22, w: FontWeight.w800)), Text(label, style: mst(12, c: kGrey))]),
        );
    Widget link(String label, IconData icon, VoidCallback onTap) => ActionChip(avatar: Icon(icon, size: 16, color: kViolet), label: Text(label, style: mst(12.5)), onPressed: onTap);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      mSectionTitle('Tableau de bord', h: 0),
      if (supervisions != null)
        Wrap(spacing: 8, runSpacing: 8, children: [
          figure('${count('pending')}', 'Demandes à traiter'),
          figure('${count('accepted')}', 'Encadrements en cours'),
          figure('${count('ended')}', 'Encadrements terminés'),
          if (works != null) figure('${works.length}', 'Publications et travaux'),
        ]),
      const SizedBox(height: 10),
      Wrap(spacing: 8, runSpacing: 8, children: [
        link('Messages', Icons.chat_bubble_outline, () => gOpen(context, '52')),
        link('Notifications', Icons.notifications_none, () => gOpen(context, '50')),
        link('Concours, hackathons et collaborations', Icons.emoji_events_outlined, () => context.push('/concours')),
        link('Suggestions pour moi', Icons.lightbulb_outline, () => context.push('/suggestions')),
        link('Mon passeport', Icons.verified_outlined, () => context.push('/passeport-activite/${Backend.userId}')),
      ]),
      const SizedBox(height: 10),
    ]);
  }
}

/// Publications, travaux et collaborations : ajout, modification, suppression.
class TeacherWorksEditor extends ConsumerWidget {
  const TeacherWorksEditor({super.key});

  Future<void> _edit(BuildContext context, WidgetRef ref, [Map<String, dynamic>? w]) async {
    final saved = await gDialog<bool>(context: context, builder: (_) => _WorkDialog(work: w));
    if (saved == true) ref.invalidate(teacherPublicProvider(Backend.userId ?? ''));
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, Map<String, dynamic> w) async {
    if (!await gConfirm(context, 'Supprimer « ${w['title']} » ?', 'Il disparaîtra de votre page publique.', yes: 'Supprimer') || !context.mounted) return;
    final r = await marcheCall('teacher_work_delete', {'p_id': w['id']});
    if (!context.mounted) return;
    if (r.error != null) return gToast(context, teacherError(r.error));
    ref.invalidate(teacherPublicProvider(Backend.userId ?? ''));
    gToast(context, 'Élément supprimé.');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(teacherPublicProvider(Backend.userId ?? ''));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      mSectionTitle('Publications, travaux et collaborations', h: 0),
      async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => _failed(e, () => ref.invalidate(teacherPublicProvider(Backend.userId ?? ''))),
        data: (t) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (final w in _maps(t?['works']))
            _card(Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${w['title']}', style: mst(14, w: FontWeight.w700)),
                Text([teacherWorkKinds['${w['kind']}'] ?? '', if (w['year'] != null) '${w['year']}'].join(' · '), style: mst(12, c: kGrey)),
              ])),
              IconButton(key: Key('work-edit-${w['id']}'), tooltip: 'Modifier', icon: const Icon(Icons.edit_outlined), onPressed: () => _edit(context, ref, w)),
              IconButton(key: Key('work-delete-${w['id']}'), tooltip: 'Supprimer', icon: const Icon(Icons.delete_outline), onPressed: () => _delete(context, ref, w)),
            ])),
        ]),
      ),
      mButton('Ajouter', () => _edit(context, ref), dark: false, icon: Icons.add),
    ]);
  }
}

class _WorkDialog extends StatefulWidget {
  const _WorkDialog({this.work});
  final Map<String, dynamic>? work;

  @override
  State<_WorkDialog> createState() => _WorkDialogState();
}

class _WorkDialogState extends State<_WorkDialog> {
  late String kind = '${widget.work?['kind'] ?? 'publication'}';
  late final title = TextEditingController(text: '${widget.work?['title'] ?? ''}');
  late final summary = TextEditingController(text: '${widget.work?['summary'] ?? ''}');
  late final link = TextEditingController(text: '${widget.work?['link'] ?? ''}');
  late final year = TextEditingController(text: '${widget.work?['year'] ?? ''}');
  String? error;
  bool busy = false;

  Future<void> _save() async {
    final l = link.text.trim(), y = year.text.trim();
    if (title.text.trim().length < 3) return setState(() => error = 'Titre : 3 caractères au moins.');
    if (l.isNotEmpty && !RegExp(r'^https?://\S+$').hasMatch(l)) return setState(() => error = 'Le lien doit commencer par http:// ou https://');
    if (y.isNotEmpty && ((int.tryParse(y) ?? 0) < 1960 || (int.tryParse(y) ?? 0) > 2100)) return setState(() => error = 'Année invalide.');
    setState(() => busy = true);
    final r = await marcheCall('teacher_work_save', {
      'p': {'id': widget.work?['id'] ?? '', 'kind': kind, 'title': title.text.trim(), 'summary': summary.text.trim(), 'link': l, 'year': y},
    });
    if (!mounted) return;
    if (r.error != null) {
      return setState(() {
        busy = false;
        error = teacherError(r.error);
      });
    }
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.work == null ? 'Ajouter un élément' : 'Modifier', style: mst(16, w: FontWeight.w800)),
        content: SizedBox(
          width: 460,
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Wrap(spacing: 8, children: [
                for (final k in teacherWorkKinds.entries) ChoiceChip(label: Text(k.value), selected: kind == k.key, onSelected: (_) => setState(() => kind = k.key)),
              ]),
              const SizedBox(height: 10),
              TextField(key: const Key('work-title'), controller: title, maxLength: 160, decoration: _deco('Titre')),
              TextField(controller: summary, minLines: 2, maxLines: 4, maxLength: 1000, decoration: _deco('Résumé')),
              TextField(controller: year, keyboardType: TextInputType.number, decoration: _deco('Année')),
              const SizedBox(height: 10),
              TextField(key: const Key('work-link'), controller: link, keyboardType: TextInputType.url, decoration: _deco('Lien (facultatif)')),
              if (error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(error!, style: mst(12.5, c: kRed))),
            ]),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: Text('Annuler', style: mst(13.5, w: FontWeight.w700))),
          TextButton(key: const Key('work-save'), onPressed: busy ? null : _save, child: Text('Enregistrer', style: mst(13.5, w: FontWeight.w700))),
        ],
      );
}

/// Encadrements de la personne connectée, côté enseignant comme côté étudiant.
class SupervisionList extends ConsumerWidget {
  const SupervisionList({super.key});

  Future<void> _call(BuildContext context, WidgetRef ref, String fn, Map<String, dynamic> params, String done) async {
    final r = await marcheCall(fn, params);
    if (!context.mounted) return;
    if (r.error != null) return gToast(context, teacherError(r.error));
    ref.invalidate(supervisionsProvider);
    gToast(context, done);
  }

  Future<void> _refuse(BuildContext context, WidgetRef ref, Map<String, dynamic> s) async {
    final why = await askText(context, title: 'Refuser la demande', body: 'Un mot pour l’étudiant.', hint: 'Je ne peux pas encadrer ce semestre…', ok: 'Refuser', min: 3);
    if (why == null || !context.mounted) return;
    await _call(context, ref, 'supervision_respond', {'p_id': s['id'], 'p_accept': false, 'p_answer': why.trim()}, 'Demande refusée.');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => ref.watch(supervisionsProvider).when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => _failed(e, () => ref.invalidate(supervisionsProvider)),
        data: (rows) => rows.isEmpty
            ? mNote('Aucune demande d’encadrement pour le moment.')
            : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                for (final s in rows)
                  _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${s['topic']}', style: mst(14.5, w: FontWeight.w700)),
                    Text('${s['other']} · ${_supervisionLabels['${s['status']}'] ?? ''}', style: mst(12.5, c: kGrey)),
                    if ('${s['message'] ?? ''}'.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text('${s['message']}', style: mst(13))),
                    if ('${s['project_title'] ?? ''}'.isNotEmpty) Text('Projet : ${s['project_title']}', style: mst(12.5, c: kGrey)),
                    if ('${s['answer'] ?? ''}'.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text('Réponse : ${s['answer']}', style: mst(12.5, c: kGrey))),
                    Wrap(spacing: 8, children: [
                      TextButton(onPressed: () => context.push('/etudiant/${s['other_id']}'), child: const Text('Voir le profil')),
                      if (s['status'] == 'accepted' || s['status'] == 'ended')
                        TextButton(key: Key('sup-steps-${s['id']}'), onPressed: () => context.push('/encadrements/${s['id']}'), child: const Text('Suivi')),
                      if (s['as_teacher'] == true && s['status'] == 'pending') ...[
                        TextButton(key: Key('sup-accept-${s['id']}'), onPressed: () => _call(context, ref, 'supervision_respond', {'p_id': s['id'], 'p_accept': true}, 'Encadrement accepté.'), child: const Text('Accepter')),
                        TextButton(key: Key('sup-refuse-${s['id']}'), onPressed: () => _refuse(context, ref, s), child: const Text('Refuser')),
                      ],
                      if (s['as_teacher'] != true && s['status'] == 'pending')
                        TextButton(key: Key('sup-withdraw-${s['id']}'), onPressed: () => _call(context, ref, 'supervision_end', {'p_id': s['id']}, 'Demande retirée.'), child: const Text('Retirer ma demande')),
                      if (s['status'] == 'accepted')
                        TextButton(
                          key: Key('sup-end-${s['id']}'),
                          onPressed: () async {
                            if (await gConfirm(context, 'Terminer cet encadrement ?', 'L’autre personne est prévenue.', yes: 'Terminer') && context.mounted) {
                              await _call(context, ref, 'supervision_end', {'p_id': s['id']}, 'Encadrement terminé.');
                            }
                          },
                          child: const Text('Terminer'),
                        ),
                    ]),
                  ])),
              ]),
      );
}

/// Suivi d'un encadrement : étapes, réalisations décrites, validation par l'enseignant.
class SupervisionStepsScreen extends ConsumerStatefulWidget {
  const SupervisionStepsScreen({super.key, required this.id});
  final String id;

  @override
  ConsumerState<SupervisionStepsScreen> createState() => _SupervisionStepsState();
}

class _SupervisionStepsState extends ConsumerState<SupervisionStepsScreen> {
  final _title = TextEditingController(), _due = TextEditingController();

  @override
  void dispose() {
    _title.dispose();
    _due.dispose();
    super.dispose();
  }

  Future<bool> _call(String fn, Map<String, dynamic> params, String done) async {
    final r = await marcheCall(fn, params);
    if (!mounted) return false;
    if (r.error != null) {
      await gAlert(context, 'Action impossible', teacherError(r.error));
      return false;
    }
    ref.invalidate(supervisionStepsProvider(widget.id));
    gToast(context, done);
    return true;
  }

  Future<void> _add() async {
    final title = _title.text.trim(), due = _due.text.trim();
    if (title.length < 3) return gToast(context, 'Décrivez l’étape en quelques mots.');
    if (due.isNotEmpty && DateTime.tryParse(due) == null) return gToast(context, 'Date invalide.');
    if (await _call('supervision_step_add', {'p_supervision': widget.id, 'p_title': title, 'p_due': due.isEmpty ? null : due}, 'Étape ajoutée.')) {
      _title.clear();
      _due.clear();
    }
  }

  Future<void> _done(Map<String, dynamic> x) async {
    final note = await askText(context, title: 'Étape réalisée', body: 'Décrivez ce qui a été fait (10 caractères au moins).', hint: 'Ce qui a été réalisé…', ok: 'Envoyer', min: 10);
    if (note == null || !mounted) return;
    await _call('supervision_step_update', {'p_step': x['id'], 'p_action': 'done', 'p_note': note.trim()}, 'Réalisation enregistrée.');
  }

  Future<void> _redo(Map<String, dynamic> x) async {
    final note = await askText(context, title: 'À reprendre', body: 'Dites ce qu’il faut corriger.', hint: 'Il manque…', ok: 'Envoyer', min: 5);
    if (note == null || !mounted) return;
    await _call('supervision_step_update', {'p_step': x['id'], 'p_action': 'redo', 'p_note': note.trim()}, 'Demande envoyée.');
  }

  @override
  Widget build(BuildContext context) => MarchePage(
        title: 'Suivi de l’encadrement',
        maxWidth: 760,
        child: ref.watch(supervisionStepsProvider(widget.id)).when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => _failed(e, () => ref.invalidate(supervisionStepsProvider(widget.id))),
              data: (d) {
                final steps = _maps(d['steps']);
                final teacher = d['as_teacher'] == true;
                final running = d['status'] == 'accepted';
                final validated = steps.where((x) => x['status'] == 'validated').length;
                return ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 60), children: [
                  Text('${d['topic']}', style: mst(16, w: FontWeight.w800)),
                  Text('${d['other']} · ${_supervisionLabels['${d['status']}'] ?? ''}', style: mst(12.5, c: kGrey)),
                  if (steps.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text('$validated étape(s) validée(s) sur ${steps.length}', style: mst(13, w: FontWeight.w700))),
                  const SizedBox(height: 12),
                  if (steps.isEmpty) mNote('Aucune étape pour le moment.'),
                  for (final x in steps)
                    _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${x['title']}', style: mst(14, w: FontWeight.w700)),
                      Text([_stepLabels['${x['status']}'] ?? '', if (x['due_on'] != null) 'échéance ${x['due_on']}'].join(' · '), style: mst(12.5, c: x['status'] == 'validated' ? kGreen : kGrey)),
                      if ('${x['work_note'] ?? ''}'.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text('Réalisé : ${x['work_note']}', style: mst(13))),
                      if ('${x['review_note'] ?? ''}'.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text('Retour : ${x['review_note']}', style: mst(12.5, c: kGrey))),
                      if (running)
                        Wrap(spacing: 8, children: [
                          if (x['status'] != 'validated') TextButton(key: Key('step-done-${x['id']}'), onPressed: () => _done(x), child: const Text('Déclarer réalisée')),
                          if (teacher && x['status'] == 'done') ...[
                            TextButton(key: Key('step-validate-${x['id']}'), onPressed: () => _call('supervision_step_update', {'p_step': x['id'], 'p_action': 'validate'}, 'Étape validée.'), child: const Text('Valider')),
                            TextButton(key: Key('step-redo-${x['id']}'), onPressed: () => _redo(x), child: const Text('À reprendre')),
                          ],
                        ]),
                    ])),
                  if (running) ...[
                    mSectionTitle('Nouvelle étape', h: 0),
                    TextField(key: const Key('step-title'), controller: _title, maxLength: 160, decoration: _deco('Ce qu’il faut faire')),
                    TextField(key: const Key('step-due'), controller: _due, readOnly: true, onTap: () => pickDateInto(context, _due), decoration: _deco('Échéance (facultatif)')),
                    const SizedBox(height: 8),
                    mButton('Ajouter l’étape', _add, icon: Icons.add),
                    mSectionTitle('Réunions, documents et corrections', h: 0),
                    SupervisionExchanges(id: widget.id, asTeacher: teacher),
                  ],
                ]);
              },
            ),
      );
}

/// « Mes encadrements » (étudiant) avec l'accès à l'annuaire des enseignants.
class SupervisionsScreen extends StatelessWidget {
  const SupervisionsScreen({super.key});

  @override
  Widget build(BuildContext context) => MarchePage(
        title: 'Mes encadrements',
        maxWidth: 760,
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 60), children: [
          mButton('Trouver un enseignant', () => context.push('/enseignants'), icon: Icons.search),
          const SizedBox(height: 8),
          mButton('Offres des enseignants (mentorat, expertise, formations)', () => context.push('/enseignants/offres'), dark: false, icon: Icons.workspace_premium_outlined),
          const SizedBox(height: 8),
          mButton('Mes prestations et séances', () => context.push('/prestations'), dark: false, icon: Icons.handshake_outlined),
          const SizedBox(height: 8),
          mButton('Mes soutenances', () => context.push('/soutenances'), dark: false, icon: Icons.school_outlined),
          const SizedBox(height: 12),
          const SupervisionList(),
        ]),
      );
}

/// Annuaire des enseignants validés : chaque ligne ouvre sa page publique.
class TeacherDirectoryScreen extends ConsumerStatefulWidget {
  const TeacherDirectoryScreen({super.key});

  @override
  ConsumerState<TeacherDirectoryScreen> createState() => _TeacherDirectoryScreenState();
}

class _TeacherDirectoryScreenState extends ConsumerState<TeacherDirectoryScreen> {
  final _q = TextEditingController();
  List<Map<String, dynamic>>? rows;
  String? error;
  int _asked = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final n = ++_asked;
    final r = await marcheCall('teacher_directory', {'p_query': _q.text.trim()});
    if (!mounted || n != _asked) return; // une réponse en retard n'écrase pas la recherche la plus récente
    setState(() {
      error = r.error == null ? null : teacherError(r.error);
      rows = r.error == null ? _maps(r.data) : null;
    });
  }

  @override
  Widget build(BuildContext context) => MarchePage(
        title: 'Enseignants',
        maxWidth: 760,
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 60), children: [
          TextField(key: const Key('teacher-search'), controller: _q, onChanged: (_) => _load(), decoration: _deco('Nom, département, spécialité').copyWith(prefixIcon: const Icon(Icons.search))),
          const SizedBox(height: 12),
          if (error != null)
            _failed(error!, _load)
          else if (rows == null)
            const Center(child: CircularProgressIndicator())
          else if (rows!.isEmpty)
            mNote('Aucun enseignant validé ne correspond.')
          else
            for (final t in rows!)
              _card(ListTile(
                contentPadding: EdgeInsets.zero,
                leading: PersonPhoto(name: '${t['name']}', url: '${t['avatar_url'] ?? ''}'),
                title: Text('${t['name']}', style: mst(14.5, w: FontWeight.w700)),
                subtitle: Text(['${t['grade']}', '${t['department']}', (t['specialties'] as List? ?? const []).join(', ')].where((e) => e.isNotEmpty).join(' · '), style: mst(12.5, c: kGrey)),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => context.push('/etudiant/${t['user_id']}'),
              )),
        ]),
      );
}

/// Validation des profils enseignants : chef du département concerné, direction, administration.
class TeacherReviewScreen extends ConsumerWidget {
  const TeacherReviewScreen({super.key});

  Future<void> _decide(BuildContext context, WidgetRef ref, Map<String, dynamic> t, String decision) async {
    var note = '';
    if (decision != 'approve') {
      final why = await askText(context, title: decision == 'reject' ? 'Refuser la demande' : 'Suspendre le profil', body: 'Le motif est envoyé à la personne.', hint: 'Motif…', ok: 'Confirmer', min: 5);
      if (why == null) return;
      note = why.trim();
    } else if (!await gConfirm(context, 'Valider ${t['name']} ?', 'Vous confirmez que cette personne enseigne dans ce département. Cela ne lui donne aucun droit d’administration.', yes: 'Valider')) {
      return;
    }
    if (!context.mounted) return;
    final r = await marcheCall('teacher_review', {'p_user': t['user_id'], 'p_decision': decision, 'p_note': note});
    if (!context.mounted) return;
    if (r.error != null) return gToast(context, teacherError(r.error));
    ref.invalidate(teacherReviewProvider);
    gToast(context, 'Décision enregistrée.');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => MarchePage(
        title: 'Profils enseignants',
        maxWidth: 760,
        child: ref.watch(teacherReviewProvider).when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => _failed(e, () => ref.invalidate(teacherReviewProvider)),
              data: (rows) => rows.isEmpty
                  ? mNote('Aucune demande à examiner.')
                  : ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 60), children: [
                      for (final t in rows)
                        _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${t['name']}', style: mst(15, w: FontWeight.w800)),
                          Text(_statusLabels['${t['status']}'] ?? '', style: mst(12.5, w: FontWeight.w700, c: t['status'] == 'approved' ? kGreen : kGrey)),
                          Text(['${t['grade']}', '${t['department']}', '${t['institution']}', '${t['field']}'].where((e) => e.isNotEmpty).join(' · '), style: mst(13, c: kGrey)),
                          Wrap(spacing: 8, children: [
                            if (t['status'] != 'approved') TextButton(key: Key('teacher-approve-${t['user_id']}'), onPressed: () => _decide(context, ref, t, 'approve'), child: const Text('Valider')),
                            if (t['status'] == 'pending') TextButton(key: Key('teacher-reject-${t['user_id']}'), onPressed: () => _decide(context, ref, t, 'reject'), child: const Text('Refuser')),
                            if (t['status'] == 'approved') TextButton(key: Key('teacher-suspend-${t['user_id']}'), onPressed: () => _decide(context, ref, t, 'suspend'), child: const Text('Suspendre')),
                          ]),
                        ])),
                    ]),
            ),
      );
}

/// Rubriques propres à l'enseignant sur sa page publique : 'parcours', 'travaux', 'encadres', 'evenements'.
class TeacherSection extends ConsumerWidget {
  const TeacherSection({super.key, required this.userId, required this.tab});
  final String userId, tab;

  Future<void> _request(BuildContext context, WidgetRef ref, [String? subject]) async {
    if (!await requireLogin(context, ref, 'demander un encadrement') || !context.mounted) return;
    final topic = subject ?? await askText(context, title: 'Demander un encadrement', body: 'Quel est le sujet de votre travail ?', hint: 'Sujet…', ok: 'Envoyer', min: 3);
    if (topic == null || !context.mounted) return;
    final r = await marcheCall('supervision_request', {'p_teacher': userId, 'p_topic': topic.trim()});
    if (!context.mounted) return;
    if (r.error != null) return gAlert(context, 'Demande impossible', teacherError(r.error));
    ref.invalidate(supervisionsProvider);
    gToast(context, 'Demande envoyée. La réponse arrive dans vos notifications.');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(authProvider.select((a) => a.current));
    final student = me != null && me.role == 1 && me.staff.isEmpty;
    return ref.watch(teacherPublicProvider(userId)).when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => _failed(e, () => ref.invalidate(teacherPublicProvider(userId))),
          data: (t) {
            if (t == null) return mNote('Ce profil enseignant n’est pas visible.');
            Widget empty(String s) => mNote(s);
            switch (tab) {
              case 'travaux':
                final works = _maps(t['works']);
                if (works.isEmpty) return empty('Aucune publication ni travail pour le moment.');
                return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  for (final w in works)
                    _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${w['title']}', style: mst(14.5, w: FontWeight.w700)),
                      Text([teacherWorkKinds['${w['kind']}'] ?? '', if (w['year'] != null) '${w['year']}'].join(' · '), style: mst(12, c: kGrey)),
                      if ('${w['summary'] ?? ''}'.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text('${w['summary']}', style: mst(13))),
                      if ('${w['link'] ?? ''}'.isNotEmpty) TextButton(onPressed: () => openUrl(context, '${w['link']}'), child: const Text('Ouvrir le lien')),
                    ])),
                  Text('Éléments déclarés par l’enseignant.', style: mst(11.5, c: kGrey)),
                ]);
              case 'encadres':
                final list = _maps(t['supervised']);
                if (list.isEmpty) return empty('Aucun projet encadré à montrer pour le moment.');
                return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  for (final p in list) _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('${p['title']}', style: mst(14.5, w: FontWeight.w700)), Text('${p['student']} · ${_supervisionLabels['${p['status']}'] ?? ''}', style: mst(12.5, c: kGrey))])),
                ]);
              case 'evenements':
                final list = _maps(t['events']);
                if (list.isEmpty) return empty('Aucun événement à venir.');
                return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  for (final e in list)
                    _card(ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('${e['title']}', style: mst(14.5, w: FontWeight.w700)),
                      subtitle: Text([_date('${e['starts_at']}'), '${e['place']}'].where((x) => x.isNotEmpty).join(' · '), style: mst(12.5, c: kGrey)),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => gOpen(context, '101'),
                    )),
                ]);
              default:
                final specialties = [for (final x in (t['specialties'] as List? ?? const [])) '$x'];
                return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  if (t['verified'] == true) Row(children: [const Icon(Icons.verified_rounded, size: 18, color: kGreen), const SizedBox(width: 6), Flexible(child: Text('Enseignant vérifié par l’établissement', style: mst(13, w: FontWeight.w700, c: kGreen)))]),
                  const SizedBox(height: 8),
                  Text(['${t['grade']}', '${t['department']}', '${t['institution']}', '${t['field']}'].where((e) => e.isNotEmpty).join(' · '), style: mst(13, c: kGrey)),
                  if ('${t['bio']}'.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: Text('${t['bio']}', style: mst(14).copyWith(height: 1.5))),
                  if (specialties.isNotEmpty) ...[mSectionTitle('Spécialités', h: 0), Wrap(spacing: 8, runSpacing: 8, children: [for (final s in specialties) Chip(label: Text(s, style: mst(12, w: FontWeight.w600)))])],
                  if (t['verified'] == true) ...[const SizedBox(height: 14), mButton('Profil académique complet', () => context.push('/enseignants/$userId/profil'), dark: false, icon: Icons.badge_outlined)],
                  if (student && t['verified'] == true) ...[const SizedBox(height: 14), mButton('Demander un encadrement', () => _request(context, ref), icon: Icons.school_outlined)],
                  if (me != null && t['verified'] == true) TeacherOpenContent(teacherId: userId, onAsk: student ? (s) => _request(context, ref, s) : null),
                ]);
            }
          },
        );
  }

  static String _date(String iso) {
    final d = DateTime.tryParse(iso)?.toLocal();
    return d == null ? '' : '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
  }
}
