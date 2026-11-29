import 'desktop_pages.dart' show WidePage, wideButton, wideCard, wideStyle;
import 'package:flutter/material.dart' hide Text;
import '../i18n.dart' show Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/demo/section_a_demo.dart';
import '../../data/repositories/repositories.dart' show cartProvider, CartNotifier;
import '../gen.dart';
import '../nav.dart';
import 'auth.dart' show demoContent, requireLogin;
import 'commerce_logic.dart' show cartQtyCap;
import 'marche/marche_widgets.dart' show MarcheLink;
import 'store.dart';

/// 06 · Panier — partie vivante : lignes du panier (quantités, suppression) et totaux.
/// Les coordonnées reprennent exactement celles de la maquette Figma (nœud 14:2).
const _ink = Color(0xFF111015);
const _grey = Color(0xFF57545F);
const _violet = Color(0xFF5A3FE0);
const _v = 'assets/figma/v';
const _rowH = 165.56;
const _top = 129.0;

const _figmaImages = {
  'Ordinateur portable prototype': 'assets/figma/img/3a64dd639155a57b27bff9e6c8c6d8fa81362afc.png',
  'Lampe en bois recyclé': 'assets/figma/img/3d6379dbe0e12637d54ca9d283be8cb419701599.png',
  'Logo et identité visuelle': 'assets/figma/img/abbe1a61d7955c52cdd31224bc1569ab44582797.png',
};

List<Widget> liveCart(BuildContext context, WidgetRef ref) => [
      Positioned.fill(child: Consumer(builder: (context, ref, _) => _Cart(ref: ref))),
    ];

/// Panier sur tablette et ordinateur : les lignes à gauche, le récapitulatif à droite. Mêmes quantités, mêmes totaux, même commande.
class WideCart extends ConsumerWidget {
  const WideCart({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lines = ref.watch(cartProvider);
    final t = ref.watch(totalsProvider);
    final cart = ref.read(cartProvider.notifier);
    final helper = _Cart(ref: ref);
    Widget row(int i, CartLine l) {
      final img = l.image.startsWith('assets/') ? l.image : neutralProductImage;
      final stock = l.packId == null ? _Cart._knownStock(l) : null;
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: wideCard(
          child: Row(children: [
            ClipRRect(borderRadius: BorderRadius.circular(14), child: Image.asset(img, width: 96, height: 96, fit: BoxFit.cover, errorBuilder: (_, _, _) => const SizedBox(width: 96, height: 96, child: ColoredBox(color: Color(0xFFF1EEFB))))),
            const SizedBox(width: 16),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(l.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: wideStyle(context, 15, w: FontWeight.w700)),
                Text((l.variant ?? '').isNotEmpty ? l.variant! : l.department, maxLines: 1, overflow: TextOverflow.ellipsis, style: wideStyle(context, 12, color: _grey)),
                const SizedBox(height: 6),
                Text(fcfa(l.price * l.qty), style: wideStyle(context, 14, w: FontWeight.w700, color: _violet)),
                if (stock != null) Text(_Cart._stockLabel(stock, l.qty), style: wideStyle(context, 11.5, color: stock <= 5 ? const Color(0xFFE5484D) : _grey)),
              ]),
            ),
            IconButton(tooltip: 'Diminuer la quantité', onPressed: () => cart.setQty(i, l.qty - 1), icon: const Icon(Icons.remove_circle_outline)),
            Text('${l.qty}', style: wideStyle(context, 14, w: FontWeight.w700)),
            IconButton(tooltip: 'Augmenter la quantité', onPressed: () => helper._more(context, cart, i, l), icon: const Icon(Icons.add_circle_outline)),
            IconButton(
              tooltip: 'Retirer du panier',
              onPressed: () {
                cart.remove(i);
                gToast(context, '« ${l.title} » retiré du panier');
              },
              icon: const Icon(Icons.delete_outline),
            ),
          ]),
        ),
      );
    }

    Widget total(String label, String value, {bool strong = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(children: [
            Expanded(child: Text(label, style: wideStyle(context, strong ? 16 : 13, w: strong ? FontWeight.w800 : FontWeight.w500, color: strong ? _ink : _grey))),
            Text(value, style: wideStyle(context, strong ? 16 : 13, w: FontWeight.w700, color: strong ? _ink : _violet)),
          ]),
        );
    final items = Column(children: [
      if (lines.isEmpty) wideCard(child: Text('Votre panier est vide', style: wideStyle(context, 14, color: _grey))),
      for (var i = 0; i < lines.length; i++) row(i, lines[i]),
    ]);
    final summary = wideCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        total(t.discount > 0 ? 'Sous-total après promo' : 'Sous-total', fcfa(t.subtotal)),
        total('Livraison', t.feePending ? 'Selon l’adresse' : (t.fee == 0 ? 'Gratuit' : fcfa(t.fee))),
        const Divider(),
        total('Total', fcfa(t.total), strong: true),
        const SizedBox(height: 12),
        wideButton(context, 'Passer la commande', () async {
          if (lines.isEmpty) return gToast(context, 'Ajoutez un article pour commander');
          if (!await requireLogin(context, ref, 'passer votre commande') || !context.mounted) return;
          gOpen(context, '07');
        }),
        if (lines.isNotEmpty) ...[const SizedBox(height: 10), const Center(child: MarcheLink('Par boutique · code promo', '/marche/panier'))],
      ]),
    );
    final wide = MediaQuery.of(context).size.width >= 1100;
    return WidePage(
      title: 'Mon panier',
      children: [
        if (wide) Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: items), const SizedBox(width: 22), SizedBox(width: 360, child: summary)])
        else ...[items, const SizedBox(height: 8), summary],
      ],
    );
  }
}

class _Cart extends StatelessWidget {
  const _Cart({required this.ref});
  final WidgetRef ref;

  @override
  Widget build(BuildContext context) {
    final lines = ref.watch(cartProvider);
    final t = ref.watch(totalsProvider);
    final cart = ref.read(cartProvider.notifier);
    final listH = lines.length * _rowH;
    return Stack(clipBehavior: Clip.none, children: [
      // Liste défilante (région de la maquette entre l'en-tête et les totaux)
      Positioned(
        left: 0,
        top: _top,
        width: 390,
        height: 626 - _top,
        child: lines.isEmpty
            ? const Center(child: Text('Votre panier est vide', style: TextStyle(fontFamily: 'PlusJakartaSans', fontSize: 14, color: _grey, inherit: false, textBaseline: TextBaseline.alphabetic)))
            : SingleChildScrollView(
                child: SizedBox(
                  width: 390,
                  height: listH,
                  child: Stack(clipBehavior: Clip.none, children: [
                    for (var i = 0; i < lines.length; i++) ..._row(context, i, lines[i], cart),
                  ]),
                ),
              ),
      ),
      if (!demoContent && lines.isNotEmpty) gP(150, 98, 216, 30, const MarcheLink('Par boutique · code promo', '/marche/panier')),
      // Totaux (positions fixes de la maquette)
      gP(25.64, 625.94, 337.37, 0.677, gBox(color: const Color(0xFFF2EFF6))),
      gP(28.339, 642.624, 150, 14, Consumer(builder: (context, ref, _) => gText(ref.watch(totalsProvider).discount > 0 ? 'Sous-total après promo' : 'Sous-total', 11.471, _grey))),
      gP(150, 642.624, 211.7, 14, gText(fcfa(t.subtotal), 11.471, _violet, weight: 600, align: TextAlign.right, wrap: true)),
      gP(28.339, 668.338, 48, 14, gText('Livraison', 11.471, _grey)),
      gP(150, 668.338, 211.7, 14, gText(t.feePending ? 'Selon l’adresse' : (t.fee == 0 ? 'Gratuit' : fcfa(t.fee)), 11.471, _violet, weight: 600, align: TextAlign.right, wrap: true)),
      gP(25.64, 695.639, 337.37, 0.677, gBox(color: const Color(0xFFF2EFF6))),
      gP(26.99, 706.793, 40, 21, gText('Total', 16.869, _ink, weight: 700)),
      gP(160, 707.97, 204.4, 20, gText(fcfa(t.total), 15.519, _ink, weight: 700, align: TextAlign.right, wrap: true)),
      gP(
        25.64, 748.421, 338.72, 46.692,
        gBox(color: _ink, shadows: const [BoxShadow(color: Color(0x29122640), offset: Offset(0, 5), blurRadius: 12)], radii: const [22.941, 22.941, 22.941, 22.941]),
        tap: () async {
          if (lines.isEmpty) return gToast(context, 'Ajoutez un article pour commander');
          // le panier du visiteur est conservé : après la connexion, retour ici puis suite de la commande
          if (!await requireLogin(context, ref, 'passer votre commande') || !context.mounted) return;
          gOpen(context, '07');
        },
      ),
      gP(121.68, 764.605, 121, 15, gText('Passer la commande', 12.145, Colors.white, weight: 600, align: TextAlign.center)),
      gP(249.662, 769.105, 13.478, 6, gImg('$_v/120a13c718a727.svg')),
      gP(253.401, 765.366, 9.739, 13.478, gImg('$_v/a0ea9f8dac1b8e.svg')),
    ]);
  }

  /// « + » : la quantité est plafonnée à 20 par ligne (limite du serveur) et au stock connu.
  void _more(BuildContext context, CartNotifier cart, int i, CartLine l) {
    final stock = demoContent || l.packId != null ? null : productByTitle(l.title).stock;
    final cap = cartQtyCap(maxCartQty, variantLeft: l.maxQty, productStock: l.variantId == null ? stock : null);
    if (l.qty >= cap) {
      gToast(context, cap < maxCartQty ? 'Stock disponible : $cap' : 'Quantité maximale : $maxCartQty par article');
      return;
    }
    cart.setQty(i, l.qty + 1, max: cap);
  }

  static String _stockLabel(int stock, int qty) => stock <= 0 ? 'Épuisé' : (stock == 1 ? 'Dernier en stock' : 'En stock : $stock');

  /// Stock connu d'une ligne : celui de sa variante quand elle en a une (annoncé par le serveur seulement quand il en reste peu), sinon celui de l'annonce.
  static int? _knownStock(CartLine l) => l.variantId != null ? l.maxQty : productByTitle(l.title).stock;

  List<Widget> _row(BuildContext context, int i, CartLine l, CartNotifier cart) {
    final y = i * _rowH; // relatif à la liste (le haut de la liste = 129)
    // connecté : l'image du produit lui-même (ou l'image neutre), jamais celle d'une autre maquette
    final img = demoContent ? (_figmaImages[l.title] ?? l.image) : (l.image.startsWith('assets/') ? l.image : neutralProductImage);
    Widget trash(double dy) => gP(
          330, y + dy - 10, 40, 40,
          Stack(children: [
            Positioned(left: 11.7, top: 10, width: 19.663, height: 6, child: gImg('$_v/59109a95c069c4.svg')),
            Positioned(left: 13.2, top: 10, width: 16.627, height: 18.145, child: gImg('$_v/c1bf1b488ab3d9.svg')),
            Positioned(left: 15.5, top: 6.96, width: 12.073, height: 9.036, child: gImg('$_v/027351e4414ffe.svg')),
            Positioned(left: 17.0, top: 13.8, width: 6, height: 10.554, child: gImg('$_v/26cafc420f6f00.svg')),
            Positioned(left: 20.1, top: 13.8, width: 6, height: 10.554, child: gImg('$_v/26cafc420f6f00.svg')),
          ]),
          tap: () {
            cart.remove(i);
            gToast(context, '« ${l.title} » retiré du panier');
          },
          sound: 'pop',
        );
    return [
      gP(25.64, y, 337.37, 0.677, gBox(color: const Color(0xFFF2EFF6))),
      gP(
        25.64, y + 13.5, 105.26, 125.9,
        gBox(image: img, fit: BoxFit.cover, shadows: const [BoxShadow(color: Color(0x2E122640), offset: Offset(0, 4), blurRadius: 10)], radii: const [14.844, 14.844, 14.844, 14.844]),
        tap: () {
          ref.read(selectedProductProvider.notifier).select(l.title);
          gOpen(context, '05');
        },
      ),
      gP(144.4, y + 22.6, 180, 21, gText(l.title, 14.17, _ink, weight: 700, lh: 20.242, wrap: true, maxLines: 1)),
      gP(144.4, y + 49.8, 180, 14, gText((l.variant ?? '').isNotEmpty ? l.variant! : (l.department.startsWith('Département') || l.department.startsWith('Boutique') ? l.department : 'Département : ${l.department}'), 10.796, _grey, maxLines: 1)),
      gP(144.4, y + 77.3, 160, 16, gText(fcfa(l.price * l.qty), 12.82, _violet, weight: 600)),
      if (!demoContent && l.packId == null && _knownStock(l) != null)
        gP(144.4, y + 94, 180, 14, gText(_stockLabel(_knownStock(l)!, l.qty), 10.5, _knownStock(l)! <= 5 ? const Color(0xFFE5484D) : _grey, wrap: true, maxLines: 1)),
      gP(144.4, y + 111, 107.284, 27.068, gBox(color: const Color(0xFFF2EFF6), radii: const [13.495, 13.495, 13.495, 13.495])),
      gP(147.093, y + 113.1, 22.941, 22.941, gBox(color: const Color(0xFFE4E8EE), oval: true), tap: () => cart.setQty(i, l.qty - 1), sound: 'tick'),
      gP(226.038, y + 113.1, 22.941, 22.941, gBox(color: const Color(0xFFE4E8EE), oval: true), tap: () => _more(context, cart, i, l), sound: 'tick'),
      gP(152.218, y + 121.5, 12.691, 6, gImg('$_v/139c833073ebb8.svg')),
      gP(170, y + 117, 56, 15, gText('${l.qty}', 12.145, _ink, weight: 600, align: TextAlign.center, wrap: true)),
      gP(231.163, y + 121.5, 12.691, 6, gImg('$_v/139c833073ebb8.svg')),
      gP(234.509, y + 118.2, 6, 12.691, gImg('$_v/bf778f966dc21b.svg')),
      trash(25.6),
      trash(117.6),
    ];
  }
}
