import 'dart:async' show Timer;

import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import '../../i18n.dart' show Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/demo/section_a_demo.dart' show CartLine, maxCartQty;
import '../../../data/repositories/repositories.dart' show cartProvider;
import '../../gen.dart' show gToast;
import '../../gsound.dart' show GAnim;
import '../access.dart' show roleKey;
import '../auth.dart';
import '../backend.dart';
import '../banners.dart';
import '../responsive.dart' show tabletFrom;
import '../commerce_logic.dart' show cartQtyCap;
import '../downloads.dart' show DigitalProductInfo;
import '../lfav.dart' show FavoriteHeart;
import '../offer_types.dart' show offerTypeLabels, publishCategories;
import '../produit_fiche.dart';
import '../promo_state.dart';
import '../services.dart' show kMaxQuoteBudget, parseFcfa;
import '../seller_live.dart' show OwnerListingPanel;
import '../share.dart' show shareText;
import '../tp_ui.dart' show tpOpenUrl;
import 'marche_vendeur.dart' show publicShopBase;
import '../store.dart' show productByTitle;
import '../vendeur_public.dart' show openSellerProfile;
import 'decouverte.dart';
import 'marche_appels.dart' show marcheLoginRequired;
import 'marche_catalogue.dart';
import 'marche_data.dart';
import 'marche_widgets.dart';
import 'variant_stock.dart';

/// Écrans acheteur de la marketplace : accueil (recherche, filtres, tris, tendances), vitrine d'une boutique, ventes flash,
/// fiche produit riche, comparaison, boutiques suivies, panier par boutique.

final marcheCategoriesProvider = FutureProvider.autoDispose<List<String>>((ref) async {
  if (!Backend.ready) return const [];
  final r = await Backend.rows('marketplace_categories', 'label,position,active', eq: const {'active': true}, order: 'position', ascending: true, limit: 500);
  // catégories gérées par l'administration, complétées par celles proposées à la publication : une offre publiée reste filtrable
  return {for (final x in r.rows) '${x['label']}', ...publishCategories}.toList();
});

// ------------------------------------------------------------------ accueil de la marketplace

class MarketplaceScreen extends ConsumerStatefulWidget {
  const MarketplaceScreen({super.key});

  @override
  ConsumerState<MarketplaceScreen> createState() => _MarketplaceScreenState();
}

class _MarketplaceScreenState extends ConsumerState<MarketplaceScreen> {
  late final _q = TextEditingController(text: ref.read(marcheFiltersProvider).q);

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  void _set(MarcheFilters f) => ref.read(marcheFiltersProvider.notifier).set(f);

  Future<void> _filters() async {
    final f = ref.read(marcheFiltersProvider);
    final city = TextEditingController(text: f.city);
    final min = TextEditingController(text: f.min?.toString() ?? '');
    final max = TextEditingController(text: f.max?.toString() ?? '');
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (c) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(c).viewInsets.bottom),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Filtres', style: mst(18, w: FontWeight.w800)),
          const SizedBox(height: 14),
          TextField(controller: city, decoration: const InputDecoration(labelText: 'Ville ou lieu', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: TextField(controller: min, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Prix min (FCFA)', border: OutlineInputBorder()))),
            const SizedBox(width: 12),
            Expanded(child: TextField(controller: max, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Prix max (FCFA)', border: OutlineInputBorder()))),
          ]),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: mButton('Effacer', () => Navigator.pop(c, false), dark: false)),
            const SizedBox(width: 12),
            Expanded(child: mButton('Appliquer', () => Navigator.pop(c, true))),
          ]),
        ]),
      ),
    );
    if (ok == null) return;
    _set(ok ? f.copy(city: city.text.trim(), min: int.tryParse(min.text.trim()), max: int.tryParse(max.text.trim())) : f.copy(city: '', min: null, max: null));
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(marcheFiltersProvider, (_, n) {
      if (_q.text.trim() != n.q.trim()) _q.text = n.q;
    });
    final f = ref.watch(marcheFiltersProvider);
    final cats = ref.watch(marcheCategoriesProvider).value ?? const <String>[];
    final browsing = f.q.trim().isEmpty && !f.active && !f.shops;
    // Une organisation ne vient pas « acheter comme un étudiant » : elle publie ses besoins et cherche des compétences.
    final organisation = roleKey(ref.watch(authProvider.select((a) => a.current))) == 'company';
    return MarchePage(
      title: organisation ? 'Marketplace · organisation' : 'Marketplace',
      actions: [
        Semantics(button: true, label: 'Ventes flash', excludeSemantics: true, child: IconButton(constraints: const BoxConstraints(minWidth: 48, minHeight: 48), icon: const Icon(Icons.bolt_rounded), onPressed: () => context.push('/marche/ventes-flash'))),
        if (ref.watch(authProvider.select((a) => a.current?.staff.isNotEmpty ?? false))) Semantics(button: true, label: 'Modération de la marketplace', excludeSemantics: true, child: IconButton(constraints: const BoxConstraints(minWidth: 48, minHeight: 48), icon: const Icon(Icons.verified_user_outlined), onPressed: () => context.push('/marche/moderation'))),
        Semantics(button: true, label: 'Mes boutiques suivies', excludeSemantics: true, child: IconButton(constraints: const BoxConstraints(minWidth: 48, minHeight: 48), icon: const Icon(Icons.storefront_outlined), onPressed: () => context.push('/marche/suivies'))),
      ],
      child: ListView(padding: const EdgeInsets.only(bottom: 90), children: [
        if (organisation)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Trouvez une solution auprès des étudiants : publiez un besoin, ou contactez directement un talent.', style: mst(13, c: kGrey).copyWith(height: 1.5)),
              const SizedBox(height: 10),
              Wrap(spacing: 10, runSpacing: 10, children: [
                mButton('Publier un besoin', () => context.push('/s/191'), icon: Icons.add),
                mButton('Mes besoins', () => context.push('/mes-besoins'), dark: false, icon: Icons.assignment_outlined),
                mButton('Trouver un talent', () => context.push('/s/70'), dark: false, icon: Icons.person_search_outlined),
              ]),
            ]),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Row(children: [
            Expanded(child: mButton(organisation ? 'Besoins publiés' : 'Besoins des organisations', () => context.push('/marche/appels'), dark: false, icon: Icons.campaign_outlined)),
            const SizedBox(width: 10),
            Expanded(child: mButton('Projets de l’IUT', () => context.push('/marche/projets'), dark: false, icon: Icons.verified_outlined)),
          ]),
        ),
        if (ref.watch(marcheCompareProvider).length >= 2) Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 8), child: mButton('Comparer ${ref.watch(marcheCompareProvider).length} produits', () => context.push('/marche/comparer'), icon: Icons.compare_arrows_rounded)),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Row(children: [
            Expanded(
              child: TextField(
                controller: _q,
                textInputAction: TextInputAction.search,
                onSubmitted: (v) => _set(f.copy(q: v, need: '')),
                decoration: InputDecoration(hintText: f.shops ? 'Rechercher une boutique' : 'Un produit, ou votre problème : « mon stock se perd »', prefixIcon: const Icon(Icons.search), filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(4), borderSide: BorderSide.none), contentPadding: const EdgeInsets.symmetric(vertical: 14)),
              ),
            ),
            const SizedBox(width: 8),
            Semantics(button: true, label: 'Filtres prix, lieu', excludeSemantics: true, child: GestureDetector(onTap: _filters, child: Container(width: 48, height: 48, decoration: BoxDecoration(color: f.active ? kInk : Colors.white, borderRadius: BorderRadius.circular(4)), child: Icon(Icons.tune_rounded, color: f.active ? Colors.white : kInk)))),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
          child: LayoutBuilder(builder: (context, zone) {
            final type = MDropdown(label: 'Type d’offre', value: f.offerType, items: {'': 'Tous les types d’offres', ...offerTypeLabels}, onChanged: (v) => _set(f.copy(offerType: v, shops: false)));
            final filiere = MChoix(label: 'Filière', value: f.department, items: marcheFilieres, onChanged: (v) => _set(f.copy(department: v, shops: false)), onLibre: (v) => _set(f.copy(department: v, shops: false)));
            final besoin = MChoix(label: 'Besoin', value: f.need, items: marcheBesoins, multiple: true, onChanged: (v) => _set(f.copy(need: v, q: '', shops: false)), onLibre: (v) => _set(f.copy(need: '', q: v, shops: false)));
            final afficher = MDropdown(label: 'Afficher', value: f.shops ? 'shops' : 'products', items: const {'products': 'Produits', 'shops': 'Boutiques'}, onChanged: (v) => _set(f.copy(shops: v == 'shops')));
            final categorie = MChoix(label: 'Catégorie', value: f.category, items: {'': 'Toutes catégories', for (final c in cats) c: c}, onChanged: (v) => _set(f.copy(category: v)), onLibre: (v) => _set(f.copy(category: '', need: '', q: v)));
            final tri = MDropdown(label: 'Trier par', value: f.sort, items: marcheSorts, onChanged: (v) => _set(f.copy(sort: v)));
            final effacer = f.active || f.q.trim().isNotEmpty ? Padding(padding: const EdgeInsets.only(top: 8), child: mButton('Effacer la recherche et les filtres', () => _set(MarcheFilters(sort: f.sort, shops: f.shops)), dark: false, icon: Icons.filter_alt_off_outlined)) : null;
            // Ordinateur : des listes de largeur normale côte à côte, au lieu de barres sur toute la largeur.
            if (zone.maxWidth >= 900) {
              return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Wrap(spacing: 10, runSpacing: 10, children: [for (final x in [type, filiere, besoin, afficher, categorie, tri]) SizedBox(width: 250, child: x)]),
                ?effacer,
              ]);
            }
            Widget paire(Widget a, Widget b) => Row(children: [Expanded(child: a), const SizedBox(width: 10), Expanded(child: b)]);
            return Column(children: [type, const SizedBox(height: 10), paire(filiere, besoin), const SizedBox(height: 10), paire(afficher, categorie), const SizedBox(height: 10), tri, ?effacer]);
          }),
        ),
        if (browsing) ...[
          mSectionTitle('Produits tendance'),
          mAsyncList(ref.watch(marcheTrendingProvider), (l) => l.isEmpty ? Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Text('Les tendances apparaîtront dès les premières ventes.', style: mst(13, c: kGrey))) : MarcheRail(cards: l)),
        ],
        if (browsing && !f.active) ...[
          mSectionTitle('Nouveautés'),
          mAsyncList(ref.watch(marcheNewProvider), (l) => l.isEmpty ? const SizedBox.shrink() : MarcheRail(cards: l)),
          if (ref.watch(authProvider.select((a) => a.current != null))) ...[
            mSectionTitle('Recommandés pour toi'),
            mAsyncList(ref.watch(marcheRecoProvider), (l) => l.isEmpty ? Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Text('Des offres de votre filière apparaîtront ici dès qu’elles seront publiées.', style: mst(13, c: kGrey))) : MarcheRail(cards: l)),
          ],
        ],
        mSectionTitle(f.shops ? 'Boutiques' : (browsing ? 'Tous les produits' : 'Résultats')),
        if (f.shops)
          PagedCatalog(fn: 'marketplace_shops', params: f.shopParams, emptyText: 'Aucune boutique ne correspond.', rowBuilder: (s) => _ShopRow(shop: s))
        else
          PagedCatalog(fn: 'marketplace_search', params: f.productParams),
      ]),
    );
  }
}

Widget mAsyncList<T>(AsyncValue<T> v, Widget Function(T) b) => mAsync<T>(v, b);

class _ShopRow extends StatelessWidget {
  const _ShopRow({required this.shop});
  final Map<String, dynamic> shop;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: 'Boutique ${shop['name']}',
        excludeSemantics: true,
        onTap: () => context.push('/marche/boutique/${shop['slug']}'),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => context.push('/marche/boutique/${shop['slug']}'),
          child: Container(
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: kLine)),
            child: Row(children: [
              ClipRRect(borderRadius: BorderRadius.circular(14), child: SizedBox(width: 56, height: 56, child: MImage(mImageUrl(shop['logo_url']), icon: Icons.storefront_outlined))),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${shop['name']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: mst(14.5, w: FontWeight.w800)),
                  Text([if ('${shop['city'] ?? ''}'.isNotEmpty) '${shop['city']}', if (shop['products'] != null) '${mInt(shop['products'])} produit${mInt(shop['products']) > 1 ? 's' : ''}', if (shop['followers'] != null) '${mInt(shop['followers'])} abonné${mInt(shop['followers']) > 1 ? 's' : ''}'].join(' · '), style: mst(12, c: kGrey)),
                  if (shop['rating_avg'] != null) Text('★ ${shop['rating_avg']} (${mInt(shop['rating_count'])} avis)', style: mst(12, c: kGrey)),
                ]),
              ),
              const Icon(Icons.chevron_right_rounded, color: kGrey),
            ]),
          ),
        ),
      );
}

// ------------------------------------------------------------------ vitrine d'une boutique (type Alibaba)

class ShopPageScreen extends ConsumerWidget {
  const ShopPageScreen({super.key, required this.slug});
  final String slug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final v = ref.watch(marcheShopProvider(slug));
    return MarchePage(title: v.value?['shop'] is Map ? '${(v.value!['shop'] as Map)['name']}' : 'Boutique', child: mAsync<Map<String, dynamic>>(v, (d) => d['found'] != true ? mNote('Cette boutique n’existe pas ou n’est pas encore ouverte.') : _ShopBody(data: d, slug: slug)));
  }
}

class _ShopBody extends ConsumerStatefulWidget {
  const _ShopBody({required this.data, required this.slug});
  final Map<String, dynamic> data;
  final String slug;

  @override
  ConsumerState<_ShopBody> createState() => _ShopBodyState();
}

class _ShopBodyState extends ConsumerState<_ShopBody> {
  bool? _following;
  bool _recorded = false;

  List<Map<String, dynamic>> _list(Object? v) => [for (final x in (v as List? ?? const [])) Map<String, dynamic>.from(x as Map)];

  Future<void> _follow(String shopId) async {
    if (!await requireLogin(context, ref, 'suivre cette boutique')) return;
    final r = await marcheCall('toggle_follow_shop', {'p_shop': shopId});
    if (!mounted) return;
    if (r.error != null) return gToast(context, Backend.userMessage('${r.error}'));
    setState(() => _following = r.data == true);
    ref.invalidate(marcheShopProvider(widget.slug));
  }

  Widget _shopBanner(Map<String, dynamic> s, Color c1, Color c2) => ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(fit: StackFit.expand, children: [
          '${s['banner_url'] ?? ''}'.isEmpty ? Container(decoration: BoxDecoration(gradient: LinearGradient(colors: [c1, c2]))) : MImage(mImageUrl(s['banner_url'])),
          Container(decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x00000000), Color(0x99000000)]))),
          Positioned(left: 14, bottom: 12, right: 14, child: Text('${s['name']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: mst(20, w: FontWeight.w800, c: Colors.white))),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    final s = Map<String, dynamic>.from(d['shop'] as Map);
    final c1 = mHex(s['color_primary'], kInk), c2 = mHex(s['color_secondary'], kViolet);
    final following = _following ?? d['following'] == true;
    final isOwner = d['is_owner'] == true;
    final signedIn = ref.watch(authProvider.select((a) => a.current != null));
    final canReview = !isOwner && (ref.watch(marcheCanReviewProvider('${s['id']}')).value ?? false);
    if (!_recorded && s['status'] == 'active') {
      _recorded = true;
      Future.microtask(() => marcheCall('record_view', {'p_kind': 'shop', 'p_id': s['id']}));
    }
    final flash = _list(d['flash']), campaigns = _list(d['campaigns']), packs = _list(d['packs']), products = _list(d['products']), reviews = _list(d['reviews']);
    final socials = Map<String, dynamic>.from((s['socials'] as Map?) ?? const {});
    return ListView(padding: const EdgeInsets.only(bottom: 90), children: [
      if (s['status'] != 'active') Container(margin: const EdgeInsets.fromLTRB(16, 0, 16, 10), padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: const Color(0xFFFFF4D6), borderRadius: BorderRadius.circular(14)), child: Text('Boutique ${shopStatusLabels[s['status']]?.toLowerCase()} : seul vous (ou la modération) la voyez.', style: mst(12.5))),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: MediaQuery.of(context).size.width >= tabletFrom
            ? SizedBox(height: bannerHeight(context, mobile: 0), child: _shopBanner(s, c1, c2))
            : AspectRatio(aspectRatio: 16 / 7, child: _shopBanner(s, c1, c2)),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ClipRRect(borderRadius: BorderRadius.circular(16), child: SizedBox(width: 64, height: 64, child: MImage(mImageUrl(s['logo_url']), icon: Icons.storefront_outlined))),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text([if ('${s['city'] ?? ''}'.isNotEmpty) '${s['city']}', '${mInt(d['followers'])} abonné${mInt(d['followers']) > 1 ? 's' : ''}', '${mInt(d['sales'])} vente${mInt(d['sales']) > 1 ? 's' : ''}'].join(' · '), style: mst(12.5, c: kGrey)),
              if (d['rating_avg'] != null) Text('★ ${d['rating_avg']} · ${mInt(d['rating_count'])} avis', style: mst(12.5, c: kGrey)),
              if ((s['categories'] as List? ?? const []).isNotEmpty) Text((s['categories'] as List).join(' · '), style: mst(12, c: kViolet)),
            ]),
          ),
        ]),
      ),
      if ('${s['description'] ?? ''}'.isNotEmpty) Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 0), child: Text('${s['description']}', style: mst(13.5, c: const Color(0xFF4A4854)).copyWith(height: 1.5))),
      if (s['status'] == 'active' && '${s['slug'] ?? ''}'.isNotEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
          child: Wrap(spacing: 8, runSpacing: 6, children: [
            ActionChip(avatar: const Icon(Icons.ios_share_rounded, size: 17), label: const Text('Partager la boutique'), onPressed: () => shareText(context, 'Découvrez la boutique « ${s['name']} » sur Boutik-École : $publicShopBase${s['slug']}', subject: '${s['name']}')),
            ActionChip(avatar: const Icon(Icons.link_rounded, size: 17), label: const Text('Copier le lien'), onPressed: () => Clipboard.setData(ClipboardData(text: '$publicShopBase${s['slug']}')).then((_) { if (context.mounted) gToast(context, 'Lien copié'); })),
          ]),
        ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
        child: Row(children: [
          if (isOwner) Expanded(child: mButton('Gérer ma boutique', () => context.push('/marche/ma-boutique'), dark: false)) else ...[
            Expanded(child: mButton(following ? 'Abonné' : 'Suivre la boutique', () => _follow('${s['id']}'), dark: !following, icon: following ? Icons.check : Icons.add)),
            const SizedBox(width: 10),
            Expanded(child: mButton('Écrire', () async {
              if (!await requireLogin(context, ref, 'écrire à cette boutique')) return;
              final r = await marcheCall('contact_shop_owner', {'p_shop': s['id']});
              if (!context.mounted) return;
              if (r.error == 'missing') {
                final old = await Backend.startDirectConversation('${s['owner_id']}', 'Bonjour, je vous contacte au sujet de votre boutique ${s['name']}.');
                if (!context.mounted) return;
                if (old.error != null) return gToast(context, old.error!);
              } else if (r.error != null) {
                return gToast(context, Backend.userMessage('${r.error}'));
              }
              context.push('/s/53');
            }, dark: false)),
          ],
        ]),
      ),
      if (flash.isNotEmpty) ...[
        mSectionTitle('Ventes flash'),
        MarcheRail(cards: [for (final f in flash) Map<String, dynamic>.from(f['listing'] as Map)]),
        Padding(padding: const EdgeInsets.fromLTRB(16, 4, 16, 0), child: Row(children: [const Icon(Icons.timer_outlined, size: 16, color: kRed), const SizedBox(width: 6), Countdown(end: DateTime.parse('${flash.first['ends_at']}'), prefix: 'Se termine dans ')])),
      ],
      for (final c in campaigns) ...[
        mSectionTitle('${c['title']}'),
        if ('${c['description'] ?? ''}'.isNotEmpty) Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 8), child: Text('${c['description']}', style: mst(13, c: kGrey))),
        if (_list(c['products']).isNotEmpty) MarcheRail(cards: _list(c['products'])),
      ],
      if (packs.isNotEmpty) ...[
        mSectionTitle('Packs'),
        for (final p in packs)
          Container(
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: kLine)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${p['title']}', style: mst(14.5, w: FontWeight.w800)),
              if ('${p['description'] ?? ''}'.isNotEmpty) Text('${p['description']}', style: mst(12.5, c: kGrey)),
              const SizedBox(height: 6),
              Row(children: [Text(mFcfa(p['price']), style: mst(15, w: FontWeight.w800)), const SizedBox(width: 8), Text(mFcfa(p['normal_price']), style: mst(12, c: kGrey).copyWith(decoration: TextDecoration.lineThrough))]),
              const SizedBox(height: 8),
              mButton('Ajouter le pack au panier', isOwner ? null : () => _addPack(p), dark: false),
            ]),
          ),
      ],
      mSectionTitle('Tous les produits (${products.length})'),
      products.isEmpty ? mNote('Cette boutique n’a pas encore de produit publié.') : MarcheGrid(cards: products),
      if ('${s['delivery_info'] ?? ''}'.isNotEmpty || '${s['terms'] ?? ''}'.isNotEmpty) ...[
        mSectionTitle('Livraison et conditions'),
        if ('${s['delivery_info'] ?? ''}'.isNotEmpty) Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 8), child: Text('Livraison : ${s['delivery_info']}', style: mst(13, c: const Color(0xFF4A4854)).copyWith(height: 1.5))),
        if ('${s['terms'] ?? ''}'.isNotEmpty) Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 8), child: Text('Conditions : ${s['terms']}', style: mst(13, c: const Color(0xFF4A4854)).copyWith(height: 1.5))),
      ],
      if (socials.entries.any((e) => e.key != 'website' && '${e.value}'.trim().isNotEmpty)) ...[
        mSectionTitle('Réseaux'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Wrap(spacing: 8, runSpacing: 6, children: [
            for (final e in socials.entries)
              if (e.key != 'website' && '${e.value}'.trim().isNotEmpty)
                ActionChip(
                  avatar: const Icon(Icons.open_in_new_rounded, size: 16),
                  label: Text(const {'instagram': 'Instagram', 'facebook': 'Facebook', 'whatsapp': 'WhatsApp', 'tiktok': 'TikTok', 'linkedin': 'LinkedIn', 'youtube': 'YouTube'}[e.key] ?? e.key, style: mst(12)),
                  onPressed: () => tpOpenUrl(context, e.key == 'whatsapp' && !'${e.value}'.contains('http') ? 'https://wa.me/${'${e.value}'.replaceAll(RegExp(r'[^0-9]'), '')}' : '${e.value}'),
                ),
          ]),
        ),
      ],
      mSectionTitle('Avis sur la boutique', trailing: canReview ? TextButton(onPressed: () => _review('${s['id']}'), child: Text('Donner mon avis', style: mst(13, w: FontWeight.w700, c: kViolet))) : null),
      if (!isOwner && !canReview && signedIn) Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 8), child: Text('Seuls les clients ayant acheté dans cette boutique peuvent donner leur avis.', style: mst(12.5, c: kGrey))),
      if (reviews.isEmpty) Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Text('Aucun avis pour le moment.', style: mst(13, c: kGrey))),
      for (final r in reviews) Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 10), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('${'★' * mInt(r['rating'])}  ${r['author']}', style: mst(13, w: FontWeight.w700)), if ('${r['comment'] ?? ''}'.isNotEmpty) Text('${r['comment']}', style: mst(13, c: kGrey))])),
      if (!isOwner) Padding(padding: const EdgeInsets.fromLTRB(16, 20, 16, 0), child: Align(alignment: Alignment.centerLeft, child: TextButton(onPressed: () => _report('${s['id']}'), child: Text('Signaler cette boutique', style: mst(12.5, c: kRed))))),
    ]);
  }

  void _addPack(Map<String, dynamic> p) {
    final shop = Map<String, dynamic>.from(widget.data['shop'] as Map);
    final title = 'Pack · ${p['title']}';
    Backend.packLines[title] = '${p['id']}';
    ref.read(cartProvider.notifier).add(CartLine(title, 'Boutique : ${shop['name']}', mInt(p['price']), ''));
    gToast(context, 'Pack ajouté au panier');
  }

  Future<void> _review(String shopId) async {
    if (!await requireLogin(context, ref, 'noter cette boutique')) return;
    if (!mounted) return;
    final comment = TextEditingController();
    var rating = 5;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(builder: (c, set) => AlertDialog(
            title: const Text('Votre avis sur la boutique'),
            content: Column(mainAxisSize: MainAxisSize.min, children: [
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [for (var i = 1; i <= 5; i++) IconButton(constraints: const BoxConstraints(minWidth: 48, minHeight: 48), tooltip: '$i étoile${i > 1 ? 's' : ''}', icon: Icon(i <= rating ? Icons.star_rounded : Icons.star_border_rounded, color: const Color(0xFFF5A524)), onPressed: () => set(() => rating = i))]),
              TextField(controller: comment, maxLines: 3, decoration: const InputDecoration(hintText: 'Commentaire (facultatif)', border: OutlineInputBorder())),
            ]),
            actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Annuler')), TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Envoyer'))],
          )),
    );
    if (ok != true) return;
    final r = await marcheCall('submit_shop_review', {'p_shop': shopId, 'p_rating': rating, 'p_comment': comment.text});
    if (!mounted) return;
    gToast(context, r.error != null ? Backend.userMessage('${r.error}') : 'Merci pour votre avis.');
    ref.invalidate(marcheShopProvider(widget.slug));
  }

  Future<void> _report(String shopId) async {
    if (!await requireLogin(context, ref, 'signaler cette boutique')) return;
    if (!mounted) return;
    final details = TextEditingController();
    String? reason;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(builder: (c, set) => AlertDialog(
            title: const Text('Signaler cette boutique'),
            content: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Choisissez le motif : la modération examinera votre signalement.', style: mst(13, c: kGrey)),
                const SizedBox(height: 12),
                Wrap(spacing: 8, runSpacing: 4, children: [for (final e in shopReportReasons.entries) ChoiceChip(label: Text(e.value), selected: reason == e.key, onSelected: (_) => set(() => reason = e.key))]),
                const SizedBox(height: 12),
                TextField(controller: details, maxLines: 3, maxLength: 500, decoration: const InputDecoration(hintText: 'Détails (facultatif)', border: OutlineInputBorder())),
              ]),
            ),
            actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Annuler')), TextButton(onPressed: reason == null ? null : () => Navigator.pop(c, true), child: const Text('Signaler'))],
          )),
    );
    if (ok != true) return;
    final r = await marcheCall('report_shop', {'p_shop': shopId, 'p_reason': reason, 'p_details': details.text});
    if (!mounted) return;
    gToast(context, r.error != null ? Backend.userMessage('${r.error}') : 'Signalement transmis à la modération.');
  }
}

/// Motifs de signalement d'une boutique acceptés par le serveur.
const shopReportReasons = {'fraud': 'Fraude ou arnaque', 'counterfeit': 'Contrefaçon', 'abuse': 'Comportement abusif', 'other': 'Autre motif'};

// ------------------------------------------------------------------ ventes flash

class FlashSalesScreen extends ConsumerStatefulWidget {
  const FlashSalesScreen({super.key});

  @override
  ConsumerState<FlashSalesScreen> createState() => _FlashSalesScreenState();
}

class _FlashSalesScreenState extends ConsumerState<FlashSalesScreen> {
  Timer? _t;

  @override
  void initState() {
    super.initState();
    // Les ventes terminées quittent la liste, les ventes « Bientôt » passent « En cours » : la liste est relue toutes les 30 secondes.
    if (GAnim.enabled) _t = Timer.periodic(const Duration(seconds: 30), (_) => ref.invalidate(marcheFlashProvider));
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MarchePage(
        title: 'Ventes flash',
        child: mAsync<List<Map<String, dynamic>>>(ref.watch(marcheFlashProvider), (all) {
          final now = DateTime.now();
          final l = [for (final f in all) if (DateTime.tryParse('${f['ends_at']}')?.isAfter(now) ?? true) f];
          if (l.isEmpty) return mNote('Aucune vente flash en cours. Revenez bientôt.');
          return ListView(padding: const EdgeInsets.only(bottom: 90), children: [
            for (final f in l)
              Container(
                margin: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: kLine)),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  SizedBox(width: 130, child: MarcheProductTile(card: Map<String, dynamic>.from(f['listing'] as Map))),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(f['live'] == true ? 'En cours' : 'Bientôt', style: mst(12, w: FontWeight.w700, c: f['live'] == true ? kRed : kGrey)),
                      const SizedBox(height: 4),
                      Countdown(end: DateTime.parse('${f[f['live'] == true ? 'ends_at' : 'starts_at']}'), prefix: f['live'] == true ? 'Fin dans ' : 'Début dans '),
                      if (f['live'] != true && f['sale_price'] != null) Padding(padding: const EdgeInsets.only(top: 4), child: Text('Prix de la vente : ${mFcfa(f['sale_price'])}', style: mst(12.5, w: FontWeight.w700, c: kRed))),
                      const SizedBox(height: 10),
                      Text('${mInt(f['stock']) - mInt(f['sold'])} restant${mInt(f['stock']) - mInt(f['sold']) > 1 ? 's' : ''} sur ${mInt(f['stock'])}', style: mst(12.5, c: kGrey)),
                      const SizedBox(height: 6),
                      ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(minHeight: 7, value: mInt(f['stock']) == 0 ? 0 : mInt(f['sold']) / mInt(f['stock']), backgroundColor: const Color(0xFFF2EFF6), color: kRed)),
                    ]),
                  ),
                ]),
              ),
          ]);
        }),
      );
}

// ------------------------------------------------------------------ fiche produit

class ProductPageScreen extends ConsumerWidget {
  const ProductPageScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(marcheProductProvider(id)).value;
    final found = d != null && d['found'] == true;
    return MarchePage(
      title: 'Produit',
      actions: !found
          ? const []
          : [
              IconButton(
                tooltip: 'Partager ce produit',
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                icon: const Icon(Icons.ios_share_rounded, color: kInk),
                onPressed: () => shareText(context, '${(d['card'] as Map)['title']} sur Boutik-École : ${productShareLink(id)}'),
              ),
              if (d['is_owner'] != true)
                IconButton(
                  tooltip: 'Signaler cette annonce',
                  constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                  icon: const Icon(Icons.flag_outlined, color: kInk),
                  onPressed: () => openForProduct(context, ref, liveProductFromDetail(d, id), '170'),
                ),
            ],
      child: mAsync<Map<String, dynamic>>(ref.watch(marcheProductProvider(id)), (d) => d['found'] != true ? mNote('Ce produit n’est plus disponible.') : _ProductBody(d: d, id: id)),
    );
  }
}

class _ProductBody extends ConsumerStatefulWidget {
  const _ProductBody({required this.d, required this.id});
  final Map<String, dynamic> d;
  final String id;

  @override
  ConsumerState<_ProductBody> createState() => _ProductBodyState();
}

class _ProductBodyState extends ConsumerState<_ProductBody> {
  final _chosen = <String, String>{};
  String? _variantId;
  final _question = TextEditingController();
  bool _recorded = false;

  @override
  void dispose() {
    _question.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> _list(Object? v) => [for (final x in (v as List? ?? const [])) Map<String, dynamic>.from(x as Map)];

  void _reload() => ref.invalidate(marcheProductProvider(widget.id));

  Future<void> _alert(String kind, bool on) async {
    if (!await requireLogin(context, ref, 'créer une alerte')) return;
    final r = await marcheCall('set_price_alert', {'p_listing': widget.id, 'p_kind': kind, 'p_on': on});
    if (!mounted) return;
    gToast(context, r.error != null ? Backend.userMessage('${r.error}') : (on ? 'Alerte activée : vous serez prévenu.' : 'Alerte retirée.'));
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.d;
    final card = Map<String, dynamic>.from(d['card'] as Map);
    if (!_recorded) {
      _recorded = true;
      Future.microtask(() => marcheCall('record_view', {'p_kind': 'listing', 'p_id': widget.id}));
    }
    final images = [for (final x in (d['images'] as List? ?? const [])) mImageUrl(x)].where((e) => e.isNotEmpty).toList();
    if (images.isEmpty && '${card['image'] ?? ''}'.isNotEmpty) images.add(mImageUrl(card['image']));
    final price = mInt(card['price']);
    final before = card['price_before'] == null ? null : mInt(card['price_before']);
    final flash = card['flash_price'] == null ? null : mInt(card['flash_price']);
    // variante à prix propre : la commande utilise ce prix, sans la vente flash de l'annonce (le serveur relit le prix)
    final chosenVariant = ref.watch(stockVariantsProvider(widget.id)).value?.where((x) => x.id == _variantId).firstOrNull;
    final ownPrice = chosenVariant?.price;
    final flashOn = flash != null && ownPrice == null;
    final shown = ownPrice ?? flash ?? price;
    final old = ownPrice != null ? null : (flash != null ? price : before);
    final stock = chosenVariant != null ? (chosenVariant.out ? 0 : (chosenVariant.left ?? mInt(card['stock']))) : mInt(card['stock']);
    final stockLow = chosenVariant != null ? chosenVariant.low : stock <= 5;
    final stockText = chosenVariant != null && chosenVariant.low && chosenVariant.left != null
        ? 'Derniers exemplaires : plus que ${chosenVariant.left}'
        : (stock <= 0 ? (chosenVariant != null ? 'Variante épuisée' : 'Épuisé') : (stockLow ? 'Plus que $stock en stock' : 'En stock'));
    if (chosenVariant?.image != null) {
      final vi = mImageUrl(chosenVariant!.image);
      images.remove(vi);
      images.insert(0, vi);
    }
    final variants = _list(d['variants']);
    final specs = Map<String, dynamic>.from((d['specs'] as Map?) ?? const {});
    final alerts = [for (final a in (d['alerts'] as List? ?? const [])) '$a'];
    final isOwner = d['is_owner'] == true;
    final qs = _list(d['questions']), rs = _list(d['reviews']);
    final video = '${d['video_url'] ?? ''}';
    final extras = ref.watch(marcheProductExtrasProvider(widget.id)).value ?? const <String, dynamic>{};
    final showcase = extras['showcase'] == true;
    final cert = extras['certificate'] is Map ? Map<String, dynamic>.from(extras['certificate'] as Map) : null;
    final product = liveProductFromDetail(d, widget.id);
    final hasSeller = d['seller'] is Map && '${d['seller_id'] ?? ''}'.isNotEmpty;
    // ordinateur : toute la fiche tient dans une colonne centrée (boutons non étirés), la molette défile sur toute la largeur
    return LayoutBuilder(builder: (context, c) => ListView(padding: EdgeInsets.fromLTRB(c.maxWidth > 592 ? (c.maxWidth - 592) / 2 : 0, 0, c.maxWidth > 592 ? (c.maxWidth - 592) / 2 : 0, 100), children: [
      // photos puis vidéo dans le même défilement ; sur ordinateur la photo garde une taille de fiche produit
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 560), child: AutoCarousel(urls: images, aspect: 1, dernier: video.isEmpty ? null : MarcheVideo(url: mImageUrlVideo(video))))),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: Text('${card['title']}', style: mst(22, w: FontWeight.w800))),
            if (!isOwner) FavoriteHeart(title: '${card['title']}'),
          ]),
          const SizedBox(height: 6),
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(mFcfa(shown), style: mst(22, w: FontWeight.w800, c: flashOn ? kRed : kInk)),
            if (old != null && old > shown) ...[const SizedBox(width: 10), Text(mFcfa(old), style: mst(14, c: kGrey).copyWith(decoration: TextDecoration.lineThrough))],
          ]),
          if (flashOn) Padding(padding: const EdgeInsets.only(top: 6), child: Row(children: [const Icon(Icons.bolt_rounded, color: kRed, size: 18), Countdown(end: DateTime.parse('${card['flash_ends']}'), prefix: 'Vente flash : fin dans '), Text(' · ${mInt(card['flash_left'])} restant(s)', style: mst(12.5, c: kGrey))])),
          const SizedBox(height: 4),
          Text(stockText, style: mst(13, w: FontWeight.w700, c: stock <= 0 ? kRed : (stockLow ? const Color(0xFFB45309) : kGreen))),
          if (card['rating_avg'] != null) Text('★ ${card['rating_avg']} · ${mInt(card['rating_count'])} avis · ${mInt(card['sales'])} vendu(s)', style: mst(12.5, c: kGrey)),
          if (d['seller'] is Map)
            SellerCard(
              seller: Map<String, dynamic>.from(d['seller'] as Map),
              supervisor: '${d['supervisor'] ?? ''}',
              validated: d['validated'] == true,
              onTap: '${d['seller_id'] ?? ''}'.isEmpty ? null : () => openSellerProfile(context, ref, '${d['seller_id']}'),
            ),
          if (hasSeller)
            Row(children: [
              Expanded(child: mButton('Réputation', () => openForProduct(context, ref, product, '38', seller: true), dark: false)),
              const SizedBox(width: 10),
              Expanded(child: mButton('Confiance', () => openForProduct(context, ref, product, '172', seller: true), dark: false)),
            ]),
        ]),
      ),
      if (isOwner) OwnerListingPanel(listingId: widget.id),
      if (variants.isNotEmpty) ...[
        for (final v in variants)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${v['name']}', style: mst(13, w: FontWeight.w700)),
              Wrap(spacing: 8, children: [for (final o in (v['options'] as List? ?? const [])) MChip('$o', selected: _chosen['${v['name']}'] == '$o', onTap: () => setState(() => _chosen['${v['name']}'] = '$o'))]),
            ]),
          ),
      ],
      VariantPicker(listingId: widget.id, selectedId: _variantId, fallbackPrice: flash ?? price, onSelect: (v) => setState(() => _variantId = v.id)),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        child: Column(children: [
          Row(children: [
            Expanded(flex: 3, child: mButton(stock <= 0 ? 'Épuisé' : (showcase ? 'Produit d’exemple' : 'Ajouter au panier'), stock <= 0 || isOwner || showcase ? null : () => _addToCart(card, shown, variants, stock))),
            const SizedBox(width: 10),
            Expanded(flex: 2, child: mButton('Contacter', isOwner ? null : () => openForProduct(context, ref, product, '39'), dark: false)),
          ]),
          if (showcase) Padding(padding: const EdgeInsets.only(top: 8), child: Text('Produit d’exemple : il illustre le rendu d’une annonce et n’est pas disponible à la vente.', style: mst(12.5, c: kGrey))),
          if (offerTypeOf(card) != 'product') ...[
            const SizedBox(height: 10),
            mButton('Demander un devis', isOwner ? null : () => _askQuote(card), dark: false, icon: Icons.request_quote_outlined, width: double.infinity),
          ],
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: [
            if (stock <= 0) MChip(alerts.contains('stock') ? 'Alerte retour en stock activée' : 'M’alerter au retour en stock', selected: alerts.contains('stock'), onTap: () => _alert('stock', !alerts.contains('stock'))),
            MChip(alerts.contains('price') ? 'Alerte de prix activée' : 'M’alerter si le prix baisse', selected: alerts.contains('price'), onTap: isOwner ? () => gToast(context, 'C’est votre annonce : les alertes de prix sont pour les acheteurs.') : () => _alert('price', !alerts.contains('price'))),
            MChip(ref.watch(marcheCompareProvider).contains(widget.id) ? 'Dans la comparaison' : 'Comparer', selected: ref.watch(marcheCompareProvider).contains(widget.id), onTap: () {
              if (!ref.read(marcheCompareProvider.notifier).toggle(widget.id)) gToast(context, 'Comparaison limitée à 2 offres : retirez-en une pour en choisir une autre.');
            }),
          ]),
        ]),
      ),
      if ('${card['shop_slug'] ?? ''}'.isNotEmpty)
        Semantics(
          button: true,
          label: 'Voir la boutique ${card['shop_name']}',
          excludeSemantics: true,
          onTap: () => context.push('/marche/boutique/${card['shop_slug']}'),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => context.push('/marche/boutique/${card['shop_slug']}'),
            child: Container(margin: const EdgeInsets.fromLTRB(16, 18, 16, 0), padding: const EdgeInsets.symmetric(vertical: 14), decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: kLine))), child: Row(children: [const Icon(Icons.storefront_outlined), const SizedBox(width: 12), Expanded(child: Text('${card['shop_name']}', style: mst(14.5, w: FontWeight.w700))), Text('Voir la boutique', style: mst(12.5, w: FontWeight.w700, c: kViolet))])),
          ),
        ),
      DigitalProductInfo(listingId: widget.id),
      if ('${d['description'] ?? ''}'.isNotEmpty) ...[mSectionTitle('Description'), Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Text('${d['description']}', style: mst(13.5, c: const Color(0xFF4A4854)).copyWith(height: 1.55)))],
      if (specs.isNotEmpty) ...[
        mSectionTitle('Caractéristiques'),
        for (final e in specs.entries) Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [SizedBox(width: 130, child: Text(e.key, style: mst(13, c: kGrey))), Expanded(child: Text('${e.value}', style: mst(13, w: FontWeight.w600)))])),
      ],
      if ((d['department'] ?? '').toString().isNotEmpty || extras['recycled'] == true || cert != null) ...[
        mSectionTitle('Origine et passeport'),
        if ((d['department'] ?? '').toString().isNotEmpty) Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [SizedBox(width: 130, child: Text('Département', style: mst(13, c: kGrey))), Expanded(child: Text('${d['department']}', style: mst(13, w: FontWeight.w600)))])),
        if (extras['recycled'] == true) Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [SizedBox(width: 130, child: Text('Matériaux', style: mst(13, c: kGrey))), Expanded(child: Text(extras['recycled_kg'] == null ? 'Recyclés' : 'Recyclés (${extras['recycled_kg']} kg)', style: mst(13, w: FontWeight.w600)))])),
        if (cert != null) Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 0), child: mButton('Passeport du produit · ${cert['code']}', () => openForProduct(context, ref, product, '211'), dark: false, icon: Icons.verified_outlined, width: double.infinity)),
      ],
      mSectionTitle('Questions et réponses (${qs.length})'),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(children: [
          Expanded(child: TextField(controller: _question, decoration: const InputDecoration(hintText: 'Poser une question au vendeur', border: OutlineInputBorder()))),
          const SizedBox(width: 8),
          mButton('Envoyer', isOwner ? null : () async {
            if (!await requireLogin(context, ref, 'poser une question')) return;
            final r = await marcheCall('ask_question', {'p_listing': widget.id, 'p_question': _question.text});
            if (!mounted) return;
            if (r.error != null) return gToast(context, Backend.userMessage('${r.error}'));
            _question.clear();
            gToast(context, 'Question envoyée au vendeur.');
            _reload();
          }),
        ]),
      ),
      for (final q in qs)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Q : ${q['question']}', style: mst(13, w: FontWeight.w700)),
            if ('${q['answer'] ?? ''}'.isNotEmpty) Text('R : ${q['answer']}', style: mst(13, c: kGrey)) else if (isOwner) TextButton(onPressed: () => _answer('${q['id']}'), child: const Text('Répondre')) else Text('En attente de réponse', style: mst(12, c: kGrey)),
          ]),
        ),
      mSectionTitle('Avis (${mInt(card['rating_count']) > rs.length ? mInt(card['rating_count']) : rs.length})', trailing: mInt(card['rating_count']) > 0 ? TextButton(onPressed: () => openForProduct(context, ref, product, '31'), child: Text('Tous les avis', style: mst(12.5, w: FontWeight.w700, c: kViolet))) : null),
      if (rs.isEmpty) Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Text('Aucun avis pour le moment. Seuls les acheteurs d’une commande payée peuvent noter.', style: mst(13, c: kGrey))),
      for (final r in rs) Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 10), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('${'★' * mInt(r['rating'])}  ${r['author']} · ${reviewDate(r['created_at'])}', style: mst(13, w: FontWeight.w700)), if ('${r['comment'] ?? ''}'.isNotEmpty) Text('${r['comment']}', style: mst(13, c: kGrey))])),
    ]));
  }

  String offerTypeOf(Map<String, dynamic> card) => '${card['offer_type'] ?? 'product'}';

  /// Demande de devis adressée au vendeur d'une solution, d'un service ou d'un projet : besoin, budget facultatif, échéance facultative.
  Future<void> _askQuote(Map<String, dynamic> card) async {
    if (!await requireLogin(context, ref, 'demander un devis') || !mounted) return;
    final brief = TextEditingController(), budget = TextEditingController(), deadline = TextEditingController();
    InputDecoration deco(String label, {String? hint}) => InputDecoration(labelText: label, hintText: hint, border: OutlineInputBorder(borderRadius: BorderRadius.circular(4)));
    String? err;
    String? validate() {
      if (brief.text.trim().length < 10) return 'Décrivez votre besoin en 10 caractères minimum.';
      final raw = budget.text.trim();
      if (raw.isEmpty) return null;
      final b = parseFcfa(raw);
      if (b == null) return 'Budget illisible : saisissez un montant en FCFA, par exemple 25 000.';
      if (b > kMaxQuoteBudget) return 'Le budget ne peut pas dépasser ${mFcfa(kMaxQuoteBudget)}.';
      return null;
    }

    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(8))),
      builder: (c) => StatefulBuilder(
        builder: (c, set) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(c).viewInsets.bottom),
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Demander un devis', style: mst(18, w: FontWeight.w800)),
              const SizedBox(height: 4),
              Text('${card['title']}', style: mst(13, c: kGrey)),
              const SizedBox(height: 14),
              TextField(controller: brief, maxLines: 4, decoration: deco('Votre besoin', hint: 'Décrivez ce que vous voulez, en quelques lignes')),
              const SizedBox(height: 12),
              TextField(controller: budget, keyboardType: TextInputType.number, decoration: deco('Budget (FCFA, facultatif)')),
              const SizedBox(height: 12),
              TextField(controller: deadline, decoration: deco('Échéance souhaitée (facultatif)', hint: 'Ex. fin du mois')),
              if (err != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(err!, style: mst(12.5, w: FontWeight.w600, c: kRed))),
              const SizedBox(height: 16),
              Row(children: [
                Expanded(child: mButton('Annuler', () => Navigator.pop(c, false), dark: false)),
                const SizedBox(width: 12),
                Expanded(child: mButton('Envoyer', () {
                  final e = validate();
                  if (e != null) return set(() => err = e);
                  Navigator.pop(c, true);
                })),
              ]),
            ]),
          ),
        ),
      ),
    );
    if (ok != true || !mounted) return;
    final b = budget.text.trim().isEmpty ? null : parseFcfa(budget.text);
    final r = await marcheCall('request_quote_offer', {'p_listing': widget.id, 'p_brief': brief.text, 'p_budget': b, 'p_deadline': deadline.text});
    if (!mounted) return;
    gToast(context, r.error != null ? Backend.userMessage('${r.error}') : 'Demande envoyée. Le vendeur vous répondra avec un devis : retrouvez-le dans « Mes devis ».');
  }

  String mImageUrlVideo(String v) => v.startsWith('http') ? v : Backend.publicUrl('listing-videos', v);

  Future<void> _answer(String qid) async {
    final c = TextEditingController();
    final ok = await showDialog<bool>(context: context, builder: (x) => AlertDialog(title: const Text('Votre réponse'), content: TextField(controller: c, maxLines: 3), actions: [TextButton(onPressed: () => Navigator.pop(x, false), child: const Text('Annuler')), TextButton(onPressed: () => Navigator.pop(x, true), child: const Text('Publier'))]));
    if (ok != true) return;
    final r = await marcheCall('answer_question', {'p_id': qid, 'p_answer': c.text});
    if (!mounted) return;
    gToast(context, r.error != null ? Backend.userMessage('${r.error}') : 'Réponse publiée.');
    _reload();
  }

  void _addToCart(Map<String, dynamic> card, int price, List<Map<String, dynamic>> variants, int stock) {
    final missing = [for (final v in variants) if (!_chosen.containsKey('${v['name']}')) '${v['name']}'];
    if (missing.isNotEmpty) return gToast(context, 'Choisissez : ${missing.join(', ')}');
    final sv = ref.read(stockVariantsProvider(widget.id));
    if (sv.hasError) return gToast(context, 'Les variantes de ce produit n’ont pas pu être chargées : réessayez avant de l’ajouter au panier.');
    if (!sv.hasValue) return gToast(context, 'Chargement des variantes : réessayez dans un instant.');
    final stockVariants = sv.value ?? const <StockVariant>[];
    final chosenStock = stockVariants.where((x) => x.id == _variantId).firstOrNull;
    if (stockVariants.isNotEmpty) {
      if (chosenStock == null) return gToast(context, 'Choisissez une variante.');
      if (chosenStock.out) return gToast(context, '« ${chosenStock.label} » est épuisée : choisissez une autre variante.');
    }
    final title = '${card['title']}';
    final variant = [for (final v in variants) '${v['name']} : ${_chosen['${v['name']}']}', if (chosenStock != null) chosenStock.label].join(' · ');
    // une même annonce avec une autre variante est une ligne distincte (prix et stock propres à chaque variante)
    final inCart = ref.read(cartProvider).where((l) => l.title == title && (l.variantId ?? '') == (chosenStock?.id ?? '')).toList();
    final limit = stock;
    if (inCart.fold<int>(0, (a, l) => a + l.qty) >= limit) return gToast(context, 'Stock insuffisant : $limit exemplaire(s) disponible(s).');
    ref.read(cartProvider.notifier).add(CartLine(title, 'Boutique : ${card['shop_name'] ?? 'Boutik-École'}', price, mImageUrl(card['image']), variant: variant.isEmpty ? null : variant, variantId: chosenStock?.id, listingId: widget.id, maxQty: chosenStock?.left));
    gToast(context, 'Ajouté au panier');
  }
}

// ------------------------------------------------------------------ boutiques suivies

class FollowedShopsScreen extends ConsumerWidget {
  const FollowedShopsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (Backend.ready && ref.watch(authProvider.select((a) => a.current == null))) return marcheLoginRequired(context, ref, title: 'Boutiques suivies', pour: 'retrouver les boutiques que vous suivez');
    return MarchePage(
      title: 'Boutiques suivies',
      child: mAsync<List<Map<String, dynamic>>>(ref.watch(marcheFollowedProvider), (l) => l.isEmpty ? mNote('Vous ne suivez encore aucune boutique. Touchez « Suivre la boutique » sur une vitrine.') : ListView(padding: const EdgeInsets.only(top: 8, bottom: 90), children: [for (final s in l) _ShopRow(shop: s)])),
    );
  }
}

// ------------------------------------------------------------------ panier par boutique

class CartByShopScreen extends ConsumerStatefulWidget {
  const CartByShopScreen({super.key});

  @override
  ConsumerState<CartByShopScreen> createState() => _CartByShopScreenState();
}

class _CartByShopScreenState extends ConsumerState<CartByShopScreen> {
  final _code = TextEditingController();
  Map<String, dynamic>? _preview;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    final lines = ref.read(cartProvider);
    final r = await marcheCall('promo_preview', {'p_code': _code.text, 'p_items': Backend.orderItems(lines)});
    if (!mounted) return;
    if (r.error != null) return gToast(context, Backend.userMessage('${r.error}'));
    final m = Map<String, dynamic>.from(r.data as Map);
    setState(() => _preview = m);
    ref.read(promoCodeProvider.notifier).set(m['valid'] == true ? _code.text : '');
  }

  @override
  Widget build(BuildContext context) {
    final lines = ref.watch(cartProvider);
    ref.listen(cartProvider, (_, _) {
      if (_preview != null && _code.text.isNotEmpty) _check();
    });
    final groups = <String, List<CartLine>>{};
    for (final l in lines) {
      final seller = productByTitle(l.title).seller.trim();
      final shop = l.department.startsWith('Boutique : ') ? l.department.substring(11) : (seller.isNotEmpty ? seller : 'Boutik-École');
      (groups[shop] ??= []).add(l);
    }
    final sub = lines.fold<int>(0, (a, l) => a + l.price * l.qty);
    final auto = ref.watch(marcheAutoPromoProvider).value;
    final autoDisc = ref.watch(promoDiscountProvider).value ?? 0;
    final disc = auto != null ? autoDisc : (_preview?['valid'] == true ? mInt(_preview!['discount']) : 0);
    return MarchePage(
      title: 'Panier par boutique',
      child: lines.isEmpty
          ? mNote('Votre panier est vide.')
          : ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 100), children: [
              Text('Vos articles sont regroupés par vendeur. Une seule commande et un seul paiement couvrent le tout ; chaque vendeur prépare ses articles.', style: mst(12.5, c: kGrey).copyWith(height: 1.5)),
              const SizedBox(height: 12),
              for (final e in groups.entries)
                Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: kLine)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(e.key, style: mst(14.5, w: FontWeight.w800)),
                    const SizedBox(height: 6),
                    for (final l in e.value)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Row(children: [
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(l.title, style: mst(13)), if ((l.variant ?? '').isNotEmpty) Text(l.variant!, style: mst(11.5, c: kGrey))])),
                          IconButton(constraints: const BoxConstraints(minWidth: 48, minHeight: 48), padding: EdgeInsets.zero, tooltip: 'Moins', icon: const Icon(Icons.remove_circle_outline, size: 22), onPressed: () => ref.read(cartProvider.notifier).setQty(lines.indexOf(l), l.qty - 1)),
                          Text('${l.qty}', style: mst(13, w: FontWeight.w700)),
                          IconButton(constraints: const BoxConstraints(minWidth: 48, minHeight: 48), padding: EdgeInsets.zero, tooltip: 'Plus', icon: const Icon(Icons.add_circle_outline, size: 22), onPressed: l.qty >= cartQtyCap(maxCartQty, variantLeft: l.maxQty) ? () => gToast(context, 'Stock disponible : ${cartQtyCap(maxCartQty, variantLeft: l.maxQty)}') : () => ref.read(cartProvider.notifier).setQty(lines.indexOf(l), l.qty + 1, max: cartQtyCap(maxCartQty, variantLeft: l.maxQty))),
                          SizedBox(width: 70, child: Text(mFcfa(l.price * l.qty), textAlign: TextAlign.right, style: mst(12.5, w: FontWeight.w600))),
                          IconButton(constraints: const BoxConstraints(minWidth: 48, minHeight: 48), padding: EdgeInsets.zero, tooltip: 'Retirer', icon: const Icon(Icons.delete_outline, size: 22), onPressed: () {
                            ref.read(cartProvider.notifier).remove(lines.indexOf(l));
                            gToast(context, '« ${l.title} » retiré du panier');
                          }),
                        ]),
                      ),
                    const Divider(),
                    Row(children: [Expanded(child: Text('Sous-total', style: mst(12.5, c: kGrey))), Text(mFcfa(e.value.fold<int>(0, (a, l) => a + l.price * l.qty)), style: mst(13, w: FontWeight.w800))]),
                  ]),
                ),
              if (auto != null) ...[
                // promotion créée par l'administrateur : le code est appliqué d'office, le champ est verrouillé
                TextFormField(
                  key: ValueKey('auto-${auto['code']}'),
                  initialValue: '${auto['code']}',
                  readOnly: true,
                  decoration: InputDecoration(labelText: 'Code promo', suffixIcon: const Icon(Icons.lock_outline, size: 18), border: const OutlineInputBorder(), filled: true, fillColor: const Color(0xFFF2EFF6)),
                ),
                Padding(padding: const EdgeInsets.only(top: 6), child: Text('Promotion « ${auto['label'] ?? auto['code']} » appliquée automatiquement : ${promoValueLabel(auto)}${autoDisc > 0 ? ' (−${mFcfa(autoDisc)})' : ''}', style: mst(12.5, w: FontWeight.w600, c: kGreen))),
              ] else ...[
                Row(children: [
                  Expanded(child: TextField(controller: _code, textCapitalization: TextCapitalization.characters, decoration: const InputDecoration(labelText: 'Code promo', border: OutlineInputBorder()))),
                  const SizedBox(width: 8),
                  mButton('Appliquer', _check, dark: false),
                ]),
              ],
              if (auto == null && _preview != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(_preview!['valid'] == true ? 'Code accepté : −${mFcfa(disc)}' : '${_preview!['message']}', style: mst(12.5, w: FontWeight.w600, c: _preview!['valid'] == true ? kGreen : kRed))),
              const SizedBox(height: 14),
              Row(children: [Expanded(child: Text('Total articles', style: mst(14, w: FontWeight.w700))), Text(mFcfa(sub - disc), style: mst(16, w: FontWeight.w800))]),
              const SizedBox(height: 14),
              mButton('Passer la commande', () => context.push('/s/07')),
            ]),
    );
  }
}

// ------------------------------------------------------------------ services des étudiants, par filière

/// Page dédiée aux services proposés par les étudiants : choix de la filière, puis les services de cette filière.
class ServicesScreen extends ConsumerStatefulWidget {
  const ServicesScreen({super.key});

  @override
  ConsumerState<ServicesScreen> createState() => _ServicesScreenState();
}

class _ServicesScreenState extends ConsumerState<ServicesScreen> {
  String _filiere = '', _tri = 'popular';

  @override
  Widget build(BuildContext context) {
    final f = MarcheFilters(offerType: 'service', department: _filiere, sort: _tri);
    return MarchePage(
      title: 'Services des étudiants',
      child: ListView(padding: const EdgeInsets.only(bottom: 90), children: [
        Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 10), child: Text('Choisissez une filière pour voir les services que ses étudiants proposent : design, développement, audiovisuel, réparation, cours…', style: mst(13, c: kGrey))),
        SizedBox(
          height: 44,
          child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 16), children: [
            for (final e in marcheFilieres.entries) Padding(padding: const EdgeInsets.only(right: 8), child: MChip(e.key.isEmpty ? 'Toutes' : e.value, selected: _filiere == e.key, onTap: () => setState(() => _filiere = e.key))),
          ]),
        ),
        Padding(padding: const EdgeInsets.fromLTRB(16, 10, 16, 8), child: Align(alignment: Alignment.centerLeft, child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 340), child: MDropdown(label: 'Trier par', value: _tri, items: marcheSorts, onChanged: (v) => setState(() => _tri = v))))),
        if (const {'student', 'visitor'}.contains(roleKey(ref.watch(authProvider.select((a) => a.current)))))
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Align(alignment: Alignment.centerLeft, child: mButton('Proposer mon service', () => context.push('/s/58'), icon: Icons.add)),
          ),
        mSectionTitle(_filiere.isEmpty ? 'Tous les services' : 'Services · ${marcheFilieres[_filiere] ?? _filiere}'),
        PagedCatalog(key: ValueKey('services-$_filiere-$_tri'), fn: 'marketplace_search', params: f.productParams, emptyText: 'Aucun service dans cette filière pour le moment.'),
      ]),
    );
  }
}
