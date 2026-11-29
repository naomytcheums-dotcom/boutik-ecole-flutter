import 'seller_new_product.dart' show VideoPreview;
import 'package:go_router/go_router.dart' show GoRouter;
import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../gen.dart' show gToast;
import '../i18n.dart' show Text;
import 'auth.dart';
import 'backend.dart';
import 'store.dart' show favoritesProvider;
import 'marche/marche_data.dart';
import 'marche/marche_widgets.dart';

/// Mes collections : listes nommées de favoris, privées (le partage par lien et la publication ne sont pas encore proposés : aucune page ne les lit).
/// Tout vient du serveur (migration 20261114001600). Les produits d'une liste sont retenus par leur titre.

const collectionVisibilities = {'private': 'Privée', 'shared': 'Partagée', 'public': 'Publique'};

class ProductCollection {
  const ProductCollection({required this.id, required this.name, required this.visibility, this.items = const []});
  final String id, name, visibility;
  final List<String> items;
  factory ProductCollection.fromJson(Map<String, dynamic> j) =>
      ProductCollection(id: '${j['id']}', name: '${j['name']}', visibility: '${j['visibility']}', items: [for (final x in (j['items'] as List? ?? const [])) '$x']);
}

/// « 12 articles · Privée », « 1 article · Publique », « Vide · Partagée ».
String collectionSubtitle(ProductCollection c) =>
    '${c.items.isEmpty ? 'Vide' : c.items.length == 1 ? '1 article' : '${c.items.length} articles'} · ${collectionVisibilities[c.visibility] ?? 'Privée'}';

final collectionsProvider = FutureProvider.autoDispose<List<ProductCollection>>((ref) async {
  ref.watch(authProvider.select((a) => a.current?.serverId));
  final r = await marcheCall('collections_list', const {});
  if (r.error != null) throw MarcheException(r.error);
  return [for (final x in (r.data as List? ?? const [])) ProductCollection.fromJson(Map<String, dynamic>.from(x as Map))];
});

Future<bool> _call(BuildContext context, String fn, Map<String, dynamic> params, {String? ok}) async {
  final r = await marcheCall(fn, params);
  if (!context.mounted) return false;
  if (r.error != null) {
    gToast(context, Backend.userMessage('${r.error}'));
    return false;
  }
  if (ok != null) gToast(context, ok);
  return true;
}

/// Crée (ou renomme) une collection : nom + visibilité. Appelée par le bouton « + » de la page et par « Créer une collection ».
Future<void> editCollection(BuildContext context, WidgetRef ref, {ProductCollection? current}) async {
  if (!await requireLogin(context, ref, 'créer une collection') || !context.mounted) return;
  final name = TextEditingController(text: current?.name ?? '');
  var vis = current?.visibility ?? 'private';
  String? nameError;
  final ok = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(8))),
    builder: (c) => StatefulBuilder(
      builder: (c, setS) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(c).viewInsets.bottom),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(current == null ? 'Nouvelle collection' : 'Modifier la collection', style: mst(18, w: FontWeight.w800)),
          const SizedBox(height: 12),
          TextField(controller: name, autofocus: true, maxLength: 60, onChanged: (_) { if (nameError != null) setS(() => nameError = null); }, decoration: InputDecoration(errorText: nameError, labelText: 'Nom', hintText: 'Cadeaux d’anniversaire', border: OutlineInputBorder(borderRadius: BorderRadius.circular(4)))),
          const SizedBox(height: 6),
          // Aucune page ne lit encore les collections d'autrui : seule « Privée » est proposée (une collection déjà partagée garde son état tant qu'on ne la modifie pas).
          MDropdown(label: 'Visibilité', value: vis, items: {'private': 'Privée', if (vis != 'private') vis: collectionVisibilities[vis] ?? vis}, onChanged: (v) => setS(() => vis = v)),
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(vis == 'private' ? 'Vous seul la voyez. Le partage par lien sera proposé ultérieurement.' : 'Cette collection est marquée comme partagée, mais aucune page ne l’affiche encore. Privée, elle reste visible par vous seul.', style: mst(12, c: kGrey)),
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: mButton('Annuler', () => Navigator.pop(c, false), dark: false)),
            const SizedBox(width: 10),
            Expanded(child: mButton(current == null ? 'Créer' : 'Enregistrer', () {
              // la fenêtre reste ouverte et garde la saisie tant que le nom manque
              if (name.text.trim().isEmpty) return setS(() => nameError = 'Donnez un nom à la collection.');
              Navigator.pop(c, true);
            })),
          ]),
        ]),
      ),
    ),
  );
  if (ok != true || !context.mounted) return;
  if (await _call(context, 'collection_save', {'p_id': current?.id, 'p_name': name.text, 'p_visibility': vis}, ok: current == null ? 'Collection créée' : 'Collection modifiée')) ref.invalidate(collectionsProvider);
}

/// Contenu d'une collection : retirer un produit, ajouter parmi les favoris, modifier, supprimer.
class CollectionSheet extends ConsumerWidget {
  const CollectionSheet({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.watch(collectionsProvider).asData?.value.where((x) => x.id == id).firstOrNull;
    if (c == null) return const SizedBox(height: 120, child: Center(child: CircularProgressIndicator()));
    final favs = ref.watch(favoritesProvider);
    final addable = [for (final f in favs) if (!c.items.contains(f)) f];
    Future<void> toggle(String t) async {
      if (await _call(context, 'collection_item_toggle', {'p_id': id, 'p_title': t})) ref.invalidate(collectionsProvider);
    }

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
      child: ListView(padding: const EdgeInsets.all(20), shrinkWrap: true, children: [
        Row(children: [
          Expanded(child: Text(c.name, style: mst(18, w: FontWeight.w800))),
          IconButton(tooltip: 'Modifier', icon: const Icon(Icons.edit_outlined), onPressed: () => editCollection(context, ref, current: c)),
          IconButton(
            tooltip: 'Supprimer',
            icon: const Icon(Icons.delete_outline),
            onPressed: () async {
              final yes = await showDialog<bool>(
                context: context,
                builder: (d) => AlertDialog(
                  title: Text('Supprimer « ${c.name} » ?'),
                  content: Text('Les produits restent dans vos favoris : seule la liste disparaît.'),
                  actions: [TextButton(onPressed: () => Navigator.pop(d, false), child: Text('Annuler')), TextButton(onPressed: () => Navigator.pop(d, true), child: Text('Supprimer'))],
                ),
              );
              if (yes != true || !context.mounted) return;
              if (await _call(context, 'collection_delete', {'p_id': id}, ok: 'Collection supprimée')) {
                ref.invalidate(collectionsProvider);
                if (context.mounted) Navigator.pop(context);
              }
            },
          ),
        ]),
        Text(collectionSubtitle(c), style: mst(12.5, c: kGrey)),
        const SizedBox(height: 10),
        if (c.items.isEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Text('Cette collection est vide. Ajoutez des produits depuis vos favoris ci-dessous.', style: mst(13, c: kGrey))),
        for (final t in c.items)
          ListTile(contentPadding: EdgeInsets.zero, leading: ClipRRect(borderRadius: BorderRadius.circular(10), child: SizedBox(width: 48, height: 48, child: _media(_cardOf(ref.watch(pinCardsProvider).value ?? const [], t)))), title: Text(t, style: mst(13.5, w: FontWeight.w600)), trailing: IconButton(tooltip: 'Retirer', icon: const Icon(Icons.remove_circle_outline), onPressed: () => toggle(t))),
        if (addable.isNotEmpty) ...[
          mSectionTitle('Ajouter depuis mes favoris'),
          for (final t in addable) ListTile(contentPadding: EdgeInsets.zero, title: Text(t, style: mst(13.5)), trailing: IconButton(tooltip: 'Ajouter', icon: const Icon(Icons.add_circle_outline), onPressed: () => toggle(t))),
        ] else if (favs.isEmpty)
          Text('Touchez le cœur d’un produit pour l’ajouter à vos favoris, puis rangez-le ici.', style: mst(12.5, c: kGrey)),
      ]),
    );
  }
}

/// Annonces publiées (avec photo), pour les couvertures des collections et les idées à enregistrer. Une lecture impossible : aucune image.
final pinCardsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final r = await marcheCall('marketplace_search', const {'p_sort': 'recent', 'p_limit': 60});
  if (r.error != null || r.data is! List) return const <Map<String, dynamic>>[];
  return [for (final x in r.data as List) Map<String, dynamic>.from(x as Map)];
}, retry: (_, _) => null);

Map<String, dynamic>? _cardOf(List<Map<String, dynamic>> cards, String title) => cards.where((c) => '${c['title']}' == title).firstOrNull;

int pinColumns(double w) => w < 600 ? 2 : (w < 900 ? 3 : (w < 1300 ? 4 : 5));

/// Image (ou vidéo) d'une idée, sinon un fond neutre avec le titre.
Widget _media(Map<String, dynamic>? card) {
  final image = mImageUrl(card?['image']);
  final video = '${card?['video_url'] ?? ''}';
  if (image.isEmpty && video.startsWith('http')) return VideoPreview(video);
  return MImage(image);
}

/// Feuille « Enregistrer dans… » : cocher une collection, ou en créer une sans quitter la page.
Future<void> saveToCollection(BuildContext context, WidgetRef ref, String title, {Map<String, dynamic>? card}) async {
  if (!await requireLogin(context, ref, 'créer une collection') || !context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => SaveSheet(title: title, card: card),
  );
}

class SaveSheet extends ConsumerStatefulWidget {
  const SaveSheet({super.key, required this.title, this.card});
  final String title;
  final Map<String, dynamic>? card;
  @override
  ConsumerState<SaveSheet> createState() => _SaveSheetState();
}

class _SaveSheetState extends ConsumerState<SaveSheet> {
  final _name = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _toggle(String id) async {
    setState(() => _busy = true);
    if (await _call(context, 'collection_item_toggle', {'p_id': id, 'p_title': widget.title})) ref.invalidate(collectionsProvider);
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _create() async {
    final name = _name.text.trim();
    if (name.isEmpty) return gToast(context, 'Donnez un nom à la collection.');
    setState(() => _busy = true);
    final r = await marcheCall('collection_save', {'p_id': null, 'p_name': name, 'p_visibility': 'private'});
    if (!mounted) return;
    if (r.error != null) {
      setState(() => _busy = false);
      return gToast(context, Backend.userMessage('${r.error}'));
    }
    await _call(context, 'collection_item_toggle', {'p_id': '${r.data}', 'p_title': widget.title}, ok: 'Enregistré dans « $name »');
    ref.invalidate(collectionsProvider);
    if (!mounted) return;
    _name.clear();
    setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final cols = ref.watch(collectionsProvider).value ?? const <ProductCollection>[];
    final id = '${widget.card?['id'] ?? ''}';
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
        child: ListView(padding: const EdgeInsets.all(20), shrinkWrap: true, children: [
          Row(children: [
            ClipRRect(borderRadius: BorderRadius.circular(14), child: SizedBox(width: 64, height: 64, child: _media(widget.card))),
            const SizedBox(width: 12),
            Expanded(child: Text(widget.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: mst(15, w: FontWeight.w800))),
          ]),
          const SizedBox(height: 14),
          Text('Enregistrer dans', style: mst(13, w: FontWeight.w700, c: kGrey)),
          for (final c in cols)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(c.name, style: mst(14, w: FontWeight.w600)),
              subtitle: Text(collectionSubtitle(c), style: mst(11.5, c: kGrey)),
              trailing: Icon(c.items.contains(widget.title) ? Icons.check_circle : Icons.add_circle_outline, color: c.items.contains(widget.title) ? kGreen : kInk),
              onTap: _busy ? null : () => _toggle(c.id),
            ),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: TextField(controller: _name, maxLength: 60, onSubmitted: (_) => _create(), decoration: InputDecoration(counterText: '', hintText: 'Nouvelle collection', isDense: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(14))))),
            const SizedBox(width: 8),
            mButton('Créer', _busy ? null : _create),
          ]),
          if (id.isNotEmpty) ...[
            const SizedBox(height: 12),
            mButton('Voir le produit', () {
              final router = GoRouter.of(context);
              Navigator.pop(context);
              router.push('/marche/produit/$id');
            }, dark: false, width: double.infinity),
          ],
        ]),
      ),
    );
  }
}

/// Mur d'images en colonnes de hauteurs variées.
class PinWall extends StatelessWidget {
  const PinWall({super.key, required this.titles, required this.cards, required this.onTap});
  final List<String> titles;
  final List<Map<String, dynamic>> cards;
  final void Function(String title, Map<String, dynamic>? card) onTap;

  static const _ratios = [0.72, 1.0, 0.8, 1.2, 0.66];

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, c) {
        final n = pinColumns(c.maxWidth);
        final columns = List.generate(n, (_) => <Widget>[]);
        for (var i = 0; i < titles.length; i++) {
          final t = titles[i];
          final card = _cardOf(cards, t);
          columns[i % n].add(Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Semantics(
              button: true,
              label: 'Enregistrer $t',
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onTap(t, card),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: AspectRatio(
                      aspectRatio: _ratios[i % _ratios.length],
                      child: Stack(fit: StackFit.expand, children: [
                        _media(card),
                        const Positioned(right: 8, top: 8, child: DecoratedBox(decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle), child: Padding(padding: EdgeInsets.all(6), child: Icon(Icons.bookmark_add_outlined, size: 18, color: kInk)))),
                      ]),
                    ),
                  ),
                  Padding(padding: const EdgeInsets.fromLTRB(4, 6, 4, 0), child: Text(t, maxLines: 2, overflow: TextOverflow.ellipsis, style: mst(12.5, w: FontWeight.w600))),
                ]),
              ),
            ),
          ));
        }
        return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (var k = 0; k < n; k++) ...[if (k > 0) const SizedBox(width: 12), Expanded(child: Column(children: columns[k]))],
        ]);
      });
}

/// Couverture d'une collection : jusqu'à trois images de son contenu.
class _Board extends StatelessWidget {
  const _Board({required this.c, required this.cards, required this.onTap});
  final ProductCollection c;
  final List<Map<String, dynamic>> cards;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    Widget slot(int i) => i < c.items.length ? SizedBox.expand(child: _media(_cardOf(cards, c.items[i]))) : const ColoredBox(color: Color(0xFFEFEBFA));
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: AspectRatio(
            aspectRatio: 1.45,
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Expanded(flex: 2, child: slot(0)),
              const SizedBox(width: 2),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Expanded(child: slot(1)), const SizedBox(height: 2), Expanded(child: slot(2))])),
            ]),
          ),
        ),
        const SizedBox(height: 6),
        Text(c.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: mst(13.5, w: FontWeight.w700)),
        Text(collectionSubtitle(c), maxLines: 1, overflow: TextOverflow.ellipsis, style: mst(11.5, c: kGrey)),
      ]),
    );
  }
}

/// Mes collections (connecté), à la manière d'un mur d'idées : collections avec couvertures, favoris et annonces en images.
class CollectionsPanel extends ConsumerWidget {
  const CollectionsPanel({super.key, this.width, this.height});
  final double? width, height;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (Backend.ready && ref.watch(authProvider.select((a) => a.current == null))) return SizedBox(width: width, height: 140, child: Center(child: Text('Connectez-vous pour voir vos collections.', style: mst(13, c: kGrey))));
    final cols = ref.watch(collectionsProvider);
    final favs = ref.watch(favoritesProvider);
    final cards = ref.watch(pinCardsProvider).value ?? const <Map<String, dynamic>>[];
    final ideas = [for (final c in cards) if (!favs.contains('${c['title']}') && c['is_mine'] != true) '${c['title']}'];
    void pin(String t, Map<String, dynamic>? card) => saveToCollection(context, ref, t, card: card);
    return SizedBox(
      width: width,
      height: height,
      child: ListView(padding: const EdgeInsets.only(bottom: 100), children: [
        Text('Mes collections', style: mst(15, w: FontWeight.w800)),
        const SizedBox(height: 8),
        cols.when(
          loading: () => const Padding(padding: EdgeInsets.all(20), child: Center(child: CircularProgressIndicator())),
          error: (e, _) => Text(e is MarcheException ? e.toString() : marcheErrorText('$e'), style: mst(13, c: kGrey)),
          data: (rows) => rows.isEmpty
              ? Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Text('Aucune collection pour le moment. Touchez une image ci-dessous pour créer la première.', style: mst(13, c: kGrey)))
              : LayoutBuilder(builder: (context, c) {
                  final n = pinColumns(c.maxWidth);
                  final w = (c.maxWidth - 12 * (n - 1)) / n;
                  return Wrap(spacing: 12, runSpacing: 14, children: [
                    for (final col in rows)
                      SizedBox(width: w, child: _Board(c: col, cards: cards, onTap: () => showModalBottomSheet<void>(context: context, isScrollControlled: true, backgroundColor: Colors.white, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))), builder: (_) => CollectionSheet(id: col.id)))),
                  ]);
                }),
        ),
        const SizedBox(height: 10),
        Align(alignment: Alignment.centerLeft, child: mButton('Créer une collection', () => editCollection(context, ref), dark: false, icon: Icons.add)),
        const SizedBox(height: 18),
        Text('Tous mes favoris', style: mst(15, w: FontWeight.w800)),
        const SizedBox(height: 8),
        if (favs.isEmpty)
          Text('Aucun favori pour le moment.\nTouchez le cœur d’un produit pour l’ajouter ici.', style: mst(13, c: kGrey).copyWith(height: 1.5))
        else
          PinWall(titles: favs, cards: cards, onTap: pin),
        if (ideas.isNotEmpty) ...[
          const SizedBox(height: 18),
          Text('Idées à enregistrer', style: mst(15, w: FontWeight.w800)),
          const SizedBox(height: 8),
          PinWall(titles: ideas, cards: cards, onTap: pin),
        ],
      ]),
    );
  }
}

/// Page « Mes collections » : toute la largeur disponible.
class CollectionsPage extends ConsumerWidget {
  const CollectionsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => const MarchePage(title: 'Mes collections', child: Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: CollectionsPanel(width: double.infinity)));
}
