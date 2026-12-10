import 'package:flutter/material.dart' hide Text;
import '../i18n.dart' show Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../nav.dart' show gOpen;
import 'desktop_pages.dart' show wideButton, wideCard, wideStyle;
import 'entreprise.dart' show companyProposalsProvider, daysLabel, openProposal, proposalStatus;
import 'store.dart' show fcfa;

/// « Propositions reçues » sur ordinateur et tablette : quatre chiffres, filtres avec compteurs, puis une carte par proposition.
/// Tout vient des propositions réellement reçues (aucune image, note ni texte inventés) ; les compteurs n'apparaissent que si la lecture a réussi.
class ProposalsBoard extends ConsumerStatefulWidget {
  const ProposalsBoard({super.key});
  @override
  ConsumerState<ProposalsBoard> createState() => _ProposalsBoardState();
}

const _violet = Color(0xFF6D4AFF);
const _gris = Color(0xFF6B7280);
const _bord = Color(0xFFE5E7EB);

/// Carte de liste (propositions, devis) : une seule ligne à partir de 620 px, sinon statut et bouton passent sous le texte.
Widget boardRow({required Widget leading, required Widget body, required Widget status, required Widget action}) => LayoutBuilder(
      builder: (context, c) => c.maxWidth >= 620
          ? Row(children: [leading, const SizedBox(width: 14), Expanded(child: body), const SizedBox(width: 12), status, const SizedBox(width: 12), action])
          : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [leading, const SizedBox(width: 12), Expanded(child: body)]),
              const SizedBox(height: 10),
              Wrap(spacing: 12, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [status, action]),
            ]),
    );

class _ProposalsBoardState extends ConsumerState<ProposalsBoard> {
  int _chip = 0;

  static bool _open(Map<String, dynamic> r) => const {'submitted', 'pending'}.contains('${r['status']}');
  static bool _refused(Map<String, dynamic> r) => const {'declined', 'rejected', 'withdrawn'}.contains('${r['status']}');
  static bool _match(int c, Map<String, dynamic> r) => switch (c) {
        1 => _open(r),
        2 => '${r['status']}' == 'accepted',
        3 => _refused(r),
        _ => true,
      };

  @override
  Widget build(BuildContext context) {
    final loaded = ref.watch(companyProposalsProvider);
    final all = loaded ?? const <Map<String, dynamic>>[];
    final known = loaded != null && !ref.read(companyProposalsProvider.notifier).error;
    String n(int c) => known ? '${all.where((r) => _match(c, r)).length}' : '—';
    const names = ['Toutes', 'À examiner', 'Acceptées', 'Refusées'];
    final shown = all.where((r) => _match(_chip, r)).toList();
    final stats = [(' Reçues', n(0)), ('À examiner', n(1)), ('Acceptées', n(2)), ('Refusées', n(3))];

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: Text('Comparez les offres des talents et acceptez la meilleure.', style: wideStyle(context, 14, color: _gris))),
        wideButton(context, 'Publier un besoin', () => gOpen(context, '90'), icon: Icons.add_rounded),
      ]),
      const SizedBox(height: 16),
      LayoutBuilder(builder: (context, c) {
        final cols = c.maxWidth >= 760 ? 4 : 2;
        final w = (c.maxWidth - 12 * (cols - 1)) / cols;
        return Wrap(spacing: 12, runSpacing: 12, children: [
          for (final s in stats)
            SizedBox(
              width: w,
              child: wideCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(s.$2, style: wideStyle(context, 26, w: FontWeight.w800, color: const Color(0xFF111827))),
                  Text(s.$1.trim(), style: wideStyle(context, 12.5, color: _gris)),
                ]),
              ),
            ),
        ]);
      }),
      const SizedBox(height: 18),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          for (var i = 0; i < names.length; i++)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text('${names[i]}${known ? ' (${n(i)})' : ''}'),
                selected: _chip == i,
                onSelected: (_) => setState(() => _chip = i),
                selectedColor: _violet,
                backgroundColor: Colors.white,
                side: const BorderSide(color: _bord),
                labelStyle: TextStyle(fontWeight: FontWeight.w600, color: _chip == i ? Colors.white : const Color(0xFF111827)),
                showCheckmark: false,
              ),
            ),
        ]),
      ),
      const SizedBox(height: 14),
      if (loaded == null)
        const Padding(padding: EdgeInsets.symmetric(vertical: 40), child: Center(child: CircularProgressIndicator()))
      else if (!known)
        wideCard(child: Text('Lecture impossible pour le moment. Réessayez dans un instant.', style: wideStyle(context, 14, color: _gris)))
      else if (shown.isEmpty)
        wideCard(child: Text(_chip == 0 ? 'Aucune proposition reçue pour le moment. Elles apparaissent ici quand des talents répondent à vos besoins.' : 'Aucune proposition dans cette catégorie.', style: wideStyle(context, 14, color: _gris)))
      else
        for (final r in shown) _Card(r),
    ]);
  }
}

class _Card extends ConsumerWidget {
  const _Card(this.r);
  final Map<String, dynamic> r;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final author = '${r['author']}';
    final amount = (r['amount'] is num ? r['amount'] as num : num.tryParse('${r['amount']}') ?? 0).toInt();
    final status = '${r['status']}';
    final color = status == 'accepted' ? const Color(0xFF1B8A5A) : (const {'declined', 'rejected', 'withdrawn'}.contains(status) ? const Color(0xFFC0392B) : _violet);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: wideCard(
        child: boardRow(
          leading: CircleAvatar(radius: 24, backgroundColor: _violet.withValues(alpha: .12), child: Text(author.isEmpty ? '?' : author.characters.first.toUpperCase(), style: wideStyle(context, 18, w: FontWeight.w800, color: _violet))),
          body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(author, maxLines: 1, overflow: TextOverflow.ellipsis, style: wideStyle(context, 15.5, w: FontWeight.w700, color: const Color(0xFF111827))),
              Text('Besoin : ${r['mission']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: wideStyle(context, 13, color: _gris)),
              const SizedBox(height: 4),
              Text('${fcfa(amount)} · ${daysLabel(r['delay_days'])}', style: wideStyle(context, 14, w: FontWeight.w700, color: const Color(0xFF111827))),
          ]),
          status: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(color: color.withValues(alpha: .12), borderRadius: BorderRadius.circular(100)),
            child: Text(proposalStatus(status), style: wideStyle(context, 12, w: FontWeight.w700, color: color)),
          ),
          action: wideButton(context, 'Voir les détails', () => openProposal(context, ref, r), dark: false),
        ),
      ),
    );
  }
}
