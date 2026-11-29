import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../gen.dart' show gToast;
import '../i18n.dart' show Text;
import 'auth.dart';
import 'backend.dart';
import 'date_pick.dart';
import 'lists.dart';
import 'tp_ui.dart' show tpPick;
import 'marche/marche_data.dart';
import 'marche/marche_widgets.dart';

/// Disponibilités (stage, mission, job…) et langues d'un profil, visibles par les organisations. Se placent en tête du portfolio (migration 20261114003000).

const availabilityKinds = {'internship': 'Stage', 'vacation': 'Stage de vacances', 'mission': 'Mission', 'job': 'Job étudiant ou emploi', 'volunteer': 'Bénévolat'};
const languageLevels = {'basic': 'Notions', 'intermediate': 'Intermédiaire', 'advanced': 'Avancé', 'native': 'Langue maternelle'};

/// « Stage, Mission · à partir du 15/01/2027 » ; vide quand rien n'est renseigné.
String availabilitySummary(Map<String, dynamic>? a) {
  if (a == null) return '';
  final kinds = [for (final k in (a['kinds'] as List? ?? const [])) availabilityKinds['$k'] ?? '$k'];
  if (kinds.isEmpty) return '';
  final from = DateTime.tryParse('${a['available_from']}');
  return '${kinds.join(', ')}${from == null ? '' : ' · à partir du ${from.day.toString().padLeft(2, '0')}/${from.month.toString().padLeft(2, '0')}/${from.year}'}';
}

final profileExtrasProvider = FutureProvider.autoDispose.family<Map<String, dynamic>, String>((ref, userId) async {
  ref.watch(authProvider.select((a) => a.current?.serverId));
  final r = await marcheCall('profile_extras_get', {if (userId.isNotEmpty) 'p_user': userId});
  if (r.error != null) throw MarcheException(r.error);
  return Map<String, dynamic>.from(r.data as Map);
});

class ProfileExtrasCard extends ConsumerWidget {
  const ProfileExtrasCard({super.key, this.userId = ''});
  final String userId;

  Future<void> _editAvailability(BuildContext context, WidgetRef ref, Map<String, dynamic>? cur) async {
    final selected = {for (final k in (cur?['kinds'] as List? ?? const [])) '$k'};
    final note = TextEditingController(text: '${cur?['note'] ?? ''}');
    var from = DateTime.tryParse('${cur?['available_from']}');
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      constraints: const BoxConstraints(maxWidth: 480),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (c) => StatefulBuilder(
        builder: (c, setS) {
          final today = DateTime.now();
          final first = from != null && from!.isBefore(today) ? from! : today;
          return Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(c).bottom),
            child: SafeArea(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(c).height * .9),
                child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(18, 18, 18, 14), children: [
                  Text('Mes disponibilités', style: mst(18, w: FontWeight.w800)),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(children: [
                      for (final e in availabilityKinds.entries)
                        Padding(padding: const EdgeInsets.only(right: 8), child: FilterChip(label: Text(e.value), selected: selected.contains(e.key), onSelected: (v) => setS(() => v ? selected.add(e.key) : selected.remove(e.key)))),
                    ]),
                  ),
                  const SizedBox(height: 8),
                  Row(children: [
                    Expanded(child: Text(from == null ? 'Disponible à partir du : choisissez un jour' : 'Disponible à partir du ${dateText(from!, slash: true)}', style: mst(13, w: FontWeight.w700))),
                    if (from != null) TextButton(onPressed: () => setS(() => from = null), child: Text('Effacer')),
                  ]),
                  CalendarDatePicker(key: ValueKey(from == null), initialDate: from, firstDate: first, lastDate: DateTime(today.year + 3), onDateChanged: (d) => setS(() => from = d)),
                  TextField(
                    controller: note,
                    maxLength: 300,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => Navigator.pop(c, true),
                    decoration: InputDecoration(
                      hintText: 'Précisions (facultatif)',
                      counterText: '',
                      filled: true,
                      fillColor: const Color(0xFFF4F2F8),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(28), borderSide: BorderSide.none),
                      suffixIcon: IconButton(tooltip: 'Enregistrer', icon: const Icon(Icons.send_rounded, color: Color(0xFF5A3FE0)), onPressed: () => Navigator.pop(c, true)),
                    ),
                  ),
                ]),
              ),
            ),
          );
        },
      ),
    );
    final n = note.text;
    if (ok != true || !context.mounted) return;
    final r = await marcheCall('availability_save', {'p': {'kinds': selected.toList(), 'note': n, 'available_from': from == null ? '' : dateText(from!)}});
    if (!context.mounted) return;
    gToast(context, r.error != null ? Backend.userMessage('${r.error}') : 'Disponibilités enregistrées.');
    ref.invalidate(profileExtrasProvider);
  }

  Future<void> _addLanguage(BuildContext context, WidgetRef ref) async {
    final picked = await tpPick(context, 'Choisir une langue', [for (final e in languagesWithFlags.entries) '${e.value}  ${e.key}'], allowCustom: false);
    if (picked == null || !context.mounted) return;
    final language = picked.substring(picked.indexOf('  ') + 2);
    final level = await tpPick(context, 'Niveau en ${language.toLowerCase()}', languageLevels.values.toList(), allowCustom: false);
    if (level == null || !context.mounted) return;
    final key = languageLevels.entries.firstWhere((e) => e.value == level).key;
    final r = await marcheCall('language_save', {'p_language': language, 'p_level': key});
    if (!context.mounted) return;
    gToast(context, r.error != null ? Backend.userMessage('${r.error}') : 'Langue enregistrée.');
    ref.invalidate(profileExtrasProvider);
  }

  Future<void> _removeLanguage(BuildContext context, WidgetRef ref, String lang) async {
    final r = await marcheCall('language_delete', {'p_language': lang});
    if (!context.mounted) return;
    if (r.error != null) gToast(context, Backend.userMessage('${r.error}'));
    ref.invalidate(profileExtrasProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(profileExtrasProvider(userId));
    return async.when(
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
      data: (d) {
        final mine = d['mine'] == true;
        final avail = d['availability'] is Map ? Map<String, dynamic>.from(d['availability'] as Map) : null;
        final summary = availabilitySummary(avail);
        final langs = [for (final x in (d['languages'] as List? ?? const [])) Map<String, dynamic>.from(x as Map)];
        if (!mine && summary.isEmpty && langs.isEmpty) return const SizedBox.shrink();
        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: kLine)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text('Disponibilités', style: mst(14, w: FontWeight.w800))),
              if (mine) TextButton(onPressed: () => _editAvailability(context, ref, avail), child: Text(summary.isEmpty ? 'Renseigner' : 'Modifier')),
            ]),
            Text(summary.isEmpty ? (mine ? 'Indiquez si vous cherchez un stage, une mission ou un job : les organisations le voient.' : '') : summary, style: mst(13, c: summary.isEmpty ? kGrey : kInk)),
            if ('${avail?['note'] ?? ''}'.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text('${avail!['note']}', style: mst(12.5, c: kGrey))),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: Text('Langues', style: mst(14, w: FontWeight.w800))),
              if (mine) TextButton(onPressed: () => _addLanguage(context, ref), child: Text('Ajouter')),
            ]),
            if (langs.isEmpty) Text(mine ? 'Aucune langue renseignée.' : '', style: mst(13, c: kGrey)),
            Wrap(spacing: 8, runSpacing: 6, children: [
              for (final l in langs)
                Chip(
                  label: Text('${languagesWithFlags['${l['language']}'] ?? ''} ${l['language']} · ${languageLevels['${l['level']}'] ?? l['level']}', style: mst(12, w: FontWeight.w600)),
                  onDeleted: mine ? () => _removeLanguage(context, ref, '${l['language']}') : null,
                  deleteButtonTooltipMessage: 'Retirer',
                ),
            ]),
          ]),
        );
      },
    );
  }
}
