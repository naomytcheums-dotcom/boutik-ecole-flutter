import 'social_profile.dart' show SocialProfile, profileSubtitle;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../gdata.dart' show gNetImage;
import '../gen.dart' show GScreen;
import '../nav.dart' show gBack, gOpen;
import 'account_menu.dart' show accountMenu;
import 'auth.dart';
import 'backend.dart';
import 'banners.dart';
import 'circle_feed.dart';
import 'collections_screens.dart' show pinCardsProvider;
import 'home_hero.dart';
import 'home_live.dart' show TalentGrid;
import 'inert_actions.dart' show shareMyProfile, shareProfile;
import 'marche/marche_data.dart' show MarcheFilters, marcheFiltersProvider, mFcfa;
import 'marche/marche_widgets.dart' show MarcheGrid;
import 'l9_common.dart' show requireProjectOwner;
import 'messages.dart' show ConversationsList, conversationsProvider;
import 'profile_links.dart' show ProfileLinkIcons;
import 'profile_networks.dart' show addNetworkLink, onProfileWebsiteTap;
import 'profile_session_state.dart' show ProfileUnavailableScreen, profileUnavailable;
import 'project_cards.dart' show ProjectGrid;
import 'project_pages.dart' show MyProjectsPage;
import 'responsive.dart';
import 'talent_passport.dart' show TalentPassportPage;
import 'seller.dart';
import 'searches.dart' show conversationSearch;
import 'seller_live.dart' show listingSubtitle, openListing;
import 'stories.dart' show StoriesBar;
import 'talents.dart' show projectTabProvider;
import 'tour.dart' show TourAnchor;
import 'vendeur.dart' show MyProfileCard;

/// Pages principales à partir de la tablette (768 px) : toute la largeur, grilles et colonnes, au lieu de l'écran de téléphone centré.
/// Les mêmes données et les mêmes actions que sur téléphone.

const _ink = Color(0xFF111015);
const _grey = Color(0xFF57545F);

/// Blocs communs aux pages larges.
TextStyle wideStyle(BuildContext c, double size, {FontWeight w = FontWeight.w500, Color color = _ink}) => _st(c, size, w: w, color: color);
Widget wideButton(BuildContext c, String label, VoidCallback onTap, {IconData? icon, bool dark = true}) => _button(c, label, onTap, icon: icon, dark: dark);
Widget wideCard({required Widget child, EdgeInsets padding = const EdgeInsets.all(18)}) => _card(child: child, padding: padding);
Widget wideSearch(BuildContext c, String hint, {ValueChanged<String>? onChanged}) => _search(c, hint, onChanged: onChanged);

/// Faux en démonstration, dans les rendus de maquette et sur téléphone.
bool wideLayout(BuildContext context) => !demoContent && !GScreen.mockupFrame && MediaQuery.of(context).size.width >= tabletFrom;

/// Taille de texte fluide (l'équivalent de clamp) : la base sur tablette, jusqu'à +22 % sur grand écran.
double fluid(BuildContext context, double base) {
  final t = ((MediaQuery.of(context).size.width - tabletFrom) / (1920 - tabletFrom)).clamp(0.0, 1.0);
  return base * (1 + 0.22 * t);
}

TextStyle _st(BuildContext c, double size, {FontWeight w = FontWeight.w500, Color color = _ink}) =>
    TextStyle(inherit: false, fontFamily: 'PlusJakartaSans', fontSize: fluid(c, size), fontWeight: w, color: color, height: 1.35, textBaseline: TextBaseline.alphabetic);

/// Fond, titre, actions puis contenu défilant, limité à 1500 px.
class WidePage extends ConsumerWidget {
  const WidePage({super.key, required this.title, this.subtitle = '', this.actions = const [], required this.children});
  final String title, subtitle;
  final List<Widget> actions, children;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final side = MediaQuery.of(context).size.width >= 1200 ? 40.0 : 24.0;
    var back = true;
    try {
      final path = GoRouterState.of(context).uri.path;
      back = !sidebarEntries.any((e) => path == '/s/${e.$1}');
    } catch (_) {
      back = false;
    }
    return Material(
      color: const Color(0xFFF6F3F6),
      child: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1500),
            child: ListView(padding: EdgeInsets.fromLTRB(side, 24, side, 120), children: [
              Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                if (back) ...[
                  Tooltip(
                    message: 'Retour',
                    child: GestureDetector(
                      key: const ValueKey('page-retour'),
                      onTap: () => gBack(context),
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(color: const Color(0x8CFFFFFF), shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 1.5), boxShadow: const [BoxShadow(color: Color(0x24403366), offset: Offset(0, 4), blurRadius: 10)]),
                        child: const Icon(Icons.arrow_back_rounded, size: 22, color: _ink),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                ],
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(title, style: _st(context, 26, w: FontWeight.w800)),
                    if (subtitle.isNotEmpty) Text(subtitle, style: _st(context, 13.5, color: _grey)),
                  ]),
                ),
                const SizedBox(width: 12),
                Wrap(spacing: 10, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  ...actions,
                  IconButton(tooltip: 'Notifications', onPressed: () => gOpen(context, '50'), icon: const Icon(Icons.notifications_none_rounded, color: _ink)),
                  IconButton(tooltip: 'Tous les menus', onPressed: () => accountMenu(context, ref), icon: const Icon(Icons.menu_rounded, color: _ink)),
                ]),
              ]),
              const SizedBox(height: 22),
              ...children,
            ]),
          ),
        ),
      ),
    );
  }
}

Widget _button(BuildContext c, String label, VoidCallback onTap, {IconData? icon, bool dark = true}) => FilledButton.icon(
      style: FilledButton.styleFrom(backgroundColor: dark ? _ink : Colors.white, foregroundColor: dark ? Colors.white : _ink, padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18), side: dark ? null : const BorderSide(color: Color(0xFFE3DFEC))),
      onPressed: onTap,
      icon: Icon(icon ?? Icons.arrow_forward_rounded, size: 18),
      label: Text(label, style: _st(c, 13.5, w: FontWeight.w700, color: dark ? Colors.white : _ink)),
    );

Widget _section(BuildContext c, String title, {String? action, VoidCallback? onTap}) => Padding(
      padding: const EdgeInsets.only(top: 28, bottom: 12),
      child: Row(children: [
        Expanded(child: Text(title, style: _st(c, 18, w: FontWeight.w800))),
        if (action != null) TextButton(onPressed: onTap, child: Text(action, style: _st(c, 13, w: FontWeight.w700, color: const Color(0xFF5A3FE0)))),
      ]),
    );

Widget _card({required Widget child, EdgeInsets padding = const EdgeInsets.all(18)}) => Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), border: Border.all(color: const Color(0xFFECE8F2))),
      child: Material(type: MaterialType.transparency, child: child),
    );

Widget _note(BuildContext c, String text) => _card(child: Text(text, style: _st(c, 13.5, color: _grey)));

Widget _search(BuildContext c, String hint, {ValueChanged<String>? onChanged, ValueChanged<String>? onSubmitted, VoidCallback? onTap}) => TextField(
      readOnly: onTap != null,
      onTap: onTap,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      style: _st(c, 14),
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: const Icon(Icons.search_rounded, color: _grey),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(28), borderSide: const BorderSide(color: Color(0xFFE3DFEC))),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(28), borderSide: const BorderSide(color: Color(0xFFE3DFEC))),
      ),
    );

/// Grille de tuiles : 2 colonnes sur tablette, 3 puis 4 sur ordinateur.
class TileGrid extends StatelessWidget {
  const TileGrid({super.key, required this.children, this.minTile = 300, this.max = 4});
  final List<Widget> children;
  final double minTile;
  final int max;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, c) {
        final n = (c.maxWidth / minTile).floor().clamp(max < 2 ? 1 : 2, max);
        final w = (c.maxWidth - 14 * (n - 1)) / n;
        return Wrap(spacing: 14, runSpacing: 14, children: [for (final child in children) SizedBox(width: w, child: child)]);
      });
}

Widget _tile(BuildContext c, IconData icon, String title, String text, VoidCallback onTap) => Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(width: 46, height: 46, decoration: BoxDecoration(color: const Color(0xFFEEE9FF), borderRadius: BorderRadius.circular(16)), child: Icon(icon, color: const Color(0xFF5A3FE0))),
            const SizedBox(height: 14),
            Text(title, style: _st(c, 15.5, w: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(text, style: _st(c, 12.5, color: _grey)),
          ]),
        ),
      ),
    );

/// Annonces d'autres vendeurs, en grille.
Widget _offers(BuildContext context, WidgetRef ref, {required bool services}) {
  final cards = ref.watch(pinCardsProvider);
  return cards.when(
    loading: () => _note(context, 'Chargement…'),
    error: (_, _) => _note(context, 'Les annonces ne peuvent pas être chargées pour le moment.'),
    data: (all) {
      final list = [for (final c in all) if (c['is_mine'] != true && ('${c['offer_type']}' == 'service') == services) c].take(12).toList();
      if (list.isEmpty) return _note(context, services ? 'Aucun service publié pour le moment.' : 'Aucun produit publié pour le moment.');
      return MarcheGrid(cards: list);
    },
  );
}

// ------------------------------------------------------------------ accueil (03)

class WideHome extends ConsumerWidget {
  const WideHome({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = ref.watch(authProvider.select((a) => a.current?.name ?? '')).trim().split(' ').first;
    void market([MarcheFilters? f]) {
      ref.read(marcheFiltersProvider.notifier).set(f ?? const MarcheFilters());
      context.push('/marche');
    }

    final wide = MediaQuery.of(context).size.width >= 900;
    final hero = ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: SizedBox(
        height: bannerHeight(context, mobile: fluid(context, 270)),
        child: heroSlot((s, i) => Stack(fit: StackFit.expand, children: [
              Image.asset(s.image, fit: BoxFit.cover),
              const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.centerLeft, end: Alignment.centerRight, colors: [Color(0xCC0D0A14), Color(0x000D0A14)]))),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
                child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text('À la une', style: _st(context, 12, w: FontWeight.w700, color: Colors.white)),
                  const SizedBox(height: 8),
                  SizedBox(width: 420, child: Text(s.title.replaceAll('\n', ' '), style: _st(context, 26, w: FontWeight.w800, color: Colors.white))),
                  const SizedBox(height: 6),
                  SizedBox(width: 380, child: Text(s.sub.replaceAll('\n', ' '), style: _st(context, 13.5, color: Colors.white))),
                  const SizedBox(height: 16),
                  _button(context, 'Découvrir', () => gOpen(context, HomeHero.destination), dark: false),
                ])),
              ),
            ])),
      ),
    );
    final shortcuts = _card(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Mon espace', style: _st(context, 15, w: FontWeight.w800)),
        const SizedBox(height: 8),
        TileGrid(minTile: wide ? 400 : 230, max: wide ? 1 : 3, children: [
        for (final (icon, label, id) in const [
          (Icons.receipt_long_outlined, 'Mes commandes', '45'),
          (Icons.favorite_border_rounded, 'Mes favoris', '25'),
          (Icons.collections_bookmark_outlined, 'Mes collections', '25b'),
          (Icons.chat_bubble_outline, 'Messages', '52'),
          (Icons.event_outlined, 'Événements', '100'),
          (Icons.card_giftcard_rounded, 'Parrainer et gagner', '240'),
        ])
          ListTile(contentPadding: EdgeInsets.zero, dense: true, leading: Icon(icon, color: _ink), title: Text(label, style: _st(context, 13.5, w: FontWeight.w600)), trailing: const Icon(Icons.chevron_right, color: _grey), onTap: () => gOpen(context, id)),
        ]),
      ]),
    );
    return WidePage(
      title: name.isEmpty ? 'Bienvenue' : 'Bienvenue, $name',
      subtitle: 'Explorez le talent étudiant',
      children: [
        TourAnchor(id: 'home.search', child: _search(context, 'Rechercher un produit, service, talent…', onTap: () => gOpen(context, '19'))),
        const SizedBox(height: 14),
        TourAnchor(
          id: 'home.categories',
          child: Wrap(spacing: 10, runSpacing: 10, children: [
          for (final (label, tap) in <(String, VoidCallback)>[
            ('Tous', () => market()),
            ('Produits', () => market(const MarcheFilters(offerType: 'product'))),
            ('Services', () => market(const MarcheFilters(offerType: 'service'))),
            ('Talents', () => gOpen(context, '70')),
            ('Projets', () => gOpen(context, '78')),
          ])
            ActionChip(label: Text(label, style: _st(context, 13, w: FontWeight.w600)), onPressed: tap, backgroundColor: Colors.white),
        ]),
        ),
        const SizedBox(height: 18),
        if (wide)
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(flex: 3, child: TourAnchor(id: 'home.hero', child: hero)), const SizedBox(width: 18), SizedBox(width: 300, child: shortcuts)])
        else ...[TourAnchor(id: 'home.hero', child: hero), const SizedBox(height: 14), shortcuts],
        _section(context, 'Produits', action: 'Voir tout', onTap: () => market(const MarcheFilters(offerType: 'product'))),
        _offers(context, ref, services: false),
        _section(context, 'Services', action: 'Voir tout', onTap: () => market(const MarcheFilters(offerType: 'service'))),
        _offers(context, ref, services: true),
        _section(context, 'Talents à découvrir', action: 'Voir tout', onTap: () => gOpen(context, '70')),
        const TalentGrid(),
        _section(context, 'Projets à découvrir', action: 'Voir tout', onTap: () => gOpen(context, '78')),
        const ProjectGrid(limit: 6, search: false),
      ],
    );
  }
}

// ------------------------------------------------------------------ mon catalogue (61)

class WideCatalogue extends ConsumerWidget {
  const WideCatalogue({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final all = ref.watch(listingsProvider);
    final rows = ref.watch(visibleListingsProvider);
    final state = ref.watch(listingsLoadProvider);
    final filter = ref.watch(sellerFilterProvider);
    return WidePage(
      title: 'Mon catalogue',
      subtitle: state == 'ok' ? '${all.length} annonce${all.length > 1 ? 's' : ''}' : '',
      actions: [
        _button(context, 'Ma boutique', () => context.push('/marche/ma-boutique'), icon: Icons.storefront_outlined, dark: false),
        _button(context, 'Nouveau produit', () => gOpen(context, '58'), icon: Icons.add_rounded),
      ],
      children: [
        _search(context, 'Rechercher une annonce', onChanged: (v) => ref.read(sellerQueryProvider.notifier).set(v)),
        const SizedBox(height: 14),
        Wrap(spacing: 10, children: [
          for (final (i, label) in const ['Tous', 'Publiés', 'Non publiés', 'Rupture'].indexed)
            ChoiceChip(label: Text(label, style: _st(context, 13, w: FontWeight.w600)), selected: filter == i, onSelected: (_) => ref.read(sellerFilterProvider.notifier).set(i)),
        ]),
        const SizedBox(height: 18),
        if (state == 'error')
          _note(context, 'Vos annonces ne peuvent pas être chargées pour le moment.')
        else if (state != 'ok' && all.isEmpty)
          _note(context, 'Chargement…')
        else if (rows.isEmpty)
          _note(context, all.isEmpty ? 'Aucune annonce pour le moment. Touchez « Nouveau produit » pour créer la première.' : 'Aucune annonce dans cette liste.')
        else
          TileGrid(minTile: 250, children: [
            for (final l in rows)
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => openListing(ref, context, l),
                child: _card(
                  padding: EdgeInsets.zero,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    ClipRRect(
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                      child: AspectRatio(
                        aspectRatio: 1.25,
                        child: l.images.isEmpty
                            ? const ColoredBox(color: Color(0xFFEDE9F6), child: Icon(Icons.image_outlined, size: 40, color: _grey))
                            : gNetImage(Backend.listingImageUrl(l.images.first), fit: BoxFit.cover, errorBuilder: (_, _, _) => const ColoredBox(color: Color(0xFFEDE9F6))),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(l.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: _st(context, 14, w: FontWeight.w700)),
                        const SizedBox(height: 2),
                        Text(l.published ? '${mFcfa(l.price)} · ${listingSubtitle(l)}' : listingSubtitle(l), maxLines: 2, overflow: TextOverflow.ellipsis, style: _st(context, 12, color: _grey)),
                        const SizedBox(height: 8),
                        Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(color: listingPillFill(l.label), borderRadius: BorderRadius.circular(11)), child: Text(l.label, style: _st(context, 11, w: FontWeight.w700, color: listingPillInk(l.label)))),
                      ]),
                    ),
                  ]),
                ),
              ),
          ]),
      ],
    );
  }
}

// ------------------------------------------------------------------ projets (78)

class WideProjects extends ConsumerWidget {
  const WideProjects({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tab = ref.watch(projectTabProvider);
    return WidePage(
      title: 'Projets innovants',
      subtitle: 'Les projets validés des étudiants',
      actions: [
        _button(context, 'Soumettre un projet ou une innovation', () async {
          if (!await requireProjectOwner(context, ref, 'soumettre un projet') || !context.mounted) return;
          Navigator.of(context).push(MaterialPageRoute(builder: (_) => const MyProjectsPage()));
        }, icon: Icons.add_rounded),
      ],
      children: [
        Wrap(spacing: 10, children: [
          for (final (i, label) in const ['Tous', 'Prototypes', 'Recherche', 'Financement'].indexed)
            ChoiceChip(label: Text(label, style: _st(context, 13, w: FontWeight.w600)), selected: tab == i, onSelected: (_) => ref.read(projectTabProvider.notifier).set(i)),
        ]),
        const SizedBox(height: 14),
        const ProjectGrid(),
      ],
    );
  }
}

// ------------------------------------------------------------------ profil (10)

class WideProfile extends ConsumerWidget {
  const WideProfile({super.key, this.view, this.onPrimary});

  /// Profil d'une autre personne ; nul : le mien.
  final SocialProfile? view;
  final VoidCallback? onPrimary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (view != null) return _other(context, ref, view!, onPrimary);
    final a = ref.watch(authProvider.select((x) => x.current));
    if (a == null) {
      if (profileUnavailable(a)) return const ProfileUnavailableScreen();
      return WidePage(title: 'Mon profil', children: [_note(context, 'Connectez-vous pour voir votre profil.'), const SizedBox(height: 12), Align(alignment: Alignment.centerLeft, child: _button(context, 'Se connecter', () => gOpen(context, '11')))]);
    }
    final student = a.role == 1 && a.staff.isEmpty;
    final listings = student ? [for (final l in ref.watch(listingsProvider)) if (l.published) l] : const <Listing>[];
    final twoColumns = MediaQuery.of(context).size.width >= 900;
    final identity = _card(
      child: Column(children: [
        GestureDetector(
          onTap: () => editProfileDialog(context, ref),
          child: CircleAvatar(
            radius: 56,
            backgroundColor: const Color(0xFFEDE9F6),
            foregroundImage: a.avatarUrl.isEmpty ? null : NetworkImage(a.avatarUrl),
            child: Text(a.name.isEmpty ? '?' : a.name.characters.first.toUpperCase(), style: _st(context, 30, w: FontWeight.w800, color: _grey)),
          ),
        ),
        const SizedBox(height: 12),
        Text(a.name, textAlign: TextAlign.center, style: _st(context, 20, w: FontWeight.w800)),
        const SizedBox(height: 6),
        if (a.skills.trim().isNotEmpty)
          Wrap(alignment: WrapAlignment.center, spacing: 6, runSpacing: 6, children: [
            for (final s in a.skills.split(RegExp(r'[,;\n]')))
              if (s.trim().isNotEmpty) Chip(label: Text(s.trim(), style: _st(context, 11.5, w: FontWeight.w600))),
          ]),
        const SizedBox(height: 14),
        Wrap(alignment: WrapAlignment.center, spacing: 10, runSpacing: 10, children: [
          _button(context, 'Modifier mon profil', () => editProfileDialog(context, ref), icon: Icons.edit_outlined),
          _button(context, 'Partager', () => shareMyProfile(context, ref), icon: Icons.ios_share_rounded, dark: false),
          _button(context, 'Site web', () => onProfileWebsiteTap(context, ref), icon: Icons.language_rounded, dark: false),
          _button(context, 'Ajouter un réseau', () => addNetworkLink(context, ref), icon: Icons.add_link_rounded, dark: false),
        ]),
        const SizedBox(height: 12),
        const SizedBox(height: 40, child: ProfileLinkIcons()),
      ]),
    );
    final content = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Mes photos et vidéos phares', style: _st(context, 16, w: FontWeight.w800)),
      const SizedBox(height: 10),
      Row(children: [
        for (var i = 0; i < 3; i++) ...[
          if (i > 0) const SizedBox(width: 14),
          Expanded(child: AspectRatio(aspectRatio: 0.7, child: FeaturedVideo(slot: i))),
        ],
      ]),
      if (listings.isNotEmpty) ...[
        _section(context, 'Mes annonces publiées', action: 'Mon catalogue', onTap: () => gOpen(context, '61')),
        TileGrid(minTile: 200, children: [
          for (final l in listings.take(8))
            GestureDetector(
              onTap: () => openListing(ref, context, l),
              child: _card(
                padding: const EdgeInsets.all(10),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  ClipRRect(borderRadius: BorderRadius.circular(16), child: AspectRatio(aspectRatio: 1, child: l.images.isEmpty ? const ColoredBox(color: Color(0xFFEDE9F6)) : gNetImage(Backend.listingImageUrl(l.images.first), fit: BoxFit.cover, errorBuilder: (_, _, _) => const ColoredBox(color: Color(0xFFEDE9F6))))),
                  const SizedBox(height: 8),
                  Text(l.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: _st(context, 13, w: FontWeight.w700)),
                  Text(mFcfa(l.price), style: _st(context, 12, color: _grey)),
                ]),
              ),
            ),
        ]),
      ],
      const SizedBox(height: 22),
      Container(padding: const EdgeInsets.all(18), decoration: BoxDecoration(color: const Color(0xFFEEE9F4), borderRadius: BorderRadius.circular(24)), child: LayoutBuilder(builder: (context, c) => MyProfileCard(width: c.maxWidth))),
    ]);
    return WidePage(
      title: 'Mon profil',
      children: [
        if (twoColumns)
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [SizedBox(width: 340, child: identity), const SizedBox(width: 22), Expanded(child: content)])
        else ...[identity, const SizedBox(height: 22), content],
      ],
    );
  }
}

// ------------------------------------------------------------------ profil d'une autre personne

Widget _other(BuildContext context, WidgetRef ref, SocialProfile p, VoidCallback? onPrimary) {
  final me = Backend.userId ?? '';
  final products = [for (final x in ref.watch(allProductsProvider)) if (x.sellerId == p.id && p.id != me) x];
  Widget stat(String value, String label) => Expanded(child: Column(children: [Text(value, style: _st(context, 18, w: FontWeight.w800)), Text(label, style: _st(context, 11.5, color: _grey))]));
  final identity = _card(
    child: Column(children: [
      CircleAvatar(
        radius: 56,
        backgroundColor: const Color(0xFFEDE9F6),
        foregroundImage: p.avatarUrl.isEmpty ? null : NetworkImage(p.avatarUrl),
        child: Text(p.name.isEmpty ? '?' : p.name.characters.first.toUpperCase(), style: _st(context, 30, w: FontWeight.w800, color: _grey)),
      ),
      const SizedBox(height: 12),
      Text(p.name, textAlign: TextAlign.center, style: _st(context, 20, w: FontWeight.w800)),
      Text(profileSubtitle(p), textAlign: TextAlign.center, style: _st(context, 12.5, color: _grey)),
      if (p.bio.trim().isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: Text(p.bio.trim(), textAlign: TextAlign.center, style: _st(context, 13))),
      const SizedBox(height: 14),
      Row(children: [stat('${p.postsCount}', 'Publications'), stat('${p.followersCount}', 'Abonnés'), stat('${p.followingCount}', 'Suivis')]),
      const SizedBox(height: 14),
      Wrap(alignment: WrapAlignment.center, spacing: 10, runSpacing: 10, children: [
        _button(context, 'Écrire', () => onPrimary?.call(), icon: Icons.chat_bubble_outline),
        _button(context, 'Partager', () => shareProfile(context, id: p.id, name: p.name, department: p.department, institution: p.institution), icon: Icons.ios_share_rounded, dark: false),
        _button(context, 'Site web', () => onProfileWebsiteTap(context, ref, userId: p.id, ownerName: p.name), icon: Icons.language_rounded, dark: false),
        if (p.role == 'student') _button(context, 'Talent Passport', () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => TalentPassportPage(userId: p.id, ownerName: p.name))), icon: Icons.verified_outlined, dark: false),
      ]),
      const SizedBox(height: 12),
      SizedBox(height: 40, child: ProfileLinkIcons(userId: p.id)),
    ]),
  );
  final content = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text('Photos et vidéos phares', style: _st(context, 16, w: FontWeight.w800)),
    const SizedBox(height: 10),
    Row(children: [
      for (var i = 0; i < 3; i++) ...[
        if (i > 0) const SizedBox(width: 14),
        Expanded(child: AspectRatio(aspectRatio: 0.7, child: FeaturedVideo(slot: i, userId: p.id))),
      ],
    ]),
    if (p.skills.trim().isNotEmpty) ...[
      _section(context, 'Compétences'),
      Wrap(spacing: 8, runSpacing: 8, children: [for (final s in p.skills.split(RegExp(r'[,;\n]'))) if (s.trim().isNotEmpty) Chip(label: Text(s.trim(), style: _st(context, 12, w: FontWeight.w600)))]),
    ],
    if (products.isNotEmpty) ...[
      _section(context, 'Ses annonces'),
      TileGrid(minTile: 210, children: [
        for (final x in products)
          _card(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(x.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: _st(context, 13.5, w: FontWeight.w700)),
              Text(mFcfa(x.price), style: _st(context, 12.5, color: _grey)),
              if (x.id != null) TextButton(onPressed: () => context.push('/marche/produit/${x.id}'), child: const Text('Voir le produit')),
            ]),
          ),
      ]),
    ],
  ]);
  return WidePage(
    title: p.role == 'student' ? 'Profil étudiant' : 'Profil',
    children: [
      if (Navigator.of(context).canPop()) Align(alignment: Alignment.centerLeft, child: TextButton.icon(onPressed: () => Navigator.of(context).maybePop(), icon: const Icon(Icons.arrow_back), label: const Text('Retour'))),
      if (MediaQuery.of(context).size.width >= 900)
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [SizedBox(width: 340, child: identity), const SizedBox(width: 22), Expanded(child: content)])
      else ...[identity, const SizedBox(height: 22), content],
    ],
  );
}

// ------------------------------------------------------------------ messages (52), réseau social (244), Kéla (231)

class WideMessages extends ConsumerWidget {
  const WideMessages({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final h = MediaQuery.of(context).size.height - 260;
    final list = _card(
      padding: const EdgeInsets.all(12),
      child: Column(children: [
        _search(context, 'Rechercher une conversation', onSubmitted: (v) => conversationSearch(context, v)),
        const SizedBox(height: 8),
        SizedBox(height: h < 360 ? 360 : h, child: const ConversationsList()),
      ]),
    );
    final side = _card(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Besoin d’écrire à quelqu’un ?', style: _st(context, 15, w: FontWeight.w800)),
        const SizedBox(height: 6),
        Text('Ouvrez une conversation de la liste, ou partez d’une annonce, d’une commande ou d’un profil.', style: _st(context, 13, color: _grey)),
        const SizedBox(height: 14),
        Wrap(spacing: 10, runSpacing: 10, children: [
          _button(context, 'Explorer les talents', () => gOpen(context, '70'), icon: Icons.person_search_outlined, dark: false),
          _button(context, 'Mes commandes', () => gOpen(context, '45'), icon: Icons.receipt_long_outlined, dark: false),
        ]),
      ]),
    );
    return WidePage(
      title: 'Messages',
      actions: [IconButton(tooltip: 'Actualiser', onPressed: () => ref.read(conversationsProvider.notifier).refresh(), icon: const Icon(Icons.refresh_rounded, color: _ink))],
      children: [
        if (MediaQuery.of(context).size.width >= 900)
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(flex: 3, child: list), const SizedBox(width: 18), Expanded(flex: 2, child: side)])
        else
          list,
      ],
    );
  }
}

class WideSocial extends ConsumerWidget {
  const WideSocial({super.key, this.focusPostId = ''});
  final String focusPostId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final h = MediaQuery.of(context).size.height - 130;
    final three = MediaQuery.of(context).size.width >= 1200;
    // histoires et filtres défilent avec le fil
    final feed = LayoutBuilder(builder: (context, c) {
      final w = c.maxWidth > 640 ? 640.0 : c.maxWidth;
      return Center(
        child: CircleFeed(width: w, height: h < 420 ? 420 : h, focusPostId: focusPostId, header: const [SizedBox(height: 96, child: StoriesBar()), SizedBox(height: 10), CircleTabs(), SizedBox(height: 12)]),
      );
    });
    final links = _card(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (final (icon, label, id) in const [
          (Icons.play_circle_outline, 'Reels et lives', '245'),
          (Icons.groups_2_outlined, 'Communautés', '103'),
          (Icons.event_outlined, 'Événements', '100'),
          (Icons.emoji_events_outlined, 'Hackathons et concours', '160'),
          (Icons.notifications_none_rounded, 'Notifications', '50'),
        ])
          ListTile(contentPadding: EdgeInsets.zero, leading: Icon(icon, color: _ink), title: Text(label, style: _st(context, 13.5, w: FontWeight.w600)), onTap: () => gOpen(context, id)),
      ]),
    );
    return WidePage(
      title: 'Réseau social',
      children: [if (three) Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: feed), const SizedBox(width: 22), SizedBox(width: 300, child: links)]) else feed],
    );
  }
}

class WideKela extends ConsumerWidget {
  const WideKela({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = ref.watch(authProvider.select((a) => a.current?.name ?? '')).trim().split(' ').first;
    return WidePage(
      title: name.isEmpty ? 'Bonjour' : 'Bonjour $name',
      subtitle: 'Que fait-on aujourd’hui ?',
      children: [
        TileGrid(minTile: 260, children: [
          _tile(context, Icons.mic_none_rounded, 'Brief express', 'Décris ton besoin à voix haute', () => gOpen(context, '230')),
          _tile(context, Icons.chat_bubble_outline, 'Parle à Kéla', 'Écrire ou dicter à Kéla', () => gOpen(context, '232')),
          _tile(context, Icons.add_task_rounded, 'Déposer un besoin', 'Logo, affiche, vidéo : Kéla t’oriente vers les bons talents.', () => gOpen(context, '191')),
          _tile(context, Icons.timeline_rounded, 'Suivre ma mission', 'Étapes, preuves et paiement par jalons.', () => gOpen(context, '201')),
          _tile(context, Icons.person_search_outlined, 'Voir les profils', 'Les talents étudiants qui peuvent réaliser ton besoin.', () => gOpen(context, '70')),
        ]),
      ],
    );
  }
}
