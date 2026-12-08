import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../gen.dart' show gDialog, gToast;
import '../i18n.dart' show Text;
import 'auth.dart';
import 'backend.dart';
import 'marche/marche_data.dart';
import 'marche/marche_widgets.dart';
import 'reels.dart';

/// Lot 2 : centres d'intérêt de chacun, public visé par une publication et fil « Pour mon domaine » (migration 20261209010000).
/// Le ciblage n'est pas un droit d'accès : il sert à proposer et à prévenir, la publication reste visible comme les autres.

const interestGroups = [
  ('sectors', 'Secteurs d’activité', 'BTP, santé, numérique…'),
  ('fields', 'Filières', 'Génie civil, informatique…'),
  ('skills', 'Compétences', 'AutoCAD, soudure, comptabilité…'),
  ('interests', 'Centres d’intérêt', 'Entrepreneuriat, énergie solaire…'),
];

const audienceKinds = {'student': 'Étudiants', 'teacher': 'Enseignants', 'company': 'Entreprises'};

Map<String, List<String>> _lists(Object? data) => {
      for (final k in ['sectors', 'fields', 'skills', 'interests', 'kinds']) k: [for (final x in ((data is Map ? data[k] : null) as List? ?? const [])) '$x'],
    };

/// Une rubrique de mots-clés : puces retirables et champ d'ajout (12 au plus, 40 caractères, sans doublon).
class TermsField extends StatefulWidget {
  const TermsField({super.key, required this.id, required this.label, required this.hint, required this.values, required this.onChanged});
  final String id, label, hint;
  final List<String> values;
  final VoidCallback onChanged;

  @override
  State<TermsField> createState() => _TermsFieldState();
}

class _TermsFieldState extends State<TermsField> {
  final _c = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _add() {
    final added = _c.text.split(RegExp(r'[,;\n]')).map((e) => e.trim()).where((e) => e.isNotEmpty);
    for (final v in added) {
      if (widget.values.any((x) => x.toLowerCase() == v.toLowerCase())) continue;
      if (widget.values.length >= 12) {
        gToast(context, '12 choix au plus par rubrique.');
        break;
      }
      widget.values.add(v.length > 40 ? v.substring(0, 40) : v);
    }
    _c.clear();
    setState(() {});
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        mSectionTitle(widget.label, h: 0),
        if (widget.values.isNotEmpty)
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final v in widget.values)
              InputChip(
                label: Text(v, style: mst(12.5, w: FontWeight.w600)),
                onDeleted: () {
                  setState(() => widget.values.remove(v));
                  widget.onChanged();
                },
              ),
          ]),
        const SizedBox(height: 6),
        TextField(
          key: Key('terms-${widget.id}'),
          controller: _c,
          onSubmitted: (_) => _add(),
          textInputAction: TextInputAction.done,
          style: mst(14),
          decoration: InputDecoration(
            hintText: widget.hint,
            isDense: true,
            border: const OutlineInputBorder(),
            suffixIcon: IconButton(key: Key('terms-add-${widget.id}'), tooltip: 'Ajouter', icon: const Icon(Icons.add_rounded), onPressed: _add),
          ),
        ),
      ]);
}

/// « Mes centres d'intérêt » : espace privé, lisible par la personne seule.
class InterestsScreen extends ConsumerStatefulWidget {
  const InterestsScreen({super.key, this.welcome = false});

  /// Étape de l'inscription : explication, « Plus tard » possible, retour à la suite du parcours après l'enregistrement.
  final bool welcome;

  @override
  ConsumerState<InterestsScreen> createState() => _InterestsScreenState();
}

class _InterestsScreenState extends ConsumerState<InterestsScreen> {
  Map<String, List<String>>? values;
  bool notify = false, busy = false, dirty = false;
  String? error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => error = null);
    final r = await marcheCall('interests_get', const {});
    if (!mounted) return;
    if (r.error != null || r.data is! Map) return setState(() => error = r.error == 'missing' ? 'Les centres d’intérêt ne sont pas encore installés sur le serveur.' : Backend.userMessage('${r.error ?? 'illisible'}'));
    setState(() {
      values = _lists(r.data);
      notify = (r.data as Map)['notify_matches'] == true;
    });
  }

  Future<void> _save() async {
    final v = values;
    if (v == null || busy) return;
    setState(() => busy = true);
    final r = await marcheCall('interests_set', {
      'p': {for (final g in interestGroups) g.$1: v[g.$1], 'notify_matches': notify},
    });
    if (!mounted) return;
    setState(() => busy = false);
    if (r.error != null) return gToast(context, Backend.userMessage('${r.error}'));
    setState(() => dirty = false);
    ref.invalidate(forYouFeedProvider);
    gToast(context, 'Centres d’intérêt enregistrés.');
    if (widget.welcome) await Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final v = values;
    return MarchePage(
      title: widget.welcome ? 'Vos centres d’intérêt' : 'Mes centres d’intérêt',
      maxWidth: 720,
      child: error != null
          ? Column(mainAxisAlignment: MainAxisAlignment.center, children: [mNote(error!), mButton('Réessayer', _load, dark: false)])
          : v == null
              ? const Center(child: CircularProgressIndicator())
              : ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 40), children: [
                  if (widget.welcome) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text('Dernière étape : choisissez vos secteurs. Les publications et les besoins de ces domaines vous seront proposés en premier.', style: mst(14, w: FontWeight.w700).copyWith(height: 1.4))),
                  Text('Ils servent à vous proposer les publications qui vous concernent. Vous seul les voyez.', style: mst(13, c: kGrey).copyWith(height: 1.4)),
                  for (final g in interestGroups) TermsField(id: g.$1, label: g.$2, hint: g.$3, values: v[g.$1]!, onChanged: () => setState(() => dirty = true)),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    key: const Key('interests-notify'),
                    contentPadding: EdgeInsets.zero,
                    title: Text('Me prévenir quand une publication me concerne', style: mst(14, w: FontWeight.w600)),
                    subtitle: Text('Une alerte par demi-journée au plus.', style: mst(12, c: kGrey)),
                    value: notify,
                    onChanged: (x) => setState(() {
                      notify = x;
                      dirty = true;
                    }),
                  ),
                  const SizedBox(height: 12),
                  mButton('Enregistrer', dirty && !busy ? _save : null, busy: busy),
                  if (widget.welcome) ...[
                    const SizedBox(height: 8),
                    mButton('Plus tard', () => Navigator.of(context).maybePop(), dark: false),
                  ],
                ]),
    );
  }
}

/// Après la création du compte : propose de choisir ses secteurs, seulement si rien n'a encore été choisi.
/// Silencieux si le serveur ne connaît pas encore cette fonction.
Future<void> proposeInterestsAtSignup(BuildContext context) async {
  if (!Backend.ready) return;
  final router = GoRouter.maybeOf(context);
  if (router == null) return;
  final r = await marcheCall('interests_get', const {});
  if (r.error != null || r.data is! Map || !_lists(r.data).values.every((l) => l.isEmpty)) return;
  await router.push('/mes-interets?bienvenue=1');
}

/// Choix du public d'une publication. `null` : annulé ; listes vides : publication sans ciblage.
Future<Map<String, List<String>>?> askPostAudience(BuildContext context, Map<String, List<String>>? current) {
  final v = _lists(current);
  return gDialog<Map<String, List<String>>>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, set) => AlertDialog(
        title: Text('À qui s’adresse-t-elle ?', style: mst(16, w: FontWeight.w800)),
        content: SizedBox(
          width: 460,
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Votre publication reste visible par tous ; ce choix la propose en priorité aux personnes concernées.', style: mst(12.5, c: kGrey).copyWith(height: 1.4)),
              const SizedBox(height: 10),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final k in audienceKinds.entries)
                  FilterChip(
                    key: Key('audience-${k.key}'),
                    label: Text(k.value, style: mst(12.5, w: FontWeight.w600)),
                    selected: v['kinds']!.contains(k.key),
                    onSelected: (on) => set(() => on ? v['kinds']!.add(k.key) : v['kinds']!.remove(k.key)),
                  ),
              ]),
              for (final g in interestGroups) TermsField(id: g.$1, label: g.$2, hint: g.$3, values: v[g.$1]!, onChanged: () => set(() {})),
            ]),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text('Annuler', style: mst(13.5, w: FontWeight.w700))),
          TextButton(key: const Key('audience-ok'), onPressed: () => Navigator.of(ctx).pop(v), child: Text('Valider', style: mst(13.5, w: FontWeight.w700))),
        ],
      ),
    ),
  );
}

bool audienceIsEmpty(Map<String, List<String>>? a) => a == null || a.values.every((l) => l.isEmpty);

/// Résumé lisible du public choisi.
String audienceSummary(Map<String, List<String>> a) => [
      for (final k in a['kinds'] ?? const <String>[]) audienceKinds[k] ?? k,
      for (final g in interestGroups) ...a[g.$1] ?? const <String>[],
    ].join(', ');

/// Publications qui s'adressent à moi (portée serveur 'foryou').
final forYouFeedProvider = FutureProvider.autoDispose<List<Reel>>((ref) async {
  ref.watch(authProvider.select((a) => a.current?.serverId));
  final r = await marcheCall('circle_feed_page', {'p_limit': 40, 'p_scope': 'foryou'});
  if (r.error != null) throw Exception(r.error == 'missing' ? 'Ce fil n’est pas encore installé sur le serveur.' : Backend.userMessage('${r.error}'));
  if (r.data is! List) return const [];
  return [for (final x in r.data as List) Reel.fromRow(x as Map, Backend.postMediaUrl)];
}, retry: (_, _) => null);
