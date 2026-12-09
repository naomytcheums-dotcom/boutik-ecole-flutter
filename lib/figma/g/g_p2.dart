// GÉNÉRÉ par tool/figma_export/convert.py — écran P2 (nœud Figma 94:272). Ne pas éditer à la main.
// ignore_for_file: camel_case_types, prefer_is_empty, prefer_interpolation_to_compose_strings, unnecessary_string_interpolations, unused_import, prefer_const_constructors, prefer_const_literals_to_create_immutables
import '../live/desktop_pages.dart' show wideLayout;
import '../live/desktop_rest.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../gen.dart';
import '../nav.dart';
import '../live/social_profile.dart' show SocialProfilePanel;
import '../live/store.dart';
import '../live/l06.dart';
import '../live/l09.dart';
import '../live/lfav.dart';
import '../live/auth.dart';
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
import '../live/pay.dart';
import '../../data/repositories/repositories.dart' show cartProvider;

class G_P2 extends ConsumerWidget {
  const G_P2({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (wideLayout(context)) return WideSocialProfile(userId: gProfileUserId(context));
    // Connecté, la maquette de référence cède la place au vrai profil public (?user=<id>, sinon le sien) : abonnement et message réels.
    if (!demoContent) {
      return GScreen(w: 390, h: 844, radius: 46, bg: LinearGradient(begin: Alignment(0, -1), end: Alignment(0, 1), colors: [Color(0xFFF7F5FB), Color(0xFFEEE8F3), Color(0xFFF7E6D6)], stops: [0, 0.5, 1]), children: [
        gP(0, 0, 390, 844, SocialProfilePanel(userId: gProfileUserId(context))),
      ]);
    }
    return GScreen(w: 390, h: 844, radius: 46, bg: LinearGradient(begin: Alignment(0, -1), end: Alignment(0, 1), colors: [Color(0xFFFFE9BD), Color(0xFFFFF7E6), Color(0xFFFFFFFF)], stops: [0, 0.34, 0.55]), children: [
      gP(30, 14, 28, 18, gText('9:41', 14, Color(0xFF111015), weight: 600)),
      gP(281, 27, 9, 11, gImg('assets/figma/v/b121442ee3614d.svg')),
      gP(286, 24, 9, 14, gImg('assets/figma/v/c57de3594f8754.svg')),
      gP(291, 21, 9, 17, gImg('assets/figma/v/a1b9d0cbd609c8.svg')),
      gP(296, 18, 9, 20, gImg('assets/figma/v/5b8887c3459f31.svg')),
      gP(307, 19.941, 20, 12.259, gImg('assets/figma/v/560b90a7edf47b.svg')),
      gP(312.4, 27.8, 9.2, 9.2, gImg('assets/figma/v/415c542d2adf04.svg')),
      gP(331.5, 19.5, 28, 17, gImg('assets/figma/v/6a818f3296df50.svg')),
      gP(333.5, 21.5, 22, 13, gImg('assets/figma/v/270d9e714b8cbf.svg')),
      gP(140, 10, 110, 30, gBox(color: Color(0xFF000000), radii: [15, 15, 15, 15])),
      gP(22, 128, 138, 276, gBox(image: 'assets/figma/img/4b7b6cea2f4622846841cd8342842e81fa1ed891.png', fit: BoxFit.cover, radii: [30, 30, 30, 30])),
      gP(28, 139, 52, 21, gBox(color: Color(0x8C000000), radii: [10.5, 10.5, 10.5, 10.5])),
      gP(36, 142, 36, 15, gText(gm('15 min', ''), 12, Color(0xFFFFFFFF), weight: 600)),
      gP(170, 128, 138, 276, gBox(image: 'assets/figma/img/4ca68f79023605aecb4f83724629d508e921e885.png', fit: BoxFit.cover, radii: [30, 30, 30, 30])),
      gP(176, 139, 55, 21, gBox(color: Color(0x8C000000), radii: [10.5, 10.5, 10.5, 10.5])),
      gP(184, 142, 39, 15, gText(gm('20 min', ''), 12, Color(0xFFFFFFFF), weight: 600)),
      gP(318, 128, 138, 276, gBox(image: 'assets/figma/img/1574e42a325d3a4ac509841e7a5eb5a285a3d991.png', fit: BoxFit.cover, radii: [30, 30, 30, 30])),
      gP(324, 139, 30, 21, gBox(color: Color(0x8C000000), radii: [10.5, 10.5, 10.5, 10.5])),
      gP(332, 142, 14, 15, gText(gm('1 h', ''), 12, Color(0xFFFFFFFF), weight: 600)),
      gP(152, 409, 86, 86, gBox(color: Color(0xFF111015), oval: true)),
      gP(157, 414, 76, 76, gBox(color: Color(0xFFFFFFFF), shadows: [BoxShadow(color: Color(0x1A403366), offset: Offset(0, 4), blurRadius: 12, spreadRadius: 0)], oval: true)),
      gP(161, 418, 68, 68, gBox(image: 'assets/figma/img/d902a4aabb7fd7d1d301a3bebd0f8ff54ecefb47.png', fit: BoxFit.cover, radii: [34, 34, 34, 34])),
      gP(129.5, 506, 131, 25, gText(gm('Aminata Bello', ''), 20, Color(0xFF111015), weight: 500, align: TextAlign.center), show: demoContent),
      gP(264, 510, 16, 16, gBox(color: Color(0xFF2F7DF6), oval: true)),
      gP(265.667, 512.5, 12.667, 10.583, gImg('assets/figma/v/ca53f14df8dcc8.svg')),
      gP(95.5, 534, 199, 15, gText('#Vidéaste   #Directrice   #Designer', 12, Color(0xFF57545F), align: TextAlign.center)),
      gP(60, 562, 270, 40, gBox(color: Color(0xFFFFFFFF), shadows: [BoxShadow(color: Color(0x12403366), offset: Offset(0, 4), blurRadius: 12, spreadRadius: 0)], radii: [20, 20, 20, 20])),
      gP(70.333, 572.333, 19.333, 18.667, gImg('assets/figma/v/f47f4f8048f2b7.svg')),
      gP(89.333, 572.333, 19.333, 18.667, gImg('assets/figma/v/f47f4f8048f2b7.svg')),
      gP(108.333, 572.333, 19.333, 18.667, gImg('assets/figma/v/f47f4f8048f2b7.svg')),
      gP(127.333, 572.333, 19.333, 18.667, gImg('assets/figma/v/f47f4f8048f2b7.svg')),
      gP(146.333, 572.333, 19.333, 18.667, gImg('assets/figma/v/f47f4f8048f2b7.svg')),
      gP(170, 573, 21, 16, gText(demoContent ? '4,9' : '', 13, Color(0xFF111015), weight: 700)),
      gP(198, 574, 128, 14, gText(gm('· 28 avis · Recommandée', ''), 11, Color(0xFF57545F))),
      gP(34, 618, 104, 30, gBox(color: Color(0xFFF4F3F6), radii: [15, 15, 15, 15])),
      gP(45.5, 625, 81, 14, gText(demoContent ? '2 695 Abonnés' : '', 11.5, Color(0xFF111015), weight: 500, align: TextAlign.center)),
      gP(146, 618, 92, 30, gBox(color: Color(0xFFF4F3F6), radii: [15, 15, 15, 15])),
      gP(164.5, 625, 55, 14, gText(gm('369 Suivis', ''), 11.5, Color(0xFF111015), weight: 500, align: TextAlign.center)),
      gP(246, 618, 104, 30, gBox(color: Color(0xFFF4F3F6), radii: [15, 15, 15, 15])),
      gP(266, 625, 64, 14, gText(gm('38 Missions', ''), 11.5, Color(0xFF111015), weight: 500, align: TextAlign.center)),
      Positioned.fill(child: GChoiceGroup(chips: [GChip(34, 664, 150, 46, 'S’abonner', 13, 600), GChip(161, 664, 150, 46, 'Écrire', 13, 500)], selected: 0, selFill: Color(0xFF111015), unselFill: Color(0x00FFFFFF), selText: Color(0xFFFFFFFF), unselText: Color(0xFF111015), radius: 23)),
      gP(58.333, 686, 15.333, 10, gImg('assets/figma/v/79563957d900c3.svg')),
      gP(60.333, 678, 11.333, 11.333, gImg('assets/figma/v/18cef008892e20.svg')),
      gP(67.667, 681.333, 10, 10, gImg('assets/figma/v/e4628b4e60b701.svg')),
      gP(194, 664, 84, 46, gBox(color: Color(0xFFF4F3F6), radii: [23, 23, 23, 23])),
      gP(286, 664, 70, 46, gBox(color: Color(0xFFF4F3F6), radii: [23, 23, 23, 23])),
      gP(310.5, 677.25, 21, 19.5, gImg('assets/figma/v/21cc0c020d9e0a.svg')),
      gP(304, 670, 34, 34, GHeart()),
      gP(40, 736, 36, 36, gImg('assets/figma/v/9bf666bb945341.svg')),
      gP(50.25, 742.375, 15.75, 25.25, gImg('assets/figma/v/b2bf564bd14a46.svg')),
      gP(89, 739, 30, 30, gImg('assets/figma/r/165_20.png')),
      gP(93.5, 743.5, 21, 21, gImg('assets/figma/v/b14e2f419ebe3d.svg')),
      gP(97.5, 747.5, 13, 13, gImg('assets/figma/v/3bdc73b9b73329.svg')),
      gP(104.312, 745.312, 8.375, 8.375, gImg('assets/figma/v/503986dde1f68d.svg')),
      gP(132, 736, 36, 36, gImg('assets/figma/v/32d0c109fc81be.svg')),
      gP(135.75, 744.438, 28.5, 19.125, gImg('assets/figma/v/d0510db496a139.svg')),
      gP(144.812, 748.062, 11.187, 11.875, gImg('assets/figma/v/b15b773c7a5230.svg')),
      gP(178, 736, 36, 36, gImg('assets/figma/v/8d79189c6b44cd.svg')),
      gP(184.328, 740.609, 22.25, 24.762, gImg('assets/figma/v/fb66ceb9f59412.svg')),
      gP(185.422, 741.391, 22.25, 24.762, gImg('assets/figma/v/71018b229b0429.svg')),
      gP(184.875, 741, 22.25, 24.762, gImg('assets/figma/v/6d96f22ff4f7d3.svg')),
      gP(224, 736, 36, 36, gImg('assets/figma/v/f83e4a11f261ab.svg')),
      gP(230.25, 747.875, 9.5, 17.25, gImg('assets/figma/v/fbe04227537c7f.svg')),
      gP(229.938, 741.938, 10.125, 10.125, gImg('assets/figma/v/9bdf15055a9571.svg')),
      gP(236.25, 747.625, 16.875, 17.5, gImg('assets/figma/v/499cf4460c1614.svg')),
      gP(34, 716, 98, 13, gText('Réseaux connectés', 10.5, Color(0xFF57545F), weight: 500)),
      gP(306, 716, 44, 13, gText('Voir tout', 10.5, Color(0xFF6D4AFF), weight: 600, align: TextAlign.right), tap: () => gOpen(context, 'P3')),
      gP(22, 770, 346, 64, gBox(color: Color(0x6BFFFFFF), border: Color(0xFFFFFFFF), bw: 1.5, shadows: [BoxShadow(color: Color(0x29403366), offset: Offset(0, 10), blurRadius: 24, spreadRadius: 0)], backBlur: 26, radii: [32, 32, 32, 32])),
      gP(47.5, 791.5, 21, 21, const SizedBox.expand(), tap: () => gTab(context, '19')),
      gP(47.125, 791.125, 20, 20, gImg('assets/figma/v/96285515fb0e14.svg')),
      gP(59.113, 803.113, 9.762, 9.762, gImg('assets/figma/v/524f40fa464a05.svg')),
      gP(113.5, 791.5, 21, 21, const SizedBox.expand(), tap: () => gTab(context, '52')),
      gP(112.25, 791.118, 22.632, 22.632, gImg('assets/figma/v/5610544a74c77c.svg')),
      gP(255.5, 791.5, 21, 21, const SizedBox.expand(), tap: () => gTab(context, '230')),
      gP(260.375, 790.25, 11.25, 16.5, gImg('assets/figma/v/3adad339ddf7e4.svg')),
      gP(256.875, 797.25, 18.25, 13, gImg('assets/figma/v/9c6e9349b8c3b4.svg')),
      gP(263, 804.25, 6, 9.5, gImg('assets/figma/v/c403dd00a5d407.svg')),
      gP(321.5, 791.5, 21, 21, const SizedBox.expand(), tap: () => gTab(context, '10')),
      gP(324.625, 791.125, 14.75, 14.75, gImg('assets/figma/v/c6a28fb600186c.svg')),
      gP(322, 799.875, 20, 13, gImg('assets/figma/v/de7faa24b27dad.svg')),
      gP(169, 776, 52, 52, gBox(gradient: RadialGradient(center: Alignment(0, 0), radius: 0.5, colors: [Color(0xFF2A2D36), Color(0xFF0E0F14)], stops: [0, 1]), border: Color(0xFFFF8A3D), bw: 2.5, shadows: [BoxShadow(color: Color(0x59FF8A3D), offset: Offset(-2, 2), blurRadius: 10, spreadRadius: 0), BoxShadow(color: Color(0x594F8CFF), offset: Offset(2, -1), blurRadius: 10, spreadRadius: 0)], oval: true), tap: () => gTab(context, '03')),
      gP(184, 791, 22, 22, const SizedBox.expand(), tap: () => gTab(context, '03')),
      gP(183.75, 789.852, 22.5, 23.398, gImg('assets/figma/v/af3cc156833fdf.svg')),
      gP(165, 478, 60, 18, gBox(color: Color(0xFFFF2D55), border: Color(0xFFFFFFFF), bw: 2, radii: [9, 9, 9, 9])),
      gP(173, 481.5, 44, 11, gText('EN DIRECT', 8.5, Color(0xFFFFFFFF), weight: 700), fx: 'pulse'),
      gP(22, 38, 34, 32, gBox(image: 'assets/figma/img/2e8548b8fa2eb7935169a49b6595e1aa760c7c62.png', fit: BoxFit.contain)),
      gTap(306, 716, 44, 13, () => gOpen(context, 'P3')),
    ]);
  }
}
