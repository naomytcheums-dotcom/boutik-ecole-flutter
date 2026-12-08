import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../gen.dart' show gAlert, gConfirm, gDialog, gToast;
import '../i18n.dart' show Text;
import 'auth.dart';
import 'backend.dart';
import 'contests.dart' show contestPublishParams, serverContestsProvider;
import 'date_pick.dart';
import 'marche/marche_data.dart';
import 'marche/marche_widgets.dart';
import 'talents.dart' show askText;

/// Lot 5 : concours et hackathons notés d'une entreprise vérifiée (équipes, dépôt, jury, classement) et leur validation par
/// l'administration (migration 20261209060000). Le serveur décide de tous les droits.

String orgContestError(Object? e) => e == 'missing' ? 'Les concours d’entreprise ne sont pas encore installés sur le serveur.' : Backend.userMessage('$e');

Future<List<Map<String, dynamic>>> _list(String fn) async {
  final r = await marcheCall(fn, const {});
  if (r.error != null) throw Exception(orgContestError(r.error));
  return _maps(r.data);
}

List<Map<String, dynamic>> _maps(Object? d) => [for (final x in (d is List ? d : const [])) Map<String, dynamic>.from(x as Map)];

final orgContestsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) {
  ref.watch(authProvider.select((a) => a.current?.serverId));
  return _list('contest_org_mine');
}, retry: (_, _) => null);

final contestQueueProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) {
  ref.watch(authProvider.select((a) => a.current?.serverId));
  return _list('contest_org_queue');
}, retry: (_, _) => null);

String _date(Object? iso) {
  final d = DateTime.tryParse('${iso ?? ''}')?.toLocal();
  if (d == null) return '';
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.day)}/${two(d.month)}/${d.year}';
}

String orgContestState(Map<String, dynamic> c) => switch ('${c['status']}') {
      'published' => 'Publié : inscriptions et dépôts',
      'judging' => 'Délibération du jury',
      'results' => 'Résultats publiés',
      'cancelled' => 'Annulé',
      _ => c['submitted'] == true ? 'En attente de validation' : 'Brouillon',
    };

Widget _card(Widget child) => Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: kLine)),
      child: Material(type: MaterialType.transparency, child: child),
    );

Widget _failed(Object e, VoidCallback retry) => Column(mainAxisSize: MainAxisSize.min, children: [mNote('$e'.replaceFirst('Exception: ', '')), mButton('Réessayer', retry, dark: false)]);

class OrgContestsScreen extends ConsumerWidget {
  const OrgContestsScreen({super.key});

  Future<void> _edit(BuildContext context, WidgetRef ref, Map<String, dynamic>? c) async {
    final params = await gDialog<Map<String, dynamic>>(context: context, builder: (_) => _ContestForm(initial: c));
    if (params == null || !context.mounted) return;
    await _call(context, ref, 'save_contest', params, params['p_publish'] == true && c?['status'] != 'published' ? 'Envoyé à l’administration.' : 'Enregistré.');
  }

  Future<void> _call(BuildContext context, WidgetRef ref, String fn, Map<String, dynamic> params, String done) async {
    final r = await marcheCall(fn, params);
    if (!context.mounted) return;
    if (r.error != null) return gAlert(context, 'Action refusée', orgContestError(r.error));
    ref.invalidate(orgContestsProvider);
    ref.invalidate(serverContestsProvider);
    gToast(context, done);
  }

  Future<void> _juror(BuildContext context, WidgetRef ref, String id) async {
    final mail = await askText(context, title: 'Désigner un juré', body: 'E-mail d’un enseignant validé ou d’un membre actif de votre équipe.', hint: 'prenom.nom@…', ok: 'Désigner', min: 5);
    if (mail == null || !context.mounted) return;
    await _call(context, ref, 'assign_contest_juror', {'p_contest': id, 'p_email': mail, 'p_add': true}, 'Juré désigné.');
  }

  Future<void> _status(BuildContext context, WidgetRef ref, String id, String status, String question, String detail) async {
    if (!await gConfirm(context, question, detail, yes: 'Confirmer') || !context.mounted) return;
    await _call(context, ref, 'set_contest_status', {'p_contest': id, 'p_status': status}, 'Enregistré.');
  }

  Future<void> _exclude(BuildContext context, WidgetRef ref, Map<String, dynamic> team) async {
    final why = await askText(context, title: 'Écarter « ${team['name']} »', body: 'Le capitaine reçoit le motif.', hint: 'Non-respect du règlement…', ok: 'Écarter', min: 5);
    if (why == null || !context.mounted) return;
    await _call(context, ref, 'moderate_contest_team', {'p_team': team['id'], 'p_hidden': true, 'p_reason': why}, 'Équipe écartée.');
  }

  Widget _contest(BuildContext context, WidgetRef ref, Map<String, dynamic> c) {
    final id = '${c['id']}';
    final status = '${c['status']}';
    final open = status == 'draft' || status == 'published' || status == 'judging';
    final teams = _maps(c['teams']);
    final jurors = _maps(c['jurors']);
    return _card(Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('${c['title']}', style: mst(16, w: FontWeight.w800)),
      Text(orgContestState(c), style: mst(12.5, w: FontWeight.w700, c: status == 'published' ? kGreen : kViolet)),
      Text('Inscriptions jusqu’au ${_date(c['reg_close_at'])} · dépôts jusqu’au ${_date(c['submit_close_at'])} · ${c['places']} équipes', style: mst(12, c: kGrey)),
      if (status == 'draft' && '${c['review_note'] ?? ''}'.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text('À corriger : ${c['review_note']}', style: mst(12.5, c: kRed))),
      if (jurors.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text('Jury : ${jurors.map((j) => '${j['name']}').join(', ')}', style: mst(12.5))),
      if (teams.isNotEmpty) mSectionTitle('Équipes (${teams.length})', h: 0),
      for (final t in teams)
        ListTile(
          contentPadding: EdgeInsets.zero,
          dense: true,
          title: Text('${t['name']} · ${t['members']} membre(s)${t['hidden'] == true ? ' · écartée' : ''}', style: mst(13, w: FontWeight.w700)),
          subtitle: Text(t['submitted'] == true ? '${t['project']} · ${t['notes']} note(s)\n${t['description']}${'${t['demo_url'] ?? ''}'.isEmpty ? '' : '\n${t['demo_url']}'}' : 'Aucun projet déposé', style: mst(12, c: kGrey)),
          trailing: t['hidden'] == true || !(status == 'published' || status == 'judging') ? null : TextButton(onPressed: () => _exclude(context, ref, t), child: const Text('Écarter')),
        ),
      if (open) ...[
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          if (status == 'draft' || status == 'published') OutlinedButton(onPressed: () => _edit(context, ref, c), child: Text(status == 'draft' ? 'Modifier' : 'Prolonger les dates ou les places')),
          if (status == 'draft' && c['submitted'] != true) FilledButton(onPressed: () => _edit(context, ref, c), child: const Text('Envoyer à validation')),
          OutlinedButton(onPressed: () => _juror(context, ref, id), child: const Text('Désigner un juré')),
          if (status == 'published') FilledButton(onPressed: () => _status(context, ref, id, 'judging', 'Ouvrir la délibération ?', 'Possible après la clôture des dépôts. Les jurés pourront noter.'), child: const Text('Ouvrir le jury')),
          if (status == 'judging') FilledButton(onPressed: () => _status(context, ref, id, 'results', 'Publier les résultats ?', 'Chaque projet doit avoir au moins deux notes.'), child: const Text('Publier les résultats')),
          TextButton(onPressed: () => _status(context, ref, id, 'cancelled', 'Annuler ce concours ?', 'Les équipes inscrites sont prévenues.'), child: const Text('Annuler le concours')),
        ]),
      ],
    ]));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => MarchePage(
        title: 'Mes concours notés',
        maxWidth: 760,
        child: ref.watch(orgContestsProvider).when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => _failed(e, () => ref.invalidate(orgContestsProvider)),
              data: (rows) => ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 60), children: [
                Text('Hackathons et concours avec équipes, dépôt des projets, jury et classement. L’administration valide avant publication. Pour une récompense en argent, publiez une annonce avec récompense.',
                    style: mst(12.5, c: kGrey).copyWith(height: 1.5)),
                const SizedBox(height: 12),
                mButton('Créer un concours noté', () => _edit(context, ref, null)),
                const SizedBox(height: 14),
                if (rows.isEmpty) mNote('Vous n’avez pas encore de concours noté.'),
                for (final c in rows) _contest(context, ref, c),
              ]),
            ),
      );
}

class _ContestForm extends StatefulWidget {
  const _ContestForm({this.initial});
  final Map<String, dynamic>? initial;

  @override
  State<_ContestForm> createState() => _ContestFormState();
}

class _ContestFormState extends State<_ContestForm> {
  late final Map<String, TextEditingController> _c;
  String? _error;

  bool get _locked => widget.initial != null && widget.initial!['status'] != 'draft';

  @override
  void initState() {
    super.initState();
    final i = widget.initial;
    String day(Object? iso) {
      final d = DateTime.tryParse('${iso ?? ''}')?.toLocal();
      return d == null ? '' : '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    }

    _c = {
      'titre': TextEditingController(text: '${i?['title'] ?? ''}'),
      'description': TextEditingController(text: '${i?['description'] ?? ''}'),
      'theme': TextEditingController(text: '${i?['theme'] ?? ''}'),
      'reglement': TextEditingController(text: '${i?['rules'] ?? ''}'),
      'lieu': TextEditingController(text: '${i?['city'] ?? 'Douala'}'),
      'inscriptions': TextEditingController(text: day(i?['reg_close_at'])),
      'depots': TextEditingController(text: day(i?['submit_close_at'])),
      'places': TextEditingController(text: '${i?['places'] ?? 20}'),
    };
  }

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _send(bool publish) {
    final p = contestPublishParams({for (final e in _c.entries) e.key: e.value.text});
    if (p == null) {
      setState(() => _error = 'Choisissez les deux dates de clôture.');
      return;
    }
    Navigator.pop(context, {...p, 'p_id': widget.initial?['id'], 'p_publish': publish, 'p_prize': 0, 'p_entry_fee': (widget.initial?['entry_fee'] as num?)?.toInt() ?? 0});
  }

  Widget _field(String key, String label, {int lines = 1, bool locked = false, bool date = false, bool number = false}) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TextField(
          key: Key('contest-$key'),
          controller: _c[key],
          enabled: !locked,
          maxLines: lines,
          keyboardType: number ? TextInputType.number : null,
          onTap: date ? () => pickDateInto(context, _c[key]!) : null,
          decoration: InputDecoration(labelText: label, border: const OutlineInputBorder(), isDense: true),
        ),
      );

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.initial == null ? 'Nouveau concours noté' : 'Modifier le concours'),
        content: SizedBox(
          width: 440,
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              _field('titre', 'Titre', locked: _locked),
              _field('description', 'Présentation et critères (30 caractères au moins)', lines: 3, locked: _locked),
              _field('theme', 'Thématique (facultatif)', locked: _locked),
              _field('reglement', 'Règlement accepté par les équipes (facultatif)', lines: 3, locked: _locked),
              _field('lieu', 'Lieu ou « En ligne »', locked: _locked),
              _field('inscriptions', 'Clôture des inscriptions', date: true),
              _field('depots', 'Clôture des dépôts', date: true),
              _field('places', 'Nombre d’équipes', number: true),
              if (_error != null) Text(_error!, style: mst(12.5, c: kRed)),
            ]),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Fermer')),
          if (!_locked) OutlinedButton(onPressed: () => _send(false), child: const Text('Garder en brouillon')),
          FilledButton(onPressed: () => _send(true), child: Text(_locked ? 'Enregistrer' : 'Envoyer à validation')),
        ],
      );
}

/// Administration : concours d'entreprise à valider avant publication.
class ContestReviewScreen extends ConsumerWidget {
  const ContestReviewScreen({super.key});

  Future<void> _decide(BuildContext context, WidgetRef ref, String id, bool approve) async {
    var note = '';
    if (!approve) {
      final why = await askText(context, title: 'Renvoyer à corriger', body: 'L’entreprise reçoit ce motif.', hint: 'Précisez le règlement…', ok: 'Renvoyer', min: 5);
      if (why == null) return;
      note = why;
    }
    if (!context.mounted) return;
    final r = await marcheCall('contest_org_decide', {'p_id': id, 'p_approve': approve, 'p_note': note});
    if (!context.mounted) return;
    if (r.error != null) return gAlert(context, 'Décision refusée', orgContestError(r.error));
    ref.invalidate(contestQueueProvider);
    ref.invalidate(serverContestsProvider);
    gToast(context, approve ? 'Concours publié.' : 'Renvoyé à l’entreprise.');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => MarchePage(
        title: 'Concours d’entreprise à valider',
        maxWidth: 760,
        child: ref.watch(contestQueueProvider).when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => _failed(e, () => ref.invalidate(contestQueueProvider)),
              data: (rows) => rows.isEmpty
                  ? mNote('Aucun concours en attente.')
                  : ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 60), children: [
                      for (final c in rows)
                        _card(Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          Text('${c['title']}', style: mst(16, w: FontWeight.w800)),
                          Text('${c['organizer']} · ${c['city']} · ${c['places']} équipes${(c['entry_fee'] as num? ?? 0) > 0 ? ' · inscription ${c['entry_fee']} FCFA' : ' · gratuit'}', style: mst(12, c: kGrey)),
                          Text('Inscriptions jusqu’au ${_date(c['reg_close_at'])} · dépôts jusqu’au ${_date(c['submit_close_at'])}', style: mst(12, c: kGrey)),
                          Padding(padding: const EdgeInsets.only(top: 8), child: Text('${c['description']}', style: mst(13.5).copyWith(height: 1.5))),
                          if ('${c['theme']}'.isNotEmpty) Text('Thématique : ${c['theme']}', style: mst(12.5)),
                          if ('${c['rules']}'.isNotEmpty) Text('Règlement : ${c['rules']}', style: mst(12.5)),
                          const SizedBox(height: 8),
                          Wrap(spacing: 8, runSpacing: 8, children: [
                            FilledButton(onPressed: () => _decide(context, ref, '${c['id']}', true), child: const Text('Valider et publier')),
                            OutlinedButton(onPressed: () => _decide(context, ref, '${c['id']}', false), child: const Text('Renvoyer à corriger')),
                          ]),
                        ])),
                    ]),
            ),
      );
}
