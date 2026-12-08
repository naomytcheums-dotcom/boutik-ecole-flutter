import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../gen.dart' show gAlert, gConfirm, gDialog, gToast;
import '../i18n.dart' show Text;
import 'auth.dart';
import 'backend.dart';
import 'interests.dart' show TermsField;
import 'marche/marche_data.dart';
import 'marche/marche_widgets.dart';
import 'talents.dart' show askText;

/// Lot 4 : investisseur / accompagnateur de projets (migration 20261209030000). Acteur distinct de l'entreprise, validé par l'administration.
/// Aucune somme ne transite par Boutik-École : un « engagement » est une intention écrite, acceptée ou refusée par le porteur du projet.

const investorKinds = {'individual': 'Particulier', 'fund': 'Fonds ou société d’investissement', 'incubator': 'Incubateur', 'institution': 'Institution', 'association': 'Association'};
const supportTypes = {'funding': 'Financement', 'mentoring': 'Accompagnement', 'equipment': 'Matériel', 'incubation': 'Incubation', 'market': 'Accès au marché'};
const moneyNotice = 'Aucune somme ne transite par Boutik-École. Un engagement est une intention écrite : les conditions et la réglementation restent à traiter entre vous.';

const _statusLabels = {'pending': 'En attente de validation', 'approved': 'Profil validé', 'rejected': 'Demande refusée', 'suspended': 'Profil suspendu'};
const _dealLabels = {'open': 'En discussion', 'supported': 'Soutien accepté', 'closed': 'Clos'};
const _stateLabels = {'proposed': 'En attente de réponse', 'accepted': 'Accepté', 'refused': 'Refusé', 'cancelled': 'Retiré'};

String investorError(Object? e) => e == 'missing' ? 'L’espace investisseur n’est pas encore installé sur le serveur.' : Backend.userMessage('$e');

Future<Object?> _read(String fn, [Map<String, dynamic> params = const {}]) async {
  final r = await marcheCall(fn, params);
  if (r.error != null) throw Exception(investorError(r.error));
  return r.data;
}

List<Map<String, dynamic>> _maps(Object? d) => [for (final x in (d as List? ?? const [])) Map<String, dynamic>.from(x as Map)];
List<String> _strings(Object? d) => [for (final x in (d as List? ?? const [])) '$x'];

String investorDate(Object? iso) {
  final d = DateTime.tryParse('$iso')?.toLocal();
  if (d == null) return '';
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.day)}/${two(d.month)}/${d.year} à ${d.hour} h ${two(d.minute)}';
}

final investorMeProvider = FutureProvider.autoDispose<Map<String, dynamic>?>((ref) async {
  ref.watch(authProvider.select((a) => a.current?.serverId));
  final d = await _read('investor_me');
  return d is Map ? Map<String, dynamic>.from(d) : null;
}, retry: (_, _) => null);

final investorPublicProvider = FutureProvider.autoDispose.family<Map<String, dynamic>?, String>((ref, id) async {
  final d = await _read('investor_public', {'p_user': id});
  return d is Map ? Map<String, dynamic>.from(d) : null;
}, retry: (_, _) => null);

final dealsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  ref.watch(authProvider.select((a) => a.current?.serverId));
  return _maps(await _read('deal_list'));
}, retry: (_, _) => null);

final dealProvider = FutureProvider.autoDispose.family<Map<String, dynamic>, String>((ref, id) async => Map<String, dynamic>.from(await _read('deal_get', {'p_deal': id}) as Map), retry: (_, _) => null);

final investorReviewProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async => _maps(await _read('investor_review_list')), retry: (_, _) => null);

Widget _card(Widget child) => Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: kLine)),
      child: Material(type: MaterialType.transparency, child: child), // le retour au toucher reste visible sur la carte
    );

Widget _failed(Object e, VoidCallback retry) => Column(mainAxisSize: MainAxisSize.min, children: [mNote('$e'.replaceFirst('Exception: ', '')), mButton('Réessayer', retry, dark: false)]);

InputDecoration _deco(String label) => InputDecoration(labelText: label, border: const OutlineInputBorder(), isDense: true);

Widget _chips(List<String> labels) => Wrap(spacing: 8, runSpacing: 8, children: [for (final s in labels) Chip(label: Text(s, style: mst(12, w: FontWeight.w600)))]);

/// Espace de l'investisseur : demande de validation puis accès à la découverte, aux favoris et aux suivis.
class InvestorSpaceScreen extends ConsumerStatefulWidget {
  const InvestorSpaceScreen({super.key});

  @override
  ConsumerState<InvestorSpaceScreen> createState() => _InvestorSpaceScreenState();
}

class _InvestorSpaceScreenState extends ConsumerState<InvestorSpaceScreen> {
  final _org = TextEditingController(), _title = TextEditingController(), _bio = TextEditingController(), _criteria = TextEditingController();
  final List<String> _sectors = [];
  final Set<String> _types = {};
  String _kind = 'individual';
  bool _filled = false, _busy = false, _editing = false;

  @override
  void dispose() {
    for (final c in [_org, _title, _bio, _criteria]) {
      c.dispose();
    }
    super.dispose();
  }

  void _fill(Map<String, dynamic>? i) {
    if (_filled || i == null) return;
    _filled = true;
    _kind = '${i['kind'] ?? 'individual'}';
    _org.text = '${i['organisation'] ?? ''}';
    _title.text = '${i['title'] ?? ''}';
    _bio.text = '${i['bio'] ?? ''}';
    _criteria.text = '${i['criteria'] ?? ''}';
    _sectors.addAll(_strings(i['sectors']));
    _types.addAll(_strings(i['support_types']));
  }

  Future<void> _save() async {
    if (_kind != 'individual' && _org.text.trim().length < 2) return gToast(context, 'Indiquez le nom de votre structure.');
    if (_bio.text.trim().length < 30) return gToast(context, 'Présentez-vous en 30 caractères au moins.');
    if (_types.isEmpty) return gToast(context, 'Choisissez au moins un type de soutien.');
    setState(() => _busy = true);
    final r = await marcheCall('investor_apply', {
      'p': {'kind': _kind, 'organisation': _org.text.trim(), 'title': _title.text.trim(), 'bio': _bio.text.trim(), 'criteria': _criteria.text.trim(), 'sectors': _sectors, 'support_types': _types.toList()},
    });
    if (!mounted) return;
    setState(() => _busy = false);
    if (r.error != null) return gAlert(context, 'Enregistrement impossible', investorError(r.error));
    setState(() => _editing = false);
    ref.invalidate(investorMeProvider);
    gToast(context, r.data is Map && (r.data as Map)['status'] == 'approved' ? 'Profil enregistré.' : 'Demande envoyée pour validation.');
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(investorMeProvider);
    return MarchePage(
      title: 'Espace investisseur',
      maxWidth: 760,
      child: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => _failed(e, () => ref.invalidate(investorMeProvider)),
        data: (i) {
          _fill(i);
          final status = '${i?['status'] ?? ''}';
          final showForm = status != 'suspended' && (i == null || _editing || status == 'rejected');
          return ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 60), children: [
            Text(moneyNotice, style: mst(12.5, c: kGrey).copyWith(height: 1.45)),
            const SizedBox(height: 10),
            if (i != null)
              _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_statusLabels[status] ?? status, style: mst(15, w: FontWeight.w800, c: status == 'approved' ? kGreen : (status == 'pending' ? kInk : kRed))),
                if ('${i['review_note'] ?? ''}'.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text('${i['review_note']}', style: mst(13, c: kGrey))),
              ])),
            if (status == 'approved' && !showForm) ...[
              mButton('Découvrir les projets', () => context.push('/investisseur/projets'), icon: Icons.travel_explore),
              const SizedBox(height: 8),
              mButton('Mes favoris', () => context.push('/investisseur/projets?favoris=1'), dark: false, icon: Icons.bookmark_border),
              const SizedBox(height: 8),
              mButton('Mes suivis et soutiens', () => context.push('/suivis-projets'), dark: false, icon: Icons.handshake_outlined),
              const SizedBox(height: 8),
              mButton('Voir ma page publique', () => context.push('/etudiant/${Backend.userId}?apercu=1'), dark: false, icon: Icons.visibility_outlined),
              const SizedBox(height: 8),
            ],
            if (i != null && !showForm && status != 'suspended') mButton('Modifier mon profil', () => setState(() => _editing = true), dark: false, icon: Icons.edit_outlined),
            if (showForm) ...[
              Wrap(spacing: 8, runSpacing: 8, children: [for (final k in investorKinds.entries) ChoiceChip(label: Text(k.value), selected: _kind == k.key, onSelected: (_) => setState(() => _kind = k.key))]),
              const SizedBox(height: 10),
              if (_kind != 'individual') TextField(key: const Key('investor-org'), controller: _org, maxLength: 120, decoration: _deco('Nom de la structure')),
              TextField(controller: _title, maxLength: 80, decoration: _deco('Votre fonction')),
              TextField(key: const Key('investor-bio'), controller: _bio, minLines: 3, maxLines: 6, maxLength: 1500, decoration: _deco('Présentation (30 caractères au moins)')),
              mSectionTitle('Types de soutien proposés', h: 0),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final t in supportTypes.entries)
                  FilterChip(key: Key('support-${t.key}'), label: Text(t.value), selected: _types.contains(t.key), onSelected: (on) => setState(() => on ? _types.add(t.key) : _types.remove(t.key))),
              ]),
              TermsField(id: 'sectors', label: 'Secteurs recherchés', hint: 'Énergie, agriculture, BTP…', values: _sectors, onChanged: () => setState(() {})),
              const SizedBox(height: 10),
              TextField(controller: _criteria, minLines: 3, maxLines: 6, maxLength: 1500, decoration: _deco('Critères de sélection')),
              mButton(i == null ? 'Envoyer ma demande' : 'Enregistrer', _busy ? null : _save, busy: _busy),
            ],
          ]);
        },
      ),
    );
  }
}

/// Découverte : projets approuvés et publics, ceux des secteurs de l'investisseur en tête.
class InvestorProjectsScreen extends ConsumerStatefulWidget {
  const InvestorProjectsScreen({super.key, this.favorites = false});
  final bool favorites;

  @override
  ConsumerState<InvestorProjectsScreen> createState() => _InvestorProjectsScreenState();
}

class _InvestorProjectsScreenState extends ConsumerState<InvestorProjectsScreen> {
  final _q = TextEditingController();
  List<Map<String, dynamic>>? rows;
  String? error;
  int _asked = 0;
  final Set<String> _busy = {};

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
    final r = await marcheCall('investor_projects', {'p_query': _q.text.trim(), 'p_favorites': widget.favorites});
    if (!mounted || n != _asked) return;
    setState(() {
      error = r.error == null ? null : investorError(r.error);
      rows = r.error == null ? _maps(r.data) : null;
    });
  }

  Future<void> _favorite(Map<String, dynamic> p) async {
    final id = '${p['id']}';
    if (!_busy.add(id)) return;
    final r = await marcheCall('investor_favorite', {'p_project': id, 'p_on': p['favorite'] != true});
    _busy.remove(id);
    if (!mounted) return;
    if (r.error != null) return gToast(context, investorError(r.error));
    await _load();
  }

  Future<void> _contact(Map<String, dynamic> p) async {
    final msg = await askText(context, title: 'Demander des informations', body: '« ${p['title']} » · votre message est envoyé au porteur.', hint: 'Votre question…', ok: 'Envoyer', min: 10);
    if (msg == null || !mounted) return;
    final r = await marcheCall('deal_open', {'p_project': p['id'], 'p_message': msg.trim()});
    if (!mounted) return;
    if (r.error != null) return gAlert(context, 'Envoi impossible', investorError(r.error));
    ref.invalidate(dealsProvider);
    gToast(context, 'Demande envoyée. Suivez la réponse dans « Mes suivis ».');
    await _load();
  }

  @override
  Widget build(BuildContext context) => MarchePage(
        title: widget.favorites ? 'Projets favoris' : 'Découvrir les projets',
        maxWidth: 820,
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 60), children: [
          TextField(key: const Key('project-search'), controller: _q, onChanged: (_) => _load(), decoration: _deco('Titre, domaine, département').copyWith(prefixIcon: const Icon(Icons.search))),
          const SizedBox(height: 12),
          if (error != null)
            _failed(error!, _load)
          else if (rows == null)
            const Center(child: CircularProgressIndicator())
          else if (rows!.isEmpty)
            mNote(widget.favorites ? 'Aucun projet en favori.' : 'Aucun projet publié ne correspond pour le moment.')
          else
            for (final p in rows!)
              _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: Text('${p['title']}', style: mst(15, w: FontWeight.w800))),
                  IconButton(key: Key('fav-${p['id']}'), tooltip: p['favorite'] == true ? 'Retirer des favoris' : 'Ajouter aux favoris', icon: Icon(p['favorite'] == true ? Icons.bookmark : Icons.bookmark_border), onPressed: () => _favorite(p)),
                ]),
                Text(['${p['domain'] ?? ''}', '${p['progress'] ?? ''}', '${p['owner'] ?? ''}'].where((e) => e.isNotEmpty).join(' · '), style: mst(12.5, c: kGrey)),
                if (p['match'] == true) Text('Dans vos secteurs', style: mst(12, w: FontWeight.w700, c: kGreen)),
                if ('${p['summary'] ?? ''}'.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text('${p['summary']}', style: mst(13).copyWith(height: 1.45))),
                Wrap(spacing: 8, children: [
                  TextButton(key: Key('dossier-${p['id']}'), onPressed: () => context.push('/projet/${p['id']}'), child: const Text('Voir le dossier')),
                  if (p['deal'] == null)
                    TextButton(key: Key('contact-${p['id']}'), onPressed: () => _contact(p), child: const Text('Demander des informations'))
                  else
                    TextButton(onPressed: () => context.push('/suivis-projets/${p['deal']}'), child: const Text('Voir le suivi')),
                ]),
              ])),
        ]),
      );
}

/// Suivis : pour l'investisseur (« mes projets suivis ») comme pour le porteur (« intérêts reçus »).
class DealsScreen extends ConsumerWidget {
  const DealsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => MarchePage(
        title: 'Suivis de projets',
        maxWidth: 760,
        child: ref.watch(dealsProvider).when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => _failed(e, () => ref.invalidate(dealsProvider)),
              data: (rows) => rows.isEmpty
                  ? mNote('Aucun suivi pour le moment.')
                  : ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 60), children: [
                      for (final d in rows)
                        _card(ListTile(
                          key: Key('deal-${d['id']}'),
                          contentPadding: EdgeInsets.zero,
                          title: Text('${d['title']}', style: mst(14.5, w: FontWeight.w700)),
                          subtitle: Text(['${d['other']}', _dealLabels['${d['status']}'] ?? '', if (d['waiting'] == true) 'votre réponse est attendue'].join(' · '), style: mst(12.5, c: kGrey)),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () async {
                            await context.push('/suivis-projets/${d['id']}');
                            ref.invalidate(dealsProvider);
                          },
                        )),
                    ]),
            ),
      );
}

/// Un suivi : messages, rendez-vous, engagement, clôture.
class DealScreen extends ConsumerStatefulWidget {
  const DealScreen({super.key, required this.dealId});
  final String dealId;

  @override
  ConsumerState<DealScreen> createState() => _DealScreenState();
}

class _DealScreenState extends ConsumerState<DealScreen> {
  final _msg = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _msg.dispose();
    super.dispose();
  }

  Future<bool> _call(String fn, Map<String, dynamic> params, String done) async {
    if (_busy) return false;
    setState(() => _busy = true);
    final r = await marcheCall(fn, params);
    if (!mounted) return false;
    setState(() => _busy = false);
    if (r.error != null) {
      gAlert(context, 'Action impossible', investorError(r.error));
      return false;
    }
    ref.invalidate(dealProvider(widget.dealId));
    ref.invalidate(dealsProvider);
    if (done.isNotEmpty) gToast(context, done);
    return true;
  }

  Future<void> _send() async {
    final v = _msg.text.trim();
    if (v.length < 2) return;
    if (await _call('deal_message', {'p_deal': widget.dealId, 'p_body': v}, '')) _msg.clear();
  }

  Future<void> _meeting() async {
    final x = await gDialog<(DateTime, String)>(context: context, builder: (_) => const _MeetingDialog());
    if (x == null || !mounted) return;
    await _call('deal_meeting', {'p_deal': widget.dealId, 'p_at': x.$1.toUtc().toIso8601String(), 'p_place': x.$2}, 'Rendez-vous proposé.');
  }

  Future<void> _support() async {
    final x = await gDialog<(String, String)>(context: context, builder: (_) => const _SupportDialog());
    if (x == null || !mounted) return;
    await _call('deal_support', {'p_deal': widget.dealId, 'p_type': x.$1, 'p_terms': x.$2}, 'Proposition envoyée.');
  }

  Future<void> _accept(Map<String, dynamic> t) async {
    var public = false;
    if (t['kind'] == 'support') {
      final choix = await gDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('Accepter ce soutien ?', style: mst(16, w: FontWeight.w800)),
          content: Text('$moneyNotice\n\nVoulez-vous qu’il apparaisse sur la page publique de l’investisseur, avec le titre de votre projet ?', style: mst(13).copyWith(height: 1.45)),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text('Annuler', style: mst(13.5, w: FontWeight.w700))),
            TextButton(key: const Key('accept-private'), onPressed: () => Navigator.of(ctx).pop(false), child: Text('Accepter, en privé', style: mst(13.5, w: FontWeight.w700))),
            TextButton(key: const Key('accept-public'), onPressed: () => Navigator.of(ctx).pop(true), child: Text('Accepter et afficher', style: mst(13.5, w: FontWeight.w700))),
          ],
        ),
      );
      if (choix == null || !mounted) return;
      public = choix;
    }
    await _call('deal_answer', {'p_item': t['id'], 'p_accept': true, 'p_public': public}, 'Accepté.');
  }

  Future<void> _close() async {
    final why = await askText(context, title: 'Clore ce suivi', body: 'Le motif est envoyé à l’autre personne.', hint: 'Motif…', ok: 'Clore', min: 3);
    if (why == null || !mounted) return;
    await _call('deal_close', {'p_deal': widget.dealId, 'p_reason': why.trim()}, 'Suivi clos.');
  }

  @override
  Widget build(BuildContext context) => MarchePage(
        title: 'Suivi du projet',
        maxWidth: 760,
        child: ref.watch(dealProvider(widget.dealId)).when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => _failed(e, () => ref.invalidate(dealProvider(widget.dealId))),
              data: (d) {
                final items = _maps(d['items']);
                final closed = d['status'] == 'closed';
                return ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 60), children: [
                  Text('${d['title']}', style: mst(17, w: FontWeight.w800)),
                  Text('${d['other']} · ${_dealLabels['${d['status']}'] ?? ''}', style: mst(13, c: kGrey)),
                  Wrap(spacing: 8, children: [
                    TextButton(onPressed: () => context.push('/projet/${d['project']}'), child: const Text('Voir le dossier')),
                    TextButton(onPressed: () => context.push('/etudiant/${d['other_id']}'), child: const Text('Voir le profil')),
                  ]),
                  for (final t in items) _item(t, closed, d['as_investor'] == true),
                  if (!closed) ...[
                    const SizedBox(height: 6),
                    TextField(key: const Key('deal-input'), controller: _msg, minLines: 1, maxLines: 5, maxLength: 1500, decoration: _deco('Votre message')),
                    mButton('Envoyer', _busy ? null : _send, busy: _busy),
                    const SizedBox(height: 8),
                    mButton('Proposer un rendez-vous', _meeting, dark: false, icon: Icons.event_outlined),
                    if (d['as_investor'] == true) ...[const SizedBox(height: 8), mButton('Proposer un soutien', _support, dark: false, icon: Icons.handshake_outlined)],
                    const SizedBox(height: 8),
                    TextButton(key: const Key('deal-close'), onPressed: _close, child: Text('Clore ce suivi', style: mst(13, c: kRed))),
                  ],
                  const SizedBox(height: 8),
                  Text(moneyNotice, style: mst(11.5, c: kGrey).copyWith(height: 1.4)),
                ]);
              },
            ),
      );

  Widget _item(Map<String, dynamic> t, bool closed, bool asInvestor) {
    final mine = t['mine'] == true;
    final head = switch ('${t['kind']}') {
      'meeting' => 'Rendez-vous · ${investorDate(t['at'])}',
      'support' => 'Soutien proposé · ${supportTypes['${t['support_type']}'] ?? ''}',
      'closure' => 'Suivi clos',
      _ => mine ? 'Vous' : 'Message reçu',
    };
    return _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(head, style: mst(12.5, w: FontWeight.w800, c: mine ? kGrey : kInk)),
      if ('${t['place'] ?? ''}'.isNotEmpty) Text('${t['place']}', style: mst(13)),
      if ('${t['body'] ?? ''}'.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text('${t['body']}', style: mst(13.5).copyWith(height: 1.45))),
      if (_stateLabels['${t['state']}'] != null) Text(_stateLabels['${t['state']}']!, style: mst(12, w: FontWeight.w700, c: t['state'] == 'accepted' ? kGreen : kGrey)),
      if ('${t['answer'] ?? ''}'.isNotEmpty) Text('Réponse : ${t['answer']}', style: mst(12.5, c: kGrey)),
      if (t['state'] == 'proposed' && !closed)
        Wrap(spacing: 8, children: [
          if (!mine) TextButton(key: Key('item-accept-${t['id']}'), onPressed: () => _accept(t), child: const Text('Accepter')),
          if (!mine) TextButton(key: Key('item-refuse-${t['id']}'), onPressed: () => _call('deal_answer', {'p_item': t['id'], 'p_accept': false}, 'Refusé.'), child: const Text('Refuser')),
          if (mine)
            TextButton(
              key: Key('item-cancel-${t['id']}'),
              onPressed: () async {
                if (await gConfirm(context, 'Retirer cette proposition ?', 'L’autre personne est prévenue.', yes: 'Retirer')) await _call('deal_answer', {'p_item': t['id'], 'p_accept': false}, 'Proposition retirée.');
              },
              child: const Text('Retirer'),
            ),
        ]),
    ]));
  }
}

class _MeetingDialog extends StatefulWidget {
  const _MeetingDialog();

  @override
  State<_MeetingDialog> createState() => _MeetingDialogState();
}

class _MeetingDialogState extends State<_MeetingDialog> {
  final place = TextEditingController();
  DateTime? at;
  String? error;

  @override
  void dispose() {
    place.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final now = DateTime.now();
    final d = await showDatePicker(context: context, initialDate: at ?? now.add(const Duration(days: 3)), firstDate: now, lastDate: now.add(const Duration(days: 365)));
    if (d == null || !mounted) return;
    final t = await showTimePicker(context: context, initialTime: const TimeOfDay(hour: 10, minute: 0));
    if (t == null || !mounted) return;
    setState(() => at = DateTime(d.year, d.month, d.day, t.hour, t.minute));
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text('Proposer un rendez-vous', style: mst(16, w: FontWeight.w800)),
        content: SizedBox(
          width: 420,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            OutlinedButton(key: const Key('meeting-date'), onPressed: _pick, child: Text(at == null ? 'Choisir la date et l’heure' : investorDate(at!.toIso8601String()))),
            const SizedBox(height: 10),
            TextField(key: const Key('meeting-place'), controller: place, maxLength: 160, decoration: _deco('Lieu ou lien')),
            if (error != null) Text(error!, style: mst(12.5, c: kRed)),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: Text('Annuler', style: mst(13.5, w: FontWeight.w700))),
          TextButton(
            key: const Key('meeting-ok'),
            onPressed: () {
              if (at == null || !at!.isAfter(DateTime.now())) return setState(() => error = 'Choisissez une date à venir.');
              if (place.text.trim().length < 3) return setState(() => error = 'Indiquez le lieu ou le lien.');
              Navigator.of(context).pop((at!, place.text.trim()));
            },
            child: Text('Proposer', style: mst(13.5, w: FontWeight.w700)),
          ),
        ],
      );
}

class _SupportDialog extends StatefulWidget {
  const _SupportDialog();

  @override
  State<_SupportDialog> createState() => _SupportDialogState();
}

class _SupportDialogState extends State<_SupportDialog> {
  final terms = TextEditingController();
  String type = 'mentoring';
  String? error;

  @override
  void dispose() {
    terms.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text('Proposer un soutien', style: mst(16, w: FontWeight.w800)),
        content: SizedBox(
          width: 460,
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Wrap(spacing: 8, runSpacing: 8, children: [for (final t in supportTypes.entries) ChoiceChip(label: Text(t.value), selected: type == t.key, onSelected: (_) => setState(() => type = t.key))]),
              const SizedBox(height: 10),
              TextField(key: const Key('support-terms'), controller: terms, minLines: 3, maxLines: 6, maxLength: 1500, decoration: _deco('Ce que vous proposez, et à quelles conditions')),
              Text(moneyNotice, style: mst(11.5, c: kGrey)),
              if (error != null) Text(error!, style: mst(12.5, c: kRed)),
            ]),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: Text('Annuler', style: mst(13.5, w: FontWeight.w700))),
          TextButton(
            key: const Key('support-ok'),
            onPressed: () {
              if (terms.text.trim().length < 20) return setState(() => error = 'Décrivez l’engagement en 20 caractères au moins.');
              Navigator.of(context).pop((type, terms.text.trim()));
            },
            child: Text('Envoyer', style: mst(13.5, w: FontWeight.w700)),
          ),
        ],
      );
}

/// Validation des profils investisseurs : administration seule.
class InvestorReviewScreen extends ConsumerWidget {
  const InvestorReviewScreen({super.key});

  Future<void> _decide(BuildContext context, WidgetRef ref, Map<String, dynamic> i, String decision) async {
    var note = '';
    if (decision != 'approve') {
      final why = await askText(context, title: decision == 'reject' ? 'Refuser la demande' : 'Suspendre le profil', body: 'Le motif est envoyé à la personne.', hint: 'Motif…', ok: 'Confirmer', min: 5);
      if (why == null) return;
      note = why.trim();
    } else if (!await gConfirm(context, 'Valider ${i['name']} ?', 'Cette personne pourra consulter les projets publiés et contacter leurs porteurs. Vérifiez son identité avant de valider.', yes: 'Valider')) {
      return;
    }
    if (!context.mounted) return;
    final r = await marcheCall('investor_review', {'p_user': i['user_id'], 'p_decision': decision, 'p_note': note});
    if (!context.mounted) return;
    if (r.error != null) return gToast(context, investorError(r.error));
    ref.invalidate(investorReviewProvider);
    gToast(context, 'Décision enregistrée.');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => MarchePage(
        title: 'Profils investisseurs',
        maxWidth: 760,
        child: ref.watch(investorReviewProvider).when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => _failed(e, () => ref.invalidate(investorReviewProvider)),
              data: (rows) => rows.isEmpty
                  ? mNote('Aucune demande à examiner.')
                  : ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 60), children: [
                      for (final i in rows)
                        _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${i['name']}', style: mst(15, w: FontWeight.w800)),
                          Text(_statusLabels['${i['status']}'] ?? '', style: mst(12.5, w: FontWeight.w700, c: i['status'] == 'approved' ? kGreen : kGrey)),
                          Text([investorKinds['${i['kind']}'] ?? '', '${i['organisation']}', '${i['title']}'].where((e) => e.isNotEmpty).join(' · '), style: mst(13, c: kGrey)),
                          Padding(padding: const EdgeInsets.only(top: 6), child: Text('${i['bio']}', style: mst(13))),
                          if ('${i['criteria'] ?? ''}'.isNotEmpty) Text('Critères : ${i['criteria']}', style: mst(12.5, c: kGrey)),
                          Wrap(spacing: 8, children: [
                            if (i['status'] != 'approved') TextButton(key: Key('investor-approve-${i['user_id']}'), onPressed: () => _decide(context, ref, i, 'approve'), child: const Text('Valider')),
                            if (i['status'] == 'pending') TextButton(key: Key('investor-reject-${i['user_id']}'), onPressed: () => _decide(context, ref, i, 'reject'), child: const Text('Refuser')),
                            if (i['status'] == 'approved') TextButton(key: Key('investor-suspend-${i['user_id']}'), onPressed: () => _decide(context, ref, i, 'suspend'), child: const Text('Suspendre')),
                          ]),
                        ])),
                    ]),
            ),
      );
}

/// Rubriques propres à l'investisseur sur sa page publique : 'apercu', 'portefeuille'.
class InvestorSection extends ConsumerWidget {
  const InvestorSection({super.key, required this.userId, required this.tab});
  final String userId, tab;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ref.watch(investorPublicProvider(userId)).when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => _failed(e, () => ref.invalidate(investorPublicProvider(userId))),
        data: (i) {
          if (i == null) return mNote('Ce profil investisseur n’est pas visible.');
          if (tab == 'portefeuille') {
            final list = _maps(i['portfolio']);
            if (list.isEmpty) return mNote('Aucun projet soutenu affiché pour le moment.');
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (final p in list)
                _card(ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('${p['title']}', style: mst(14.5, w: FontWeight.w700)),
                  subtitle: Text(['${p['owner']}', _strings(p['support']).map((s) => supportTypes[s] ?? s).join(', ')].where((e) => e.isNotEmpty).join(' · '), style: mst(12.5, c: kGrey)),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/projet/${p['project']}'),
                )),
              Text('Soutiens acceptés par les porteurs, qui ont accepté leur affichage.', style: mst(11.5, c: kGrey)),
            ]);
          }
          final sectors = _strings(i['sectors']);
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (i['verified'] == true) Row(children: [const Icon(Icons.verified_rounded, size: 18, color: kGreen), const SizedBox(width: 6), Flexible(child: Text('Profil vérifié par Boutik-École', style: mst(13, w: FontWeight.w700, c: kGreen)))]),
            const SizedBox(height: 8),
            Text([investorKinds['${i['kind']}'] ?? '', '${i['organisation']}', '${i['title']}'].where((e) => e.isNotEmpty).join(' · '), style: mst(13, c: kGrey)),
            Padding(padding: const EdgeInsets.only(top: 10), child: Text('${i['bio']}', style: mst(14).copyWith(height: 1.5))),
            mSectionTitle('Types de soutien', h: 0),
            _chips([for (final t in _strings(i['support_types'])) supportTypes[t] ?? t]),
            if (sectors.isNotEmpty) ...[mSectionTitle('Secteurs recherchés', h: 0), _chips(sectors)],
            if ('${i['criteria'] ?? ''}'.isNotEmpty) ...[mSectionTitle('Critères de sélection', h: 0), Text('${i['criteria']}', style: mst(13.5).copyWith(height: 1.5))],
          ]);
        },
      );
}
