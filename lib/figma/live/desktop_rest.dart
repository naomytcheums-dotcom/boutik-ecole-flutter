import 'social_profile.dart' show SocialProfilePanel;
import 'modules.dart' show LiveRoom;
import 'lots.dart' show inviteMemberDialog;
import 'lot20.dart' show listingsListing;
import 'contests.dart' show myContestTeamsProvider;
import 'hackathons.dart' show currentEventProvider, placesKnown, placesLeft, prizeShort, registrationsProvider, shareEventLink;
import 'l10_hackathons.dart' show ContestInfoPanel;
import 'l8_opportunites.dart' show RecommendedOpportunities;
import 'ent_f3b.dart' show DefisPanel, ProposalsPanel, RecruitPanel, openOfferForm, peutOrganiser;
import 'vendeur_public.dart' show SellerProfileBlock;
import 'decisions.dart' show CmsPageOverlay, cmsPagesProvider;
import '../gen.dart' show GScreen, gToast;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/repositories/repositories.dart' show cartProvider;
import '../gdata.dart' show gNetImage;
import '../nav.dart';
import 'desktop_pages.dart';
import 'home_live.dart' show TalentGrid;
import 'impact.dart' show showroomCities, showroomCityProvider, showroomListingsProvider;
import 'l10_ateliers.dart' show LivesAgendaPanel, livesScopeProvider;
import 'lives.dart' show LiveCreateForm, LivesHome;
import 'marche/marche_data.dart' show mFcfa, mImageUrl;
import 'opportunites.dart' show CompanySummary, StartupSupport;
import 'orders_list.dart' show ClientSummary;
import 'premium_pub.dart' show ShortcutsPanel;
import 'produits_liste.dart' show ProductCards;
import 'guide_pages.dart' show GuideBrowser, HelpSearchResults, helpQueryProvider;
import 'tour.dart' show startGuidedTour;
import 'services.dart';
import 'store.dart';
import 'trust_guides.dart' show showTrustGuide;

/// Dernière série de pages tablette et ordinateur : services, showroom, « Mon espace », directs, ateliers, découverte du cercle,
/// centre de confiance et guide, ainsi que les volets de droite des écrans qui gardent leur composition (Kéla, reels, adresse).
/// Les mêmes données et les mêmes actions que sur téléphone.

const _grey = Color(0xFF57545F);

Widget _split(BuildContext context, Widget main, Widget side, {double sideWidth = 340}) => MediaQuery.of(context).size.width >= 900
    ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: main), const SizedBox(width: 22), SizedBox(width: sideWidth, child: side)])
    : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [main, const SizedBox(height: 18), side]);

Widget _chips(BuildContext context, List<String> labels, int selected, ValueChanged<int> onSelected) => Wrap(spacing: 10, runSpacing: 8, children: [
      for (final (i, label) in labels.indexed) ChoiceChip(label: Text(label, style: wideStyle(context, 13, w: FontWeight.w600)), selected: selected == i, onSelected: (_) => onSelected(i)),
    ]);

Widget _links(BuildContext context, String title, List<(IconData, String, VoidCallback)> entries) => wideCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: wideStyle(context, 15, w: FontWeight.w800)),
        const SizedBox(height: 6),
        for (final (icon, label, onTap) in entries)
          ListTile(contentPadding: EdgeInsets.zero, leading: Icon(icon, color: const Color(0xFF111015)), title: Text(label, style: wideStyle(context, 13.5, w: FontWeight.w600)), trailing: const Icon(Icons.chevron_right, color: _grey), onTap: onTap),
      ]),
    );

double _tall(BuildContext context, [double less = 250]) {
  final h = MediaQuery.of(context).size.height - less;
  return h < 420 ? 420 : h;
}

class WideServices extends ConsumerWidget {
  const WideServices({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final all = ref.watch(servicesProvider);
    final list = ref.watch(filteredServicesProvider);
    final read = ref.watch(servicesReadProvider);
    final Widget content;
    if (all.isEmpty) {
      content = wideCard(
        child: Text(
          read.isLoading ? 'Chargement des services…' : ((read.hasError || (read.value ?? 0) < 0) ? 'Les services ne peuvent pas être chargés pour le moment.' : 'Aucun service publié pour le moment. Les étudiants peuvent en proposer depuis leur espace vendeur.'),
          style: wideStyle(context, 13.5, color: _grey),
        ),
      );
    } else if (list.isEmpty) {
      content = wideCard(child: Text('Aucun service dans cette catégorie pour le moment.', style: wideStyle(context, 13.5, color: _grey)));
    } else {
      content = TileGrid(minTile: 260, children: [
        for (final l in list)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => openService(context, ref, l),
            child: wideCard(
              padding: const EdgeInsets.all(12),
              child: Row(children: [
                ClipRRect(borderRadius: BorderRadius.circular(14), child: SizedBox(width: 72, height: 72, child: servicePhoto(l).startsWith('http') ? gNetImage(servicePhoto(l), fit: BoxFit.cover, errorBuilder: (_, _, _) => const ColoredBox(color: Color(0xFFEDE9F6))) : const ColoredBox(color: Color(0xFFEDE9F6), child: Icon(Icons.design_services_outlined)))),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(l.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: wideStyle(context, 14, w: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(servicePriceLine(l), maxLines: 2, overflow: TextOverflow.ellipsis, style: wideStyle(context, 12, color: _grey)),
                  ]),
                ),
              ]),
            ),
          ),
      ]);
    }
    return WidePage(
      title: 'Services et prestations',
      actions: [wideButton(context, 'Mes devis', () => quotesDialog(context, ref), icon: Icons.request_quote_outlined, dark: false)],
      children: [
        _chips(context, const ['Tous', 'Design', 'Développement', 'Tutorat', 'Photo'], ref.watch(serviceFilterProvider), (i) => ref.read(serviceFilterProvider.notifier).set(i)),
        const SizedBox(height: 16),
        _split(
          context,
          content,
          wideCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text('Un service sur mesure ?', style: wideStyle(context, 16, w: FontWeight.w800)),
              const SizedBox(height: 6),
              Text('Choisissez un service : son prestataire vous répond.', style: wideStyle(context, 13, color: _grey)),
              const SizedBox(height: 12),
              wideButton(context, 'Demander un devis', () => askGeneralQuoteFromList(context, ref), icon: Icons.edit_note_rounded),
            ]),
          ),
        ),
      ],
    );
  }
}

class WideShowroom extends ConsumerWidget {
  const WideShowroom({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final all = ref.watch(showroomListingsProvider);
    final index = ref.watch(showroomCityProvider).clamp(0, showroomCities.length - 1);
    final city = showroomCities[index];
    final failed = all != null && ref.read(showroomListingsProvider.notifier).error;
    final list = [for (final x in all ?? const []) if (city.isEmpty || '${x['institution']}'.toLowerCase().contains(city)) x];
    final Widget content;
    if (all == null) {
      content = wideCard(child: Text('Chargement des créations…', style: wideStyle(context, 13.5, color: _grey)));
    } else if (failed) {
      content = wideCard(child: Text('Les créations ne peuvent pas être chargées pour le moment.', style: wideStyle(context, 13.5, color: _grey)));
    } else if (list.isEmpty) {
      content = wideCard(child: Text(city.isEmpty ? 'Aucune création publiée pour le moment.' : 'Aucune création de cet établissement pour le moment.', style: wideStyle(context, 13.5, color: _grey)));
    } else {
      content = TileGrid(minTile: 230, children: [
        for (final x in list)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: '${x['id'] ?? ''}'.isEmpty ? null : () => context.push('/marche/produit/${x['id']}'),
            child: wideCard(
              padding: EdgeInsets.zero,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                ClipRRect(borderRadius: const BorderRadius.vertical(top: Radius.circular(24)), child: AspectRatio(aspectRatio: 1.3, child: mImageUrl(x['image']).isEmpty ? const ColoredBox(color: Color(0xFFEDE9F6), child: Icon(Icons.image_outlined, color: _grey)) : gNetImage(mImageUrl(x['image']), fit: BoxFit.cover, errorBuilder: (_, _, _) => const ColoredBox(color: Color(0xFFEDE9F6))))),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${x['title']}', maxLines: 2, overflow: TextOverflow.ellipsis, style: wideStyle(context, 14, w: FontWeight.w700)),
                    Text(x['is_mine'] == true ? '${x['institution']} · Votre annonce' : '${x['institution']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: wideStyle(context, 12, color: const Color(0xFF5A3FE0))),
                    Text(mFcfa(((x['price'] as num?) ?? 0).toInt()), style: wideStyle(context, 13, w: FontWeight.w700)),
                  ]),
                ),
              ]),
            ),
          ),
      ]);
    }
    return WidePage(
      title: 'Showroom national',
      subtitle: 'Les créations des étudiants du réseau',
      children: [
        _chips(context, ['Tous', for (final c in showroomCities.skip(1)) c == 'ngaound' ? 'Ngaoundéré' : '${c[0].toUpperCase()}${c.substring(1)}'], index, (i) => ref.read(showroomCityProvider.notifier).set(i)),
        const SizedBox(height: 16),
        content,
        if (all != null && ref.read(showroomListingsProvider.notifier).hasMore)
          Center(child: TextButton(onPressed: () => ref.read(showroomListingsProvider.notifier).more(), child: const Text('Voir plus de créations'))),
      ],
    );
  }
}

class WideMySpace extends ConsumerWidget {
  const WideMySpace({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Widget card(Widget Function(double w) build) => wideCard(child: LayoutBuilder(builder: (context, c) => build(c.maxWidth)));
    final buying = card((w) => ClientSummary(width: w));
    final work = card((w) => CompanySummary(width: w, height: 440));
    final more = card((w) => ShortcutsPanel(width: w));
    final width = MediaQuery.of(context).size.width;
    return WidePage(
      title: 'Mon espace',
      children: [
        if (width >= 1200)
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: buying), const SizedBox(width: 18), Expanded(child: work), const SizedBox(width: 18), SizedBox(width: 300, child: more)])
        else
          _split(context, Column(children: [buying, const SizedBox(height: 18), work]), more),
      ],
    );
  }
}

class WideLives extends ConsumerWidget {
  const WideLives({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => WidePage(
        title: 'Lives',
        actions: [wideButton(context, 'Notifications', () => gOpen(context, '254'), icon: Icons.notifications_none_rounded, dark: false)],
        children: [
          _split(
            context,
            wideCard(padding: const EdgeInsets.only(top: 18), child: SizedBox(height: _tall(context), child: const LivesHome())),
            _links(context, 'Autour des directs', [
              (Icons.event_outlined, 'Ateliers en direct', () => gOpen(context, '223')),
              (Icons.play_circle_outline, 'Reels', () => gOpen(context, '245')),
              (Icons.replay_rounded, 'Replays', () => context.push('/replays')),
              (Icons.videocam_outlined, 'Programmer un live', () => gOpen(context, '224')),
            ]),
          ),
        ],
      );
}

class WideWorkshops extends ConsumerWidget {
  const WideWorkshops({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => WidePage(
        title: 'Ateliers en direct',
        subtitle: 'Touchez un atelier pour l’ouvrir. La cloche active un rappel : vous êtes prévenu une demi-heure avant le début.',
        children: [
          _chips(context, const ['Aujourd’hui', 'Cette semaine', 'Mes rappels'], ref.watch(livesScopeProvider), (i) => ref.read(livesScopeProvider.notifier).set(i)),
          const SizedBox(height: 16),
          _split(
            context,
            wideCard(child: LayoutBuilder(builder: (context, c) => LivesAgendaPanel(width: c.maxWidth, height: _tall(context, 320)))),
            _links(context, 'Aller plus loin', [
              (Icons.live_tv_outlined, 'Directs en cours', () => gOpen(context, '246')),
              (Icons.videocam_outlined, 'Programmer un live', () => gOpen(context, '224')),
              (Icons.replay_rounded, 'Replays', () => context.push('/replays')),
            ]),
          ),
        ],
      );
}

class WideDiscover extends ConsumerStatefulWidget {
  const WideDiscover({super.key});

  @override
  ConsumerState<WideDiscover> createState() => _WideDiscoverState();
}

class _WideDiscoverState extends ConsumerState<WideDiscover> {
  String _q = '';

  @override
  Widget build(BuildContext context) => WidePage(
        title: 'Découvrir',
        children: [
          wideSearch(context, 'Rechercher un produit', onChanged: (v) => setState(() => _q = v.trim().toLowerCase())),
          const SizedBox(height: 18),
          Text('Produits', style: wideStyle(context, 17, w: FontWeight.w800)),
          const SizedBox(height: 10),
          wideCard(child: LayoutBuilder(builder: (context, c) => ProductCards(width: c.maxWidth, rows: 2, filter: (p) => _q.isEmpty || p.title.toLowerCase().contains(_q), emptyText: _q.isEmpty ? 'Aucun produit publié pour le moment.' : 'Aucun produit ne correspond.'))),
          const SizedBox(height: 22),
          Text('Membres', style: wideStyle(context, 17, w: FontWeight.w800)),
          const SizedBox(height: 10),
          const TalentGrid(),
        ],
      );
}

/// Page éditoriale publiée par l'administrateur sous ce titre : affichée à la place du contenu, comme sur téléphone.
bool _hasCmsPage(WidgetRef ref, String title) => (ref.watch(cmsPagesProvider) ?? const []).any((r) => '${r['kind']}' == 'page' && r['active'] == true && '${r['title']}'.trim().toLowerCase() == title.toLowerCase());

class WideTrust extends ConsumerWidget {
  const WideTrust({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hero = Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(28), color: const Color(0xFF16345C)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Achetez en confiance', style: wideStyle(context, 22, w: FontWeight.w800, color: Colors.white)),
        const SizedBox(height: 8),
        Text('Conseils pour éviter les arnaques et protéger votre compte.', style: wideStyle(context, 13.5, color: Colors.white)),
        const SizedBox(height: 16),
        for (final (label, id) in const [('Payez uniquement dans l’application', 'paiement'), ('Vérifiez le badge du vendeur', 'annonce'), ('Signalez toute demande suspecte', 'signaler')])
          TextButton.icon(onPressed: () => showTrustGuide(context, id), icon: const Icon(Icons.check_rounded, color: Colors.white), label: Text(label, style: wideStyle(context, 13.5, w: FontWeight.w600, color: Colors.white))),
      ]),
    );
    final guides = _links(context, 'Guides', [
      (Icons.account_balance_wallet_outlined, 'Payer en sécurité par Mobile Money', () => showTrustGuide(context, 'paiement')),
      (Icons.verified_user_outlined, 'Reconnaître une annonce suspecte', () => showTrustGuide(context, 'annonce')),
      (Icons.lock_outline_rounded, 'Protéger mon compte', () => showTrustGuide(context, 'compte')),
      (Icons.flag_outlined, 'Signaler un problème', () => showTrustGuide(context, 'signaler')),
    ]);
    if (_hasCmsPage(ref, 'Centre de confiance')) {
      return WidePage(title: 'Centre de confiance', children: [wideCard(child: SizedBox(height: _tall(context, 200), child: LayoutBuilder(builder: (context, c) => CmsPageOverlay(title: 'Centre de confiance', width: c.maxWidth, height: c.maxHeight))))]);
    }
    return WidePage(title: 'Centre de confiance', children: [_split(context, hero, guides, sideWidth: 460)]);
  }
}

class WideGuide extends ConsumerWidget {
  const WideGuide({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (_hasCmsPage(ref, 'Guide d’utilisation')) {
      return WidePage(title: 'Guide d’utilisation', children: [wideCard(child: SizedBox(height: _tall(context, 200), child: LayoutBuilder(builder: (context, c) => CmsPageOverlay(title: 'Guide d’utilisation', width: c.maxWidth, height: c.maxHeight))))]);
    }
    return WidePage(
        title: 'Guide d’utilisation',
        children: [
          TextField(
            key: const ValueKey('aide-recherche'),
            onChanged: ref.read(helpQueryProvider.notifier).set,
            onSubmitted: ref.read(helpQueryProvider.notifier).set,
            decoration: InputDecoration(hintText: 'Rechercher dans le guide', prefixIcon: const Icon(Icons.search_rounded), filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(28))),
          ),
          const HelpSearchResults(),
          const SizedBox(height: 16),
          _split(
            context,
            wideCard(padding: const EdgeInsets.symmetric(vertical: 16), child: const SizedBox(height: 360, child: GuideBrowser())),
            wideCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text('Besoin d’un coup de main ?', style: wideStyle(context, 16, w: FontWeight.w800)),
                const SizedBox(height: 6),
                Text('Visite guidée de l’application.', style: wideStyle(context, 13, color: _grey)),
                const SizedBox(height: 12),
                wideButton(context, 'Lancer la visite', () => startGuidedTour(context)),
              ]),
            ),
          ),
        ],
      );
  }
}

// ------------------------------------------------------------------ volets de droite

/// Écrans qui gardent leur composition et reçoivent un volet à droite sur ordinateur.
bool registerAsides() {
  for (final id in const ['230', '232', 'A1', 'A3']) {
    GScreen.asides[id] = (_) => const KelaAside();
  }
  for (final id in const ['222', 'L1', '245', '252']) {
    GScreen.asides[id] = (_) => const ReelsAside();
  }
  GScreen.asides['41'] = (_) => const CartAside();
  return true;
}

/// Écran 41 : récapitulatif du panier à côté de l'adresse.
class CartAside extends ConsumerWidget {
  const CartAside({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lines = ref.watch(cartProvider);
    final t = ref.watch(totalsProvider);
    Widget row(String a, String b, {bool strong = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(children: [
            Expanded(child: Text(a, maxLines: 2, overflow: TextOverflow.ellipsis, style: wideStyle(context, strong ? 15 : 13, w: strong ? FontWeight.w800 : FontWeight.w500))),
            const SizedBox(width: 8),
            Text(b, style: wideStyle(context, strong ? 15 : 13, w: FontWeight.w700)),
          ]),
        );
    return wideCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        Text('Votre commande', style: wideStyle(context, 16, w: FontWeight.w800)),
        const SizedBox(height: 8),
        if (lines.isEmpty) Text('Votre panier est vide.', style: wideStyle(context, 13, color: _grey)),
        for (final l in lines) row('${l.qty} × ${l.title}', fcfa(l.price * l.qty)),
        const Divider(),
        row('Sous-total', fcfa(t.subtotal)),
        row('Livraison', t.feePending ? 'Selon l’adresse' : (t.fee == 0 ? 'Gratuit' : fcfa(t.fee))),
        row('Total', fcfa(t.total), strong: true),
        const SizedBox(height: 8),
        TextButton(onPressed: () => gOpen(context, '06'), child: const Text('Modifier le panier')),
      ]),
    );
  }
}

/// Écrans de Kéla : les autres actions à côté de l'assistante.
class KelaAside extends ConsumerWidget {
  const KelaAside({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => _links(context, 'Avec Kéla', [
        (Icons.chat_bubble_outline, 'Écrire à Kéla', () => gOpen(context, '232')),
        (Icons.mic_none_rounded, 'Parler à Kéla', () => gOpen(context, '230')),
        (Icons.add_task_rounded, 'Déposer un besoin', () => gOpen(context, '191')),
        (Icons.timeline_rounded, 'Suivre ma mission', () => gOpen(context, '201')),
        (Icons.person_search_outlined, 'Voir les talents', () => gOpen(context, '70')),
      ]);
}

/// Reels : la vidéo reste verticale ; la navigation du réseau social est à côté.
class ReelsAside extends ConsumerWidget {
  const ReelsAside({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => _links(context, 'Réseau social', [
        (Icons.groups_outlined, 'Fil d’actualité', () => gOpen(context, '244')),
        (Icons.live_tv_outlined, 'Directs', () => gOpen(context, '246')),
        (Icons.replay_rounded, 'Replays', () => context.push('/replays')),
        (Icons.add_circle_outline, 'Publier', () => gOpen(context, '249')),
      ]);
}

// ------------------------------------------------------------------ derniers écrans : le même bloc de données que sur téléphone, à la largeur de l'écran

/// Carte haute qui donne à un bloc du téléphone (défilant) la largeur et la hauteur de la page.
Widget _block(BuildContext context, Widget Function(double width, double height) build, {double less = 200}) => wideCard(
      child: SizedBox(height: _tall(context, less), child: LayoutBuilder(builder: (context, c) => build(c.maxWidth, c.maxHeight))),
    );

Widget _narrow(Widget child, [double max = 820]) => Align(alignment: Alignment.topCenter, child: ConstrainedBox(constraints: BoxConstraints(maxWidth: max), child: child));

Widget _hero(BuildContext context, String title, String subtitle) => Container(
      width: double.infinity,
      padding: const EdgeInsets.all(26),
      margin: const EdgeInsets.only(bottom: 18),
      decoration: BoxDecoration(color: const Color(0xFF1B3459), borderRadius: BorderRadius.circular(24)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: wideStyle(context, 22, w: FontWeight.w800, color: Colors.white)),
        if (subtitle.isNotEmpty) Text(subtitle, style: wideStyle(context, 13.5, color: const Color(0xFFE3ECF7))),
      ]),
    );

/// Écran 24 : vitrine d'un vendeur.
class WideSellerShop extends StatelessWidget {
  const WideSellerShop({super.key});

  @override
  Widget build(BuildContext context) => WidePage(title: 'Vitrine du vendeur', children: [
        _split(
          context,
          _block(context, (w, h) => SellerProfileBlock(width: w)),
          _links(context, 'Aller plus loin', [
            (Icons.storefront_outlined, 'Explorer les produits', () => gOpen(context, '22')),
            (Icons.chat_bubble_outline_rounded, 'Messages', () => gOpen(context, '52')),
          ]),
        ),
      ]);
}

/// Écran 93 : propositions reçues par une organisation.
class WideProposals extends StatelessWidget {
  const WideProposals({super.key});

  @override
  Widget build(BuildContext context) => WidePage(title: 'Propositions reçues', children: [_narrow(_block(context, (w, h) => ProposalsPanel(width: w, height: h)), 1000)]);
}

/// Écran 96 : hackathons et défis, sur toute la largeur.
class WideDefis extends ConsumerWidget {
  const WideDefis({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => WidePage(
        title: 'Hackathons et défis',
        actions: [if (peutOrganiser(ref)) wideButton(context, 'Créer un hackathon ou un défi', () => GoRouter.of(context).push('/concours/publier'), icon: Icons.add_rounded)],
        children: [_narrow(SizedBox(height: _tall(context, 200), child: LayoutBuilder(builder: (context, c) => DefisPanel(width: c.maxWidth, height: c.maxHeight, actions: false))), 1000)],
      );
}

/// Écran 97 : recrutement.
class WideRecruit extends StatelessWidget {
  const WideRecruit({super.key});

  @override
  Widget build(BuildContext context) => WidePage(
        title: 'Recrutement',
        actions: [
          wideButton(context, 'Mes offres et candidatures', () => GoRouter.of(context).push('/opportunites/mes'), dark: false),
          wideButton(context, 'Publier une offre', () => openOfferForm(context), icon: Icons.add_rounded),
        ],
        // la liste est posée sur le fond de la page, sans cadre
        children: [_narrow(SizedBox(height: _tall(context, 200), child: LayoutBuilder(builder: (context, c) => RecruitPanel(width: c.maxWidth, height: c.maxHeight, actions: false))), 1000)],
      );
}

/// Écran 106 : créations en matériaux récupérés.
class WideRecycled extends StatelessWidget {
  const WideRecycled({super.key});

  @override
  Widget build(BuildContext context) => WidePage(title: 'Économie circulaire', children: [
        _hero(context, 'Seconde vie, premier choix', 'Des créations à partir de matériaux récupérés'),
        _block(
          context,
          (w, h) => ProductCards(width: w, height: h, rows: 3, recycled: true, emptyText: 'Aucune création en matériaux récupérés pour le moment.\nLes annonces déclarées en matériaux récupérés apparaîtront ici.'),
          less: 320,
        ),
        const SizedBox(height: 14),
        Center(child: TextButton(onPressed: () => gOpen(context, '107'), child: const Text('Chaque achat évite des déchets : retrouvez l’impact dans « Mon impact ».', textAlign: TextAlign.center))),
      ]);
}

/// Écran 152 : offres classées selon le profil.
class WideRecommended extends StatelessWidget {
  const WideRecommended({super.key});

  @override
  Widget build(BuildContext context) => WidePage(title: 'Offres pour vous', children: [_narrow(_block(context, (w, h) => RecommendedOpportunities(width: w, height: h)), 900)]);
}

/// Écran 161 : fiche d'un hackathon.
class WideContest extends ConsumerWidget {
  const WideContest({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ev = ref.watch(currentEventProvider);
    final regs = ref.watch(registrationsProvider);
    final known = ev.id.isNotEmpty;
    Widget stat(String value, String label) => wideCard(
          child: Column(children: [
            Text(value, style: wideStyle(context, 22, w: FontWeight.w800)),
            Text(label, style: wideStyle(context, 12, color: _grey)),
          ]),
        );
    void register() {
      final id = ref.read(currentEventProvider).id;
      if (ref.read(registrationsProvider).containsKey(id) || ref.read(myContestTeamsProvider).containsKey(id)) {
        gToast(context, 'Votre équipe est déjà inscrite.');
        gOpen(context, '164');
      } else {
        gOpen(context, '162');
      }
    }

    return WidePage(
      title: 'Hackathon',
      actions: [
        wideButton(context, 'Partager', () => shareEventLink(ref, context), icon: Icons.share_outlined, dark: false),
        wideButton(context, 'S’inscrire', register, icon: Icons.how_to_reg_outlined),
      ],
      children: [
        if (known) _hero(context, ev.title, '${ev.dates} · ${ev.city}'),
        _split(
          context,
          _block(context, (w, h) => ContestInfoPanel(width: w), less: 330),
          Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            stat(known ? '${ev.hours} h' : '—', 'Durée'),
            const SizedBox(height: 12),
            stat(known ? prizeShort(ev.prize).replaceAll(' FCFA', '') : '—', 'FCFA de prix'),
            const SizedBox(height: 12),
            stat(placesKnown() && known ? '${placesLeft(ev, regs)}' : '—', 'Places'),
          ]),
          sideWidth: 280,
        ),
      ],
    );
  }
}

/// Écran 204 : accompagnement des projets.
class WideStartup extends StatelessWidget {
  const WideStartup({super.key});

  @override
  Widget build(BuildContext context) => WidePage(title: 'Coup de pouce startup', children: [_narrow(_block(context, (w, h) => StartupSupport(width: w, height: h)), 900)]);
}

/// Écran 286 : annonces en attente et équipe d'un département.
class WideSubmissions extends ConsumerWidget {
  const WideSubmissions({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => WidePage(
        title: 'Soumissions et équipe',
        actions: [
          wideButton(context, 'Fiches du département', () => gOpen(context, '287'), icon: Icons.folder_outlined, dark: false),
          wideButton(context, 'Inviter un membre', () => inviteMemberDialog(context, ref), icon: Icons.person_add_alt_1_outlined),
        ],
        children: [_narrow(_block(context, (w, h) => listingsListing(width: w, height: h, onlyPending: true)), 1000)],
      );
}

/// Écran 222 sans direct choisi : les directs en cours.
class WideLiveNow extends StatelessWidget {
  const WideLiveNow({super.key});

  @override
  Widget build(BuildContext context) => WidePage(title: 'Ateliers en direct', children: [
        _split(context, _block(context, (w, h) => LiveRoom(width: w, height: h)), const ReelsAside()),
      ]);
}

/// Écran L1 sans direct ouvert : préparation d'un direct.
class WideGoLive extends StatelessWidget {
  const WideGoLive({super.key});

  @override
  Widget build(BuildContext context) => WidePage(title: 'Aller en direct', children: [
        _split(context, _narrow(_block(context, (w, h) => const LiveCreateForm()), 680), const ReelsAside()),
      ]);
}

/// Écran V1 : vitrine des directs.
class WideVitrine extends StatelessWidget {
  const WideVitrine({super.key});

  @override
  Widget build(BuildContext context) => WidePage(
        title: 'Vitrine',
        actions: [wideButton(context, 'Voir tout', () => gOpen(context, '223'), dark: false)],
        children: [_split(context, _block(context, (w, h) => LiveRoom(width: w, height: h)), const ReelsAside())],
      );
}

/// Écrans P1 et P2 : profil social, centré à une largeur de lecture.
class WideSocialProfile extends StatelessWidget {
  const WideSocialProfile({super.key, required this.userId});
  final String userId;

  @override
  Widget build(BuildContext context) => Material(
        color: const Color(0xFFF6F3F6),
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 820), child: SocialProfilePanel(userId: userId)),
            ),
          ),
        ),
      );
}
