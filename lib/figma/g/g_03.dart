// GÉNÉRÉ par tool/figma_export/convert.py — écran 03 (nœud Figma 3:3). Ne pas éditer à la main.
// ignore_for_file: camel_case_types, prefer_is_empty, prefer_interpolation_to_compose_strings, unnecessary_string_interpolations, unused_import, prefer_const_constructors, prefer_const_literals_to_create_immutables
import '../live/desktop_pages.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../gen.dart';
import 'package:go_router/go_router.dart' show GoRouter, GoRouterState;
import '../../core/router/paths.dart' show screenPath;
import '../nav.dart';
import '../live/notifs.dart' show NotifBadge;
import '../live/store.dart';
import '../live/home_live.dart';
import '../live/marche/marche_data.dart' show MarcheFilters, marcheFiltersProvider;
import '../live/l06.dart';
import '../live/l09.dart';
import '../live/lfav.dart';
import '../live/auth.dart';
import '../live/company_home.dart';
import '../live/seller.dart';
import '../live/review.dart';
import '../live/audit.dart';
import '../live/admin.dart';
import '../live/talents.dart';
import '../live/hackathons.dart';
import '../live/ops.dart';
import '../live/missions.dart';
import '../live/docs.dart';
import '../live/kela.dart';
import '../live/chat.dart';
import '../live/share.dart';
import '../live/inert_actions.dart';
import '../live/pay.dart';
import '../live/home_hero.dart';
import '../live/tour.dart';
import '../../data/repositories/repositories.dart' show cartProvider;
import '../live/staff_portal.dart' show openConsoleOnWide;
import '../live/responsive.dart' show OrgShellScope;
import 'g_187.dart' show G_187;

class G_03 extends ConsumerWidget {
  const G_03({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Une entreprise a son propre accueil : forfait, vérification et chiffres clés (besoins, propositions, offres, candidatures).
    final me = ref.watch(authProvider.select((a) => a.current));
    // « Accueil Boutik-École » (depuis l'accueil entreprise) : la page d'accueil commune à tous les profils.
    var vue = '';
    try {
      vue = GoRouterState.of(context).uri.queryParameters['vue'] ?? '';
    } catch (_) {}
    if (!demoContent && vue != 'standard') openConsoleOnWide(context, me);
    // tablette et ordinateur : l'accueil de l'organisation est son tableau de bord
    if (!demoContent && me != null && me.role == 2 && me.staff.isEmpty && vue != 'standard') return OrgShellScope.of(context) ? const G_187() : const CompanyHomeScreen();
    if (wideLayout(context)) return const WideHome();
    // connecté : la page s'allonge pour recevoir la liste réelle des talents ; le menu reste au bas de la page
    final dr = demoContent ? 0.0 : 285.0; // bloc « Recommandé pour vous » inséré entre les produits et les talents
    final dy = demoContent ? 0.0 : 191.0 + dr;
    return GScreen(w: 390, h: demoContent ? 939 : 1130 + dr, radius: 43.333, bg: LinearGradient(begin: Alignment(0, -1), end: Alignment(0, 1), colors: [Color(0xFFF4EFE6), Color(0xFFEEE8F3), Color(0xFFF7E6D6)], stops: [0, 0.5, 1]), children: [
      gP(200, 139.08, 300, 300, gBox(color: Color(0x8CCDB2F2), layerBlur: 120, oval: true), fx: 'halo'),
      gP(-110, 666.36, 300, 300, gBox(color: Color(0x80FFC38A), layerBlur: 120, oval: true), fx: 'halo'),
      gP(37.014, 20.792, 29, 18, gText('9:41', 14.444, Color(0xFF1B2430), weight: 600)),
      gP(285.722, 28.792, 9, 11, gImg('assets/figma/v/fea2de318bc933.svg')),
      gP(290.722, 25.792, 9, 14, gImg('assets/figma/v/78097c7c9d5492.svg')),
      gP(295.722, 22.792, 9, 17, gImg('assets/figma/v/ae1f2a46acea51.svg')),
      gP(300.722, 19.792, 9, 20, gImg('assets/figma/v/cc5b94f8741a79.svg')),
      gP(311.722, 21.733, 20, 12.259, gImg('assets/figma/v/5829a0465bd880.svg')),
      gP(317.122, 29.592, 9.2, 9.2, gImg('assets/figma/v/7834792aa6eeb1.svg')),
      gP(336.222, 21.292, 28, 17, gImg('assets/figma/v/b744a041c9b26f.svg')),
      gP(338.222, 23.292, 22, 13, gImg('assets/figma/v/0a1ead9f468035.svg')),
      gP(359.722, 24.792, 8, 10, gImg('assets/figma/v/c55261ef5c9f82.svg')),
      gP(15.347, 62.292, 45.139, 39.722, gBox(image: 'assets/figma/img/2e8548b8fa2eb7935169a49b6595e1aa760c7c62.png', fit: BoxFit.contain)),
      gP(258.646, 69.965, 20.764, 20.764, const SizedBox.expand(), tap: () => gTab(context, '19'), show: demoContent),
      gP(258.241, 69.561, 19.843, 19.843, gImg('assets/figma/v/24c238585949ab.svg'), show: demoContent),
      gP(270.094, 81.413, 9.72, 9.72, gImg('assets/figma/v/e06720259342ce.svg'), show: demoContent),
      gP(303.38, 68.696, 21.573, 18.977, gImg('assets/figma/v/a20eafbb9e4256.svg'), show: demoContent),
      gP(309.696, 85.134, 8.942, 6.87, gImg('assets/figma/v/a629a5aabb9ce8.svg'), show: demoContent),
      gP(318, 62, 22, 18, const NotifBadge(), show: demoContent),
      if (demoContent) gP(346.667, 63.194, 34.306, 34.306, gBox(image: 'assets/figma/img/d902a4aabb7fd7d1d301a3bebd0f8ff54ecefb47.png', fit: BoxFit.cover, radii: [17.153, 17.153, 17.153, 17.153])),
      gP(18.056, 115.097, 117, 28, gText('Bienvenue', 22.569, Color(0xFF111015), weight: 800)),
      gP(18.056, 146.778, 165, 17, gText('Explorez le talent étudiant', 13.542, Color(0xFF4A4854))),
      gP(18.056, 181.458, 362.917, 41.528, gBox(color: Color(0xFFEFF1F4), radii: [20.764, 20.764, 20.764, 20.764])),
      gP(32.5, 193.194, 16.25, 16.25, const SizedBox.expand(), tap: () => gTab(context, '19')),
      gP(31.531, 192.226, 16.833, 16.833, gImg('assets/figma/v/77841836149ddf.svg')),
      gP(40.807, 201.502, 8.911, 8.911, gImg('assets/figma/v/38a886aa441c16.svg')),
      gP(60.486, 193.819, 214, 15, gText('Rechercher un produit, service, talent…', 11.736, Color(0xFF57545F))),
      gP(355.854, 192.903, 10.74, 6, gImg('assets/figma/v/38fea02714a4a8.svg')),
      gP(348.406, 192.903, 10.74, 6, gImg('assets/figma/v/38fea02714a4a8.svg')),
      gP(354.5, 198.319, 12.094, 6, gImg('assets/figma/v/ffb42b3e404662.svg')),
      gP(348.406, 198.319, 9.385, 6, gImg('assets/figma/v/ccd9d31aef5caa.svg')),
      gP(357.208, 203.736, 9.385, 6, gImg('assets/figma/v/ccd9d31aef5caa.svg')),
      gP(348.406, 203.736, 12.094, 6, gImg('assets/figma/v/ffb42b3e404662.svg')),
      gP(355.854, 191.549, 6, 8.708, gImg('assets/figma/v/f692fed553b538.svg')),
      gP(351.792, 196.965, 6, 8.708, gImg('assets/figma/v/f692fed553b538.svg')),
      gP(357.208, 202.382, 6, 8.708, gImg('assets/figma/v/f692fed553b538.svg')),
      gP(18.056, 238.333, 57.778, 46.944, gBox(color: Color(0xFF111015), shadows: [BoxShadow(color: Color(0x33122640), offset: Offset(0, 4), blurRadius: 10, spreadRadius: 0)], radii: [16.25, 16.25, 16.25, 16.25])),
      gP(36.497, 251.358, 11.793, 11.793, gImg('assets/figma/v/1489be1582fc30.svg')),
      gP(45.6, 251.358, 11.793, 11.793, gImg('assets/figma/v/1489be1582fc30.svg')),
      gP(45.6, 260.461, 11.793, 11.793, gImg('assets/figma/v/1489be1582fc30.svg')),
      gP(36.497, 260.461, 11.793, 11.793, gImg('assets/figma/v/1489be1582fc30.svg')),
      gP(35.444, 287.806, 23, 13, gText('Tous', 10.382, Color(0xFF111015), weight: 600, align: TextAlign.center)),
      gP(94.792, 238.333, 57.778, 46.944, gBox(color: Color(0xFFFFFFFF), border: Color(0xFFECE8F2), bw: 1, radii: [16.25, 16.25, 16.25, 16.25])),
      gP(113.233, 250.53, 20.896, 22.551, gImg('assets/figma/v/c8ddc691e4386f.svg')),
      gP(113.233, 253.84, 20.896, 6, gImg('assets/figma/v/75af8226f6be26.svg')),
      gP(117.37, 257.15, 12.62, 9.31, gImg('assets/figma/v/0fb8e801ac974d.svg')),
      gP(102.681, 287.806, 42, 13, gText('Produits', 10.382, Color(0xFF111015), weight: 500, align: TextAlign.center)),
      gP(171.528, 238.333, 57.778, 46.944, gBox(color: Color(0xFFFFFFFF), border: Color(0xFFECE8F2), bw: 1, radii: [16.25, 16.25, 16.25, 16.25])),
      gP(189.141, 254.668, 22.551, 17.586, gImg('assets/figma/v/dc1180b6112b2f.svg')),
      gP(194.106, 251.358, 12.62, 20.896, gImg('assets/figma/v/1a1eeaec24f790.svg')),
      gP(178.917, 287.806, 43, 13, gText('Services', 10.382, Color(0xFF111015), weight: 500, align: TextAlign.center)),
      gP(248.264, 238.333, 57.778, 46.944, gBox(color: Color(0xFFFFFFFF), border: Color(0xFFECE8F2), bw: 1, radii: [16.25, 16.25, 16.25, 16.25])),
      
      gP(270.015, 251.358, 14.275, 14.275, gImg('assets/figma/v/fa6123b26c6cdd.svg')),
      gP(267.532, 259.633, 19.241, 12.62, gImg('assets/figma/v/b5c59f8332fa97.svg')),
      gP(259.153, 287.806, 36, 13, gText('Talents', 10.382, Color(0xFF111015), weight: 500, align: TextAlign.center)),
      gP(324.097, 238.333, 57.778, 46.944, gBox(color: Color(0xFFFFFFFF), border: Color(0xFFECE8F2), bw: 1, radii: [16.25, 16.25, 16.25, 16.25])),
      gP(345.021, 250.53, 15.931, 15.931, gImg('assets/figma/v/23cbed4ccaa61f.svg')),
      gP(347.503, 263.771, 10.965, 6, gImg('assets/figma/v/c94e1e4a8135f4.svg')),
      gP(348.331, 267.081, 9.31, 6, gImg('assets/figma/v/188f8a4ee0e095.svg')),
      gP(334.986, 287.806, 36, 13, gText('Projets', 10.382, Color(0xFF111015), weight: 500, align: TextAlign.center)),
      gTap(336, 182, 44, 38, () async {
        final applied = await GoRouter.of(context).push<bool>(screenPath('23'));
        if (applied == true && context.mounted) gOpen(context, '20');
      }), // icône filtre : écran 23 « Filtres », puis les résultats filtrés (20)
      if (demoContent) gTap(298, 60, 36, 38, () async {
        if (await requireLogin(context, ref, 'voir vos notifications') && context.mounted) gOpen(context, '50');
      }), // cloche
      if (demoContent) gTap(344, 60, 40, 40, () => gOpen(context, '10')), // avatar
      gTap(18.056, 238.333, 57.778, 62.0, () => gOpen(context, '04')), gTap(94.792, 238.333, 57.778, 62.0, () { if (!demoContent) ref.read(marcheFiltersProvider.notifier).set(const MarcheFilters()); gOpen(context, '22'); }), gTap(171.528, 238.333, 57.778, 62.0, () => demoContent ? gOpen(context, '22b') : GoRouter.of(context).push('/marche/services')), gTap(248.264, 238.333, 57.778, 62.0, () => gOpen(context, '70')), gTap(324.097, 238.333, 57.778, 62.0, () => gOpen(context, '78')),
      gP(14.444, 322.292, 372.847, 185.069, heroSlot((s, _) => gBox(image: s.image, fit: BoxFit.cover, shadows: [BoxShadow(color: Color(0x24122640), offset: Offset(0, 6), blurRadius: 16, spreadRadius: 0)], radii: [18.056, 18.056, 18.056, 18.056]))),
      gP(37.917, 346.667, 54.167, 18.056, gBox(color: Color(0xFF111015), radii: [9.028, 9.028, 9.028, 9.028])),
      gP(47.5, 349.694, 35, 12, gText('À la une', 9.479, Color(0xFFFFFFFF), weight: 600, align: TextAlign.center)),
      gP(37.917, 373.722, 187, 47, heroSlot((s, _) => gText(s.title, 19.861, Color(0xFFFFFFFF), weight: 700, lh: 23.472))),
      gP(37.917, 425.153, 152, 29, heroSlot((s, _) => gText(s.sub, 11.285, Color(0xFFFFFFFF), lh: 14.444))),
      gP(37.917, 463.125, 30.694, 30.694, gBox(color: Color(0xFFFFFFFF), radii: [15.347, 15.347, 15.347, 15.347])),
      gP(45.788, 475.472, 14.953, 6, gImg('assets/figma/v/5e22db51bd766d.svg')),
      gP(50.264, 470.996, 10.476, 14.953, gImg('assets/figma/v/654dcf2191c5fb.svg')),
      gP(340.347, 486.597, 5.417, 5.417, heroSlot((_, i) => gBox(color: Color(i == 0 ? 0xF2FFFFFF : 0x8CFFFFFF), radii: [2.708, 2.708, 2.708, 2.708]))),
      gP(350.278, 486.597, 5.417, 5.417, heroSlot((_, i) => gBox(color: Color(i == 1 ? 0xF2FFFFFF : 0x8CFFFFFF), radii: [2.708, 2.708, 2.708, 2.708]))),
      gP(360.208, 486.597, 5.417, 5.417, heroSlot((_, i) => gBox(color: Color(i == 2 ? 0xF2FFFFFF : 0x8CFFFFFF), radii: [2.708, 2.708, 2.708, 2.708]))),
            heroSwipe(14.444, 322.292, 372.847, 185.069), gTap(37.917, 463.125, 30.694, 30.694, () { if (demoContent) return HomeHero.next(); gOpen(context, HomeHero.destination); }),      gP(17.153, 529.056, 134, 18, gText('Produits en vedette', 13.993, Color(0xFF111015), weight: 700)),
      gP(308.986, 531.958, 44, 14, gText('Voir tout', 10.833, Color(0xFF5A3FE0), weight: 500, align: TextAlign.right)),
      gP(369.133, 535.958, 12.846, 6, gImg('assets/figma/v/92b236aeae97cb.svg')),
      gP(372.556, 532.535, 9.423, 12.846, gImg('assets/figma/v/337e7bc848e314.svg')),
      gP(14.444, 558.819, 177.847, 229.111, const SizedBox.expand(), tap: () => gOpen(context, '05'), show: demoContent),
      gP(14.444, 558.819, 177.847, 163, gBox(image: 'assets/figma/img/9803b1792923bb371cffd2d64272ebebf74ea2d4.png', fit: BoxFit.cover, radii: [22, 22, 22, 22]), show: demoContent),
      gP(161.597, 567.847, 21.667, 21.667, gBox(color: Color(0xFFFFFFFF), radii: [10.833, 10.833, 10.833, 10.833]), show: demoContent),
      gP(164.541, 571.28, 15.78, 14.802, gImg('assets/figma/v/d9c8f50f0367c0.svg'), show: demoContent),
      gP(158.562, 564.812, 27.736, 27.736, GHeartLive(title: 'Lampe en bois recyclé'), show: demoContent),
      gP(21.667, 731.278, 122, 14, gText(gm('Lampe en bois recyclé', ''), 11.285, Color(0xFF111015), weight: 700), show: demoContent),
      gP(21.667, 749.833, 66, 13, gText(demoContent ? '25 000 FCFA' : '', 10.382, Color(0xFF111015), weight: 600), show: demoContent),
      gP(21.667, 768.389, 98, 12, gText(gm('Ngoné M. – Génie civil', ''), 9.479, Color(0xFF57545F)), show: demoContent),
      gP(204.931, 558.819, 177.847, 163, gBox(image: 'assets/figma/img/84a49a20614dc5f12ab62f18400caa2290c40ec0.png', fit: BoxFit.cover, radii: [22, 22, 22, 22]), show: demoContent),
      gP(352.083, 567.847, 21.667, 21.667, gBox(color: Color(0xFFFFFFFF), radii: [10.833, 10.833, 10.833, 10.833]), show: demoContent),
      gP(355.027, 571.28, 15.78, 14.802, gImg('assets/figma/v/d9c8f50f0367c0.svg'), show: demoContent),
      gP(349.049, 564.812, 27.736, 27.736, GHeartLive(title: 'Drone éducatif'), show: demoContent),
      gP(212.153, 731.278, 83, 14, gText(gm('Drone éducatif', ''), 11.285, Color(0xFF111015), weight: 700), show: demoContent),
      gP(212.153, 749.833, 71, 13, gText(demoContent ? '150 000 FCFA' : '', 10.382, Color(0xFF111015), weight: 600), show: demoContent),
      gP(212.153, 768.389, 136, 12, gText(gm('Team Innov’ – Génie électrique', ''), 9.479, Color(0xFF57545F)), show: demoContent),
      gP(17.153, 803.306 + dr, 128, 18, gText('Talents à découvrir', 13.993, Color(0xFF111015), weight: 700)),
      gP(308.986, 806.208 + dr, 44, 14, gText('Voir tout', 10.833, Color(0xFF57545F), weight: 500, align: TextAlign.right)),
      gP(369.133, 810.208 + dr, 12.846, 6, gImg('assets/figma/v/92b236aeae97cb.svg')),
      gP(372.556, 806.785 + dr, 9.423, 12.846, gImg('assets/figma/v/337e7bc848e314.svg')),
      gP(14.444, 896.972 + dy, 368.333, 27.083, gBox(image: 'assets/figma/img/e48f8827338ec470670d1109125a15b7d0f21476.png', fit: BoxFit.cover), show: demoContent),
      gP(133.611, 988.153 + dy, 130.903, 4.514, gBox(color: Color(0xFF111015), radii: [2.708, 2.708, 2.708, 2.708])),
      gP(22, 851 + dy, 346, 64, gBox(color: Color(0x6BFFFFFF), border: Color(0xFFFFFFFF), bw: 1.5, shadows: [BoxShadow(color: Color(0x29403366), offset: Offset(0, 10), blurRadius: 24, spreadRadius: 0)], backBlur: 26, radii: [32, 32, 32, 32])),
      gP(47.5, 872.5 + dy, 21, 21, const SizedBox.expand(), tap: () => gTab(context, '19')),
      gP(47.125, 872.125 + dy, 20, 20, gImg('assets/figma/v/96285515fb0e14.svg')),
      gP(59.113, 884.113 + dy, 9.762, 9.762, gImg('assets/figma/v/524f40fa464a05.svg')),
      gP(113.5, 872.5 + dy, 21, 21, const SizedBox.expand(), tap: () => gTab(context, '52')),
      gP(112.25, 872.118 + dy, 22.632, 22.632, gImg('assets/figma/v/5610544a74c77c.svg')),
      gP(255.5, 872.5 + dy, 21, 21, const SizedBox.expand(), tap: () => gTab(context, '230')),
      gP(260.375, 871.25 + dy, 11.25, 16.5, gImg('assets/figma/v/3adad339ddf7e4.svg')),
      gP(256.875, 878.25 + dy, 18.25, 13, gImg('assets/figma/v/9c6e9349b8c3b4.svg')),
      gP(263, 885.25 + dy, 6, 9.5, gImg('assets/figma/v/c403dd00a5d407.svg')),
      gP(321.5, 872.5 + dy, 21, 21, const SizedBox.expand(), tap: () => gTab(context, '10')),
      gP(324.625, 872.125 + dy, 14.75, 14.75, gImg('assets/figma/v/c6a28fb600186c.svg')),
      gP(322, 880.875 + dy, 20, 13, gImg('assets/figma/v/de7faa24b27dad.svg')),
      gP(169, 857 + dy, 52, 52, gBox(gradient: RadialGradient(center: Alignment(0, 0), radius: 0.5, colors: [Color(0xFF2A2D36), Color(0xFF0E0F14)], stops: [0, 1]), border: Color(0xFFFF8A3D), bw: 2.5, shadows: [BoxShadow(color: Color(0x59FF8A3D), offset: Offset(-2, 2), blurRadius: 10, spreadRadius: 0), BoxShadow(color: Color(0x594F8CFF), offset: Offset(2, -1), blurRadius: 10, spreadRadius: 0)], oval: true)),
      gP(183.75, 870.852 + dy, 22.5, 23.398, gImg('assets/figma/v/af3cc156833fdf.svg')),
      
      
      if (demoContent) gTap(14, 559, 178, 229, () { ref.read(selectedProductProvider.notifier).select('Lampe en bois recyclé'); gOpen(context, '05'); }),
      
      gTap(24, 180, 308, 48, () => gOpen(context, '19')),
      if (demoContent) gTap(198, 559, 178, 229, () { ref.read(selectedProductProvider.notifier).select('Drone éducatif'); gOpen(context, '05'); }),
      if (demoContent || me == null || me.role == 2) gTap(10.1, 107.1, 133, 44, () { gOpen(context, '177'); }), // parcours 03 -> 177 : la bienvenue est celle des entreprises (et de la visite de présentation)
      gTap(303, 523, 56, 32, () { gOpen(context, '22'); }), // audit 01/11 : « Voir tout » n'avait aucun effet
      gTap(303, 797 + dr, 56, 32, () { gOpen(context, '70'); }), // audit 01/11 : « Voir tout » n'avait aucun effet
      if (!demoContent) gP(14.444, 558.819, 368.333, 229, const HomeProducts(width: 368.333, height: 229)),
      if (!demoContent) gP(17.153, 803.306, 200, 18, Consumer(builder: (context, ref, _) => gText(ref.watch(authProvider.select((a) => a.current != null)) ? 'Recommandé pour vous' : 'Offres populaires', 13.993, Color(0xFF111015), weight: 700))),
      if (!demoContent) gP(308.986, 806.208, 44, 14, gText('Voir tout', 10.833, Color(0xFF5A3FE0), weight: 500, align: TextAlign.right)),
      if (!demoContent) gP(14.444, 836, 368.333, 229, const HomeRecommendations(width: 368.333, height: 229)),
      if (!demoContent) gTap(303, 797, 56, 32, () { gOpen(context, ref.read(authProvider).current != null ? '22d' : '22'); }),
      if (!demoContent) gP(14.444, 836 + dr, 368.333, 270, const HomeTalents(width: 368.333, height: 270)),
      // repères de la visite guidée (éléments réels de l'accueil et du menu du bas), invisibles et sans effet sur les touches
      gP(18.056, 181.458, 362.917, 41.528, const TourAnchor(id: 'home.search', child: SizedBox.expand())),
      gP(14.444, 232, 372.847, 74, const TourAnchor(id: 'home.categories', child: SizedBox.expand())),
      gP(14.444, 322.292, 372.847, 185.069, const TourAnchor(id: 'home.hero', child: SizedBox.expand())),
      gP(35.5, 861.5 + dy, 44, 44, const TourAnchor(id: 'nav.discover', child: SizedBox.expand())),
      gP(101.5, 861.5 + dy, 44, 44, const TourAnchor(id: 'nav.messages', child: SizedBox.expand())),
      gP(243.5, 861.5 + dy, 44, 44, const TourAnchor(id: 'nav.kela', child: SizedBox.expand())),
      gP(309.5, 861.5 + dy, 44, 44, const TourAnchor(id: 'nav.profile', child: SizedBox.expand())),
    ]);
  }
}
