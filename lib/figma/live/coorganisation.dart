import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../gen.dart' show gAlert, gConfirm, gDialog, gToast;
import '../i18n.dart' show Text;
import 'auth.dart';
import 'backend.dart';
import 'marche/marche_data.dart';
import 'marche/marche_widgets.dart';
import 'talents.dart' show askText;

/// Lot 5 : co-organisation d'une annonce (concours, hackathon, appel à projets, formation) et inscriptions des étudiants
/// (migration 20261209040000). Les droits sont décidés par le serveur ; l'écran ne montre que ce qu'il autorise.

const participantKinds = {'student': 'Étudiants', 'teacher': 'Enseignants', 'company': 'Entreprises', 'institution': 'Établissements'};
const _partnerLabels = {'invited': 'Invitation envoyée', 'accepted': 'Partenaire', 'refused': 'Invitation refusée'};
const _participantLabels = {'applied': 'En attente', 'accepted': 'Inscription acceptée', 'refused': 'Non retenue', 'withdrawn': 'Retirée'};

String coorgError(Object? e) => e == 'missing' ? 'La co-organisation n’est pas encore installée sur le serveur.' : Backend.userMessage('$e');

Future<Object?> _read(String fn, [Map<String, dynamic> params = const {}]) async {
  final r = await marcheCall(fn, params);
  if (r.error != null) throw Exception(r.error == 'missing' ? 'missing' : coorgError(r.error));
  return r.data;
}

List<Map<String, dynamic>> _maps(Object? d) => [for (final x in (d is List ? d : const [])) Map<String, dynamic>.from(x as Map)];

final annPartnersProvider = FutureProvider.autoDispose.family<List<Map<String, dynamic>>, String>((ref, id) async => _maps(await _read('ann_partners_list', {'p_ann': id})), retry: (_, _) => null);

final annParticipationProvider = FutureProvider.autoDispose.family<Map<String, dynamic>?, String>((ref, id) async {
  ref.watch(authProvider.select((a) => a.current?.serverId));
  final d = await _read('ann_participation', {'p_ann': id});
  return d is Map ? Map<String, dynamic>.from(d) : null;
}, retry: (_, _) => null);

final annParticipantsProvider = FutureProvider.autoDispose.family<List<Map<String, dynamic>>, String>((ref, id) async => _maps(await _read('ann_participants_list', {'p_ann': id})), retry: (_, _) => null);

final coorgListProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  ref.watch(authProvider.select((a) => a.current?.serverId));
  return _maps(await _read('ann_coorg_list'));
}, retry: (_, _) => null);

Widget _card(Widget child) => Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: kLine)),
      child: Material(type: MaterialType.transparency, child: child),
    );

Widget _failed(Object e, VoidCallback retry) => Column(mainAxisSize: MainAxisSize.min, children: [mNote('$e'.replaceFirst('Exception: ', '')), mButton('Réessayer', retry, dark: false)]);

InputDecoration _deco(String label) => InputDecoration(labelText: label, border: const OutlineInputBorder(), isDense: true);

/// Bloc ajouté à la fiche d'une annonce : partenaires, inscription des participants, gestion pour les organisateurs.
/// Tant que le serveur ne connaît pas ces fonctions, le bloc reste vide (l'annonce garde son comportement d'avant).
class AnnouncementCoorgBlock extends ConsumerWidget {
  const AnnouncementCoorgBlock({super.key, required this.id});
  final String id;

  Future<void> _apply(BuildContext context, WidgetRef ref) async {
    final x = await gDialog<(String, String)>(context: context, builder: (_) => const _ApplyDialog());
    if (x == null || !context.mounted) return;
    final r = await marcheCall('ann_participate', {'p_ann': id, 'p_team': x.$1, 'p_motivation': x.$2});
    if (!context.mounted) return;
    if (r.error != null) return gAlert(context, 'Inscription impossible', coorgError(r.error));
    ref.invalidate(annParticipationProvider(id));
    gToast(context, 'Inscription envoyée aux organisateurs.');
  }

  Future<void> _withdraw(BuildContext context, WidgetRef ref) async {
    if (!await gConfirm(context, 'Retirer mon inscription ?', 'Votre place sera libérée.', yes: 'Retirer') || !context.mounted) return;
    final r = await marcheCall('ann_participation_withdraw', {'p_ann': id});
    if (!context.mounted) return;
    if (r.error != null) return gToast(context, coorgError(r.error));
    ref.invalidate(annParticipationProvider(id));
    gToast(context, 'Inscription retirée.');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final partners = ref.watch(annPartnersProvider(id)).asData?.value ?? const [];
    final p = ref.watch(annParticipationProvider(id)).asData?.value;
    final me = ref.watch(authProvider.select((a) => a.current));
    final student = me != null && me.role == 1 && me.staff.isEmpty;
    final eligible = p?['eligible'] as bool? ?? student;
    final audience = [for (final k in (p?['audience'] as List? ?? const ['student'])) participantKinds[k] ?? '$k'];
    final accepted = [for (final x in partners) if (x['status'] == 'accepted') x];
    final mine = p?['mine'] as String?;
    final manage = p?['can_manage'] == true;
    final showRegistration = p != null && (p['open'] == true || mine != null);
    if (accepted.isEmpty && !showRegistration && !manage) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (accepted.isNotEmpty)
          _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Co-organisé avec', style: mst(14, w: FontWeight.w800)),
            for (final x in accepted) Padding(padding: const EdgeInsets.only(top: 6), child: Text('${x['name']} · ${x['responsibility']}', style: mst(13))),
          ])),
        if (showRegistration)
          _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Inscription sur Boutik-École', style: mst(14, w: FontWeight.w800)),
            Text('Ouverte aux : ${audience.join(', ').toLowerCase()}', style: mst(12.5, c: kGrey)),
            if (p['capacity'] != null) Text('${p['taken']} place(s) prise(s) sur ${p['capacity']}', style: mst(12.5, c: kGrey)),
            if (mine != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(_participantLabels[mine] ?? mine, style: mst(13.5, w: FontWeight.w700, c: mine == 'accepted' ? kGreen : kInk))),
            if ('${p['mine_note'] ?? ''}'.isNotEmpty) Text('${p['mine_note']}', style: mst(12.5, c: kGrey)),
            const SizedBox(height: 8),
            if (mine == 'applied' || mine == 'accepted')
              mButton('Retirer mon inscription', () => _withdraw(context, ref), dark: false)
            else if (p['open'] == true && (eligible || me == null) && mine != 'refused')
              mButton('S’inscrire', () async {
                if (!await requireLogin(context, ref, 'vous inscrire') || !context.mounted) return;
                await _apply(context, ref);
              }, icon: Icons.how_to_reg_outlined),
          ])),
        if (manage) mButton('Organiser : partenaires et inscrits', () => context.push('/concours/$id/organisation'), dark: false, icon: Icons.groups_outlined),
      ]),
    );
  }
}

/// Espace d'organisation d'une annonce : ouverture des inscriptions, participants, partenaires.
class AnnouncementOrganiseScreen extends ConsumerStatefulWidget {
  const AnnouncementOrganiseScreen({super.key, required this.id});
  final String id;

  @override
  ConsumerState<AnnouncementOrganiseScreen> createState() => _AnnouncementOrganiseState();
}

class _AnnouncementOrganiseState extends ConsumerState<AnnouncementOrganiseScreen> {
  final _capacity = TextEditingController();
  final _audience = <String>{'student'};
  bool _filled = false;

  String get id => widget.id;

  @override
  void dispose() {
    _capacity.dispose();
    super.dispose();
  }

  void _refresh() {
    ref.invalidate(annPartnersProvider(id));
    ref.invalidate(annParticipationProvider(id));
    ref.invalidate(annParticipantsProvider(id));
  }

  Future<void> _call(String fn, Map<String, dynamic> params, String done) async {
    final r = await marcheCall(fn, params);
    if (!mounted) return;
    if (r.error != null) {
      await gAlert(context, 'Action impossible', coorgError(r.error));
      return;
    }
    _refresh();
    gToast(context, done);
  }

  Future<void> _registration(bool open) async {
    final t = _capacity.text.trim();
    final n = t.isEmpty ? null : int.tryParse(t);
    if (t.isNotEmpty && (n == null || n < 1)) return gToast(context, 'Nombre de places invalide.');
    if (_audience.isEmpty) return gToast(context, 'Choisissez au moins un public.');
    await _call('ann_registration_set', {'p_ann': id, 'p_open': open, 'p_capacity': n, 'p_audience': [for (final k in participantKinds.keys) if (_audience.contains(k)) k]}, open ? 'Inscriptions ouvertes.' : 'Inscriptions fermées.');
  }

  Future<void> _refuse(Map<String, dynamic> x) async {
    final why = await askText(context, title: 'Ne pas retenir ${x['name']}', body: 'Le motif est envoyé à la personne inscrite.', hint: 'Motif…', ok: 'Confirmer', min: 3);
    if (why == null || !mounted) return;
    await _call('ann_participant_decide', {'p_ann': id, 'p_user': x['user_id'], 'p_accept': false, 'p_note': why.trim()}, 'Réponse envoyée.');
  }

  Future<void> _invite() async {
    final done = await gDialog<bool>(context: context, builder: (_) => _InviteDialog(announcement: id));
    if (done == true) _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(annParticipationProvider(id));
    return MarchePage(
      title: 'Organisation',
      maxWidth: 760,
      child: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => _failed(coorgError('$e'.replaceFirst('Exception: ', '')), _refresh),
        data: (p) {
          if (p == null || p['can_manage'] != true) return mNote('Cette annonce n’est pas gérée par votre organisation.');
          final main = p['is_main'] == true;
          final enabled = p['enabled'] == true;
          if (!_filled) {
            _filled = true;
            _capacity.text = p['capacity'] == null ? '' : '${p['capacity']}';
            final saved = p['audience'] as List?;
            if (saved != null && saved.isNotEmpty) {
              _audience
                ..clear()
                ..addAll(saved.map((k) => '$k'));
            }
          }
          return ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 60), children: [
            mSectionTitle('Inscriptions', h: 0),
            Text(enabled ? 'Ouvertes jusqu’à la date limite.' : 'Fermées : les participants passent par le site officiel.', style: mst(13, c: kGrey)),
            if (main) ...[
              const SizedBox(height: 8),
              Text('Qui peut s’inscrire', style: mst(13, w: FontWeight.w700)),
              Wrap(spacing: 8, children: [
                for (final k in participantKinds.entries)
                  FilterChip(key: Key('audience-${k.key}'), label: Text(k.value), selected: _audience.contains(k.key), onSelected: (v) => setState(() => v ? _audience.add(k.key) : _audience.remove(k.key))),
              ]),
              const SizedBox(height: 8),
              TextField(key: const Key('coorg-capacity'), controller: _capacity, keyboardType: TextInputType.number, decoration: _deco('Nombre de places (vide = illimité)')),
              const SizedBox(height: 8),
              mButton(enabled ? 'Enregistrer le nombre de places' : 'Ouvrir les inscriptions', () => _registration(true)),
              if (enabled) ...[const SizedBox(height: 8), mButton('Fermer les inscriptions', () => _registration(false), dark: false)],
            ],
            mSectionTitle('Inscrits', h: 0),
            ref.watch(annParticipantsProvider(id)).when(
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (e, _) => _failed(e, _refresh),
                  data: (rows) => rows.isEmpty
                      ? mNote('Aucune inscription pour le moment.')
                      : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          for (final x in rows)
                            _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text('${x['name']}${'${x['team']}'.isEmpty ? '' : ' · équipe ${x['team']}'}', style: mst(14.5, w: FontWeight.w700)),
                              Text(_participantLabels['${x['status']}'] ?? '', style: mst(12.5, c: kGrey)),
                              Padding(padding: const EdgeInsets.only(top: 6), child: Text('${x['motivation']}', style: mst(13))),
                              Wrap(spacing: 8, children: [
                                TextButton(onPressed: () => context.push('/etudiant/${x['user_id']}'), child: const Text('Voir le profil')),
                                if (x['status'] == 'applied' || x['status'] == 'refused')
                                  TextButton(key: Key('part-accept-${x['user_id']}'), onPressed: () => _call('ann_participant_decide', {'p_ann': id, 'p_user': x['user_id'], 'p_accept': true}, 'Inscription acceptée.'), child: const Text('Accepter')),
                                if (x['status'] == 'applied' || x['status'] == 'accepted') TextButton(key: Key('part-refuse-${x['user_id']}'), onPressed: () => _refuse(x), child: const Text('Ne pas retenir')),
                              ]),
                            ])),
                        ]),
                ),
            mSectionTitle('Organisations partenaires', h: 0),
            ref.watch(annPartnersProvider(id)).when(
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (e, _) => _failed(e, _refresh),
                  data: (rows) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    if (rows.isEmpty) mNote('Aucun partenaire pour le moment.'),
                    for (final x in rows)
                      _card(Row(children: [
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${x['name']}', style: mst(14, w: FontWeight.w700)),
                          Text('${x['responsibility']}', style: mst(12.5)),
                          Text([_partnerLabels['${x['status']}'] ?? '', if (x['can_manage'] == true) 'gère les inscriptions'].join(' · '), style: mst(12, c: kGrey)),
                        ])),
                        if (main)
                          IconButton(
                            key: Key('partner-remove-${x['org_id']}'),
                            tooltip: 'Retirer',
                            icon: const Icon(Icons.close),
                            onPressed: () async {
                              if (await gConfirm(context, 'Retirer ${x['name']} ?', 'Cette organisation est prévenue.', yes: 'Retirer')) await _call('ann_partner_remove', {'p_ann': id, 'p_org': x['org_id']}, 'Partenaire retiré.');
                            },
                          ),
                      ])),
                    if (main) mButton('Inviter une organisation', _invite, dark: false, icon: Icons.person_add_alt),
                  ]),
                ),
          ]);
        },
      ),
    );
  }
}

/// Invitations et partenariats reçus par mon organisation.
class CoorgListScreen extends ConsumerWidget {
  const CoorgListScreen({super.key});

  Future<void> _call(BuildContext context, WidgetRef ref, String fn, Map<String, dynamic> params, String done) async {
    final r = await marcheCall(fn, params);
    if (!context.mounted) return;
    if (r.error != null) return gToast(context, coorgError(r.error));
    ref.invalidate(coorgListProvider);
    gToast(context, done);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => MarchePage(
        title: 'Co-organisations',
        maxWidth: 760,
        child: ref.watch(coorgListProvider).when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => _failed(coorgError('$e'.replaceFirst('Exception: ', '')), () => ref.invalidate(coorgListProvider)),
              data: (rows) => rows.isEmpty
                  ? mNote('Aucune invitation pour le moment.')
                  : ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 60), children: [
                      for (final x in rows)
                        _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${x['title']}', style: mst(14.5, w: FontWeight.w800)),
                          Text('Proposé par ${x['organizer']} · ${_partnerLabels['${x['status']}'] ?? ''}', style: mst(12.5, c: kGrey)),
                          Padding(padding: const EdgeInsets.only(top: 4), child: Text('Votre rôle : ${x['responsibility']}', style: mst(13))),
                          Wrap(spacing: 8, children: [
                            if (x['status'] == 'invited') ...[
                              TextButton(key: Key('coorg-accept-${x['announcement']}'), onPressed: () => _call(context, ref, 'ann_partner_respond', {'p_ann': x['announcement'], 'p_accept': true, 'p_org': x['org_id']}, 'Co-organisation acceptée.'), child: const Text('Accepter')),
                              TextButton(key: Key('coorg-refuse-${x['announcement']}'), onPressed: () => _call(context, ref, 'ann_partner_respond', {'p_ann': x['announcement'], 'p_accept': false, 'p_org': x['org_id']}, 'Invitation refusée.'), child: const Text('Refuser')),
                            ],
                            if (x['ann_status'] == 'published') TextButton(onPressed: () => context.push('/concours/${x['announcement']}'), child: const Text('Voir l’annonce')),
                            if (x['status'] == 'accepted' && x['can_manage'] == true) TextButton(onPressed: () => context.push('/concours/${x['announcement']}/organisation'), child: const Text('Gérer les inscrits')),
                            if (x['status'] == 'accepted')
                              TextButton(
                                key: Key('coorg-leave-${x['announcement']}'),
                                onPressed: () async {
                                  if (await gConfirm(context, 'Quitter cette co-organisation ?', 'L’organisateur est prévenu.', yes: 'Quitter') && context.mounted) {
                                    await _call(context, ref, 'ann_partner_remove', {'p_ann': x['announcement'], 'p_org': x['org_id']}, 'Vous avez quitté la co-organisation.');
                                  }
                                },
                                child: const Text('Quitter'),
                              ),
                          ]),
                        ])),
                    ]),
            ),
      );
}

class _ApplyDialog extends StatefulWidget {
  const _ApplyDialog();

  @override
  State<_ApplyDialog> createState() => _ApplyDialogState();
}

class _ApplyDialogState extends State<_ApplyDialog> {
  final team = TextEditingController(), why = TextEditingController();
  String? error;

  @override
  void dispose() {
    team.dispose();
    why.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text('S’inscrire', style: mst(16, w: FontWeight.w800)),
        content: SizedBox(
          width: 440,
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: team, maxLength: 80, decoration: _deco('Nom d’équipe (facultatif)')),
              TextField(key: const Key('apply-why'), controller: why, minLines: 3, maxLines: 6, maxLength: 1000, decoration: _deco('Votre motivation')),
              if (error != null) Text(error!, style: mst(12.5, c: kRed)),
            ]),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: Text('Annuler', style: mst(13.5, w: FontWeight.w700))),
          TextButton(
            key: const Key('apply-ok'),
            onPressed: () {
              if (why.text.trim().length < 20) return setState(() => error = 'Expliquez votre motivation en 20 caractères au moins.');
              Navigator.of(context).pop((team.text.trim(), why.text.trim()));
            },
            child: Text('Envoyer', style: mst(13.5, w: FontWeight.w700)),
          ),
        ],
      );
}

class _InviteDialog extends StatefulWidget {
  const _InviteDialog({required this.announcement});
  final String announcement;

  @override
  State<_InviteDialog> createState() => _InviteDialogState();
}

class _InviteDialogState extends State<_InviteDialog> {
  final name = TextEditingController(), role = TextEditingController();
  List<Map<String, dynamic>> found = const [];
  Map<String, dynamic>? picked;
  bool manage = false, busy = false;
  String? error;
  int _asked = 0;

  @override
  void dispose() {
    name.dispose();
    role.dispose();
    super.dispose();
  }

  Future<void> _search(String q) async {
    final n = ++_asked;
    final r = await marcheCall('ann_partner_search', {'p_q': q.trim()});
    if (!mounted || n != _asked) return;
    setState(() {
      error = r.error == null ? null : coorgError(r.error);
      found = r.error == null ? _maps(r.data) : const [];
    });
  }

  Future<void> _send() async {
    if (picked == null) return setState(() => error = 'Choisissez une organisation dans la liste.');
    if (role.text.trim().length < 3) return setState(() => error = 'Précisez sa responsabilité.');
    setState(() => busy = true);
    final r = await marcheCall('ann_partner_invite', {'p_ann': widget.announcement, 'p_org': picked!['id'], 'p_responsibility': role.text.trim(), 'p_can_manage': manage});
    if (!mounted) return;
    if (r.error != null) {
      return setState(() {
        busy = false;
        error = coorgError(r.error);
      });
    }
    gToast(context, 'Invitation envoyée.');
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text('Inviter une organisation', style: mst(16, w: FontWeight.w800)),
        content: SizedBox(
          width: 440,
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (picked == null) ...[
                TextField(key: const Key('partner-search'), controller: name, onChanged: _search, decoration: _deco('Nom de l’organisation')),
                for (final x in found) ListTile(key: Key('partner-${x['id']}'), contentPadding: EdgeInsets.zero, title: Text('${x['name']}', style: mst(13.5)), onTap: () => setState(() => picked = x)),
              ] else
                InputChip(label: Text('${picked!['name']}'), onDeleted: () => setState(() => picked = null)),
              const SizedBox(height: 10),
              TextField(key: const Key('partner-role'), controller: role, maxLength: 300, decoration: _deco('Sa responsabilité (jury, salle, matériel…)')),
              CheckboxListTile(key: const Key('partner-manage'), contentPadding: EdgeInsets.zero, value: manage, onChanged: (v) => setState(() => manage = v == true), title: Text('Peut gérer les inscriptions', style: mst(13))),
              if (error != null) Text(error!, style: mst(12.5, c: kRed)),
            ]),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: Text('Annuler', style: mst(13.5, w: FontWeight.w700))),
          TextButton(key: const Key('partner-send'), onPressed: busy ? null : _send, child: Text('Inviter', style: mst(13.5, w: FontWeight.w700))),
        ],
      );
}
