import 'package:flutter/material.dart' hide Text;
import '../i18n.dart' show Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:go_router/go_router.dart';
import 'desktop_pages.dart' show WidePage, wideButton, wideCard, wideStyle;
import 'entreprise.dart' show daysLabel, quoteStatus, quotesListProvider;
import 'quote_negotiation.dart' show openQuoteNegotiation;
import 'store.dart' show fcfa;

const _violet = Color(0xFF6D4AFF);
const _gris = Color(0xFF6B7280);
const _bord = Color(0xFFE5E7EB);

/// Écran 95 sur ordinateur : « Devis et négociations ».
class WideQuotes extends StatelessWidget {
  const WideQuotes({super.key});
  @override
  Widget build(BuildContext context) => WidePage(
        title: 'Devis et négociations',
        actions: [wideButton(context, 'Demander un devis', () => GoRouter.of(context).push('/marche/services'), icon: Icons.add_rounded)],
        children: [Align(alignment: Alignment.topLeft, child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 1000), child: const QuotesBoard()))],
      );
}

/// Quatre chiffres, filtres avec compteurs, puis une carte par demande de devis. Données réelles uniquement.
class QuotesBoard extends ConsumerStatefulWidget {
  const QuotesBoard({super.key});
  @override
  ConsumerState<QuotesBoard> createState() => _QuotesBoardState();
}

class _QuotesBoardState extends ConsumerState<QuotesBoard> {
  int _chip = 0;

  static bool _match(int c, Map<String, dynamic> r) {
    final s = '${r['status']}';
    return switch (c) {
      1 => s == 'accepted',
      2 => const {'refused', 'declined', 'rejected', 'cancelled', 'expired'}.contains(s),
      3 => const {'requested', 'quoted'}.contains(s),
      _ => true,
    };
  }

  @override
  Widget build(BuildContext context) {
    final loaded = ref.watch(quotesListProvider);
    final all = loaded ?? const <Map<String, dynamic>>[];
    final known = loaded != null && !ref.read(quotesListProvider.notifier).error;
    String n(int c) => known ? '${all.where((r) => _match(c, r)).length}' : '—';
    const names = ['Tous', 'Acceptés', 'Refusés', 'En cours'];
    final shown = all.where((r) => _match(_chip, r)).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Suivez vos demandes de devis, négociez et acceptez la meilleure offre.', style: wideStyle(context, 14, color: _gris)),
      const SizedBox(height: 16),
      LayoutBuilder(builder: (context, c) {
        final cols = c.maxWidth >= 760 ? 4 : 2;
        final w = (c.maxWidth - 12 * (cols - 1)) / cols;
        return Wrap(spacing: 12, runSpacing: 12, children: [
          for (final s in [('Demandes', n(0)), ('En cours', n(3)), ('Acceptés', n(1)), ('Refusés', n(2))])
            SizedBox(
              width: w,
              child: wideCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s.$2, style: wideStyle(context, 26, w: FontWeight.w800, color: const Color(0xFF111827))),
                Text(s.$1, style: wideStyle(context, 12.5, color: _gris)),
              ])),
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
        wideCard(child: Text(_chip == 0 ? 'Aucune demande de devis pour le moment. Elles apparaissent ici quand vous en demandez un à un prestataire.' : 'Aucun devis dans cette catégorie.', style: wideStyle(context, 14, color: _gris)))
      else
        for (final r in shown) _QuoteCard(r),
    ]);
  }
}

class _QuoteCard extends ConsumerWidget {
  const _QuoteCard(this.r);
  final Map<String, dynamic> r;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = '${r['status']}';
    final quoted = r['quote_amount'] != null;
    final amount = (r['quote_amount'] is num ? r['quote_amount'] as num : num.tryParse('${r['quote_amount']}') ?? 0).toInt();
    final color = status == 'accepted' ? const Color(0xFF1B8A5A) : (const {'refused', 'declined', 'rejected', 'cancelled', 'expired'}.contains(status) ? const Color(0xFFC0392B) : _violet);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: wideCard(
        child: Row(children: [
          Container(width: 48, height: 48, decoration: BoxDecoration(color: _violet.withValues(alpha: .12), borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.request_quote_outlined, color: _violet)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${r['brief']}', maxLines: 2, overflow: TextOverflow.ellipsis, style: wideStyle(context, 15, w: FontWeight.w700, color: const Color(0xFF111827))),
              const SizedBox(height: 4),
              Text(quoted ? '${fcfa(amount)} · ${daysLabel(r['quote_delay_days'])}' : 'En attente de devis', style: wideStyle(context, 13.5, w: FontWeight.w600, color: quoted ? const Color(0xFF111827) : _gris)),
            ]),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(color: color.withValues(alpha: .12), borderRadius: BorderRadius.circular(100)),
            child: Text(quoteStatus(status), style: wideStyle(context, 12, w: FontWeight.w700, color: color)),
          ),
          const SizedBox(width: 12),
          wideButton(context, status == 'quoted' ? 'Négocier' : 'Voir', () => openQuoteNegotiation(context, ref, r), dark: status == 'quoted'),
        ]),
      ),
    );
  }
}
