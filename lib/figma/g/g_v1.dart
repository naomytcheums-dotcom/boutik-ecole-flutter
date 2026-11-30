// GÉNÉRÉ par tool/figma_export/convert.py — écran V1 (nœud Figma 94:583). Ne pas éditer à la main.
// ignore_for_file: camel_case_types, prefer_is_empty, prefer_interpolation_to_compose_strings, unnecessary_string_interpolations, unused_import, prefer_const_constructors, prefer_const_literals_to_create_immutables
import '../live/desktop_pages.dart' show wideLayout;
import '../live/desktop_rest.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../gen.dart';
import '../nav.dart';
import '../live/store.dart';
import '../live/modules.dart';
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
import '../live/inert_actions.dart';
import '../live/pay.dart';
import '../../data/repositories/repositories.dart' show cartProvider;

class G_V1 extends ConsumerWidget {
  const G_V1({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (wideLayout(context)) return const WideVitrine();
    return GScreen(w: 390, h: 1600, radius: 46, bg: LinearGradient(begin: Alignment(0, -1), end: Alignment(0, 1), colors: [Color(0xFFF5F1EA), Color(0xFFF1ECF6), Color(0xFFF7EBE0)], stops: [0, 0.4, 1]), children: [
      gP(210, 30, 260, 260, gBox(color: Color(0x73CDB2F2), layerBlur: 90, oval: true), fx: 'halo'),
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
      gP(20, 54, 42, 38, gBox(color: Color(0xFFFFFFFF), radii: [13, 13, 13, 13])),
      gP(24, 57, 34, 32, gBox(image: 'assets/figma/img/2e8548b8fa2eb7935169a49b6595e1aa760c7c62.png', fit: BoxFit.contain)),
      gP(74, 58, 79, 32, gText('Vitrine', 25, Color(0xFF111015), weight: 600)),
      gP(286, 53, 40, 40, gBox(color: Color(0x8CFFFFFF), border: Color(0xFFFFFFFF), bw: 1.5, shadows: [BoxShadow(color: Color(0x24403366), offset: Offset(0, 4), blurRadius: 10, spreadRadius: 0)], backBlur: 20, oval: true), tap: () => gBack(context)),
      gP(297.5, 64.5, 17, 17, const SizedBox.expand(), tap: () => gTab(context, '19')),
      gP(296.625, 63.625, 17.333, 17.333, gImg('assets/figma/v/fc3dbed79a7c48.svg')),
      gP(306.329, 73.329, 9.046, 9.046, gImg('assets/figma/v/a4779ccb4d017c.svg')),
      gP(330, 53, 40, 40, gBox(color: Color(0x8CFFFFFF), border: Color(0xFFFFFFFF), bw: 1.5, shadows: [BoxShadow(color: Color(0x24403366), offset: Offset(0, 4), blurRadius: 10, spreadRadius: 0)], backBlur: 20, oval: true), tap: () => gBack(context)),
      gP(340.625, 62.917, 18.75, 16.625, gImg('assets/figma/v/b2ae09d0fd46bb.svg')),
      gP(345.796, 76.375, 8.408, 6.712, gImg('assets/figma/v/f59da0513c0b4c.svg')),
      gP(20, 112, 130, 16, gText('En direct maintenant', 13, Color(0xFF111015), weight: 600)),
      gP(323, 113, 47, 14, gText('Voir tout', 11.5, Color(0xFF5A3FE0), weight: 500, align: TextAlign.right)),
      gP(19, 141, 62, 62, gBox(gradient: LinearGradient(begin: Alignment(-1, 0), end: Alignment(1, 0), colors: [Color(0xFFFF4B6E), Color(0xFFFF8A3D)], stops: [0, 1]), oval: true), show: demoContent),
      gP(22, 144, 56, 56, gBox(color: Color(0xFFFFFFFF), oval: true), show: demoContent),
      gP(24, 146, 52, 52, gBox(image: 'assets/figma/img/d902a4aabb7fd7d1d301a3bebd0f8ff54ecefb47.png', fit: BoxFit.cover, radii: [26, 26, 26, 26]), show: demoContent),
      gP(30, 196, 40, 16, gBox(color: Color(0xFFFF4B6E), radii: [8, 8, 8, 8]), show: demoContent),
      gP(41.5, 199, 17, 10, gText('LIVE', 8, Color(0xFFFFFFFF), weight: 700, align: TextAlign.center), fx: 'pulse', show: demoContent),
      gP(30.5, 216, 39, 13, gText(gm('Yannick', ''), 10.5, Color(0xFF111015), weight: 500, align: TextAlign.center), show: demoContent),
      gP(91, 141, 62, 62, gBox(gradient: LinearGradient(begin: Alignment(-1, 0), end: Alignment(1, 0), colors: [Color(0xFFFF4B6E), Color(0xFFFF8A3D)], stops: [0, 1]), oval: true), show: demoContent),
      gP(94, 144, 56, 56, gBox(color: Color(0xFFFFFFFF), oval: true), show: demoContent),
      gP(96, 146, 52, 52, gBox(image: 'assets/figma/img/182e32fd66d212ef3f18ac6a5a7fb09c404b45a7.png', fit: BoxFit.cover, radii: [26, 26, 26, 26]), show: demoContent),
      gP(102, 196, 40, 16, gBox(color: Color(0xFFFF4B6E), radii: [8, 8, 8, 8]), show: demoContent),
      gP(113.5, 199, 17, 10, gText('LIVE', 8, Color(0xFFFFFFFF), weight: 700, align: TextAlign.center), fx: 'pulse', show: demoContent),
      gP(99, 216, 46, 13, gText('Atelier GI', 10.5, Color(0xFF111015), weight: 500, align: TextAlign.center), show: demoContent),
      gP(163, 141, 62, 62, gBox(color: Color(0xFF111015), oval: true), show: demoContent),
      gP(166, 144, 56, 56, gBox(color: Color(0xFFFFFFFF), oval: true), show: demoContent),
      gP(168, 146, 52, 52, gBox(image: 'assets/figma/img/ebf23a969ca7b1083d1dcab994c4899c0b4db38b.png', fit: BoxFit.cover, radii: [26, 26, 26, 26]), show: demoContent),
      gP(174, 196, 40, 16, gBox(color: Color(0xFF111015), radii: [8, 8, 8, 8]), show: demoContent),
      gP(179, 199, 30, 10, gText('BOOST', 8, Color(0xFFFFFFFF), weight: 700, align: TextAlign.center), show: demoContent),
      gP(176, 216, 36, 13, gText(gm('Kamga', ''), 10.5, Color(0xFF111015), weight: 500, align: TextAlign.center), show: demoContent),
      gP(235, 141, 62, 62, gBox(color: Color(0xFFDAD6E2), oval: true), show: demoContent),
      gP(238, 144, 56, 56, gBox(color: Color(0xFFFFFFFF), oval: true), show: demoContent),
      gP(240, 146, 52, 52, gBox(image: 'assets/figma/img/c15478a4e0a5cc1be462d8179ed1a24390853242.png', fit: BoxFit.cover, radii: [26, 26, 26, 26]), show: demoContent),
      gP(245, 216, 42, 13, gText(gm('Aminata', ''), 10.5, Color(0xFF111015), weight: 500, align: TextAlign.center), show: demoContent),
      gP(307, 141, 62, 62, gBox(color: Color(0xFFDAD6E2), oval: true), show: demoContent),
      gP(310, 144, 56, 56, gBox(color: Color(0xFFFFFFFF), oval: true), show: demoContent),
      gP(312, 146, 52, 52, gBox(image: 'assets/figma/img/8d2db59994dcfe0c5b9851845e0b9f6aec49d36d.png', fit: BoxFit.cover, radii: [26, 26, 26, 26]), show: demoContent),
      gP(320, 216, 36, 13, gText('Équipe', 10.5, Color(0xFF111015), weight: 500, align: TextAlign.center), show: demoContent),
      Positioned.fill(child: GChoiceGroup(chips: [GChip(20, 248, 62, 34, 'Tout', 12, 500), GChip(90, 248, 78, 34, 'Vidéos', 12, 400), GChip(176, 248, 94, 34, 'Produits', 12, 400), GChip(278, 248, 110, 34, 'Prototypes', 12, 400), GChip(396, 248, 94, 34, 'Services', 12, 400)], selected: 0, selFill: Color(0xFF111015), unselFill: Color(0xFFFFFFFF), selText: Color(0xFFFFFFFF), unselText: Color(0xFF111015), radius: 17)),
      gP(20, 300, 350, 360, gBox(image: 'assets/figma/img/3772da6500f3556774cbcb6de8b57dfe17455f32.png', fit: BoxFit.cover, shadows: [BoxShadow(color: Color(0x2E403366), offset: Offset(0, 16), blurRadius: 30, spreadRadius: 0)], radii: [44, 44, 44, 44]), show: demoContent),
      gP(34, 314, 76, 28, gBox(color: Color(0xFFFFFFFF), radii: [14, 14, 14, 14]), show: demoContent),
      gP(40.5, 320, 15, 16, gImg('assets/figma/v/6bcb76e4e25a84.svg'), show: demoContent),
      gP(62, 320, 39, 14, gText('Boosté', 11, Color(0xFF111015), weight: 600), show: demoContent),
      gP(320, 314, 36, 36, gBox(color: Color(0x59FFFFFF), oval: true), show: demoContent),
      gP(332.5, 323.75, 14.167, 16.5, gImg('assets/figma/v/438bff6a4e0841.svg'), show: demoContent),
      gP(36, 688, 40, 40, gBox(image: 'assets/figma/img/d902a4aabb7fd7d1d301a3bebd0f8ff54ecefb47.png', fit: BoxFit.cover, radii: [20, 20, 20, 20]), show: demoContent),
      gP(86, 689, 70, 17, gText(gm('Yannick M.', ''), 13.5, Color(0xFF111015), weight: 600), show: demoContent),
      gP(160, 690, 16, 16, gBox(color: Color(0xFF2F7DF6), oval: true), show: demoContent),
      gP(161.667, 692.5, 12.667, 10.583, gImg('assets/figma/v/ca53f14df8dcc8.svg'), show: demoContent),
      gP(86, 709, 107, 14, gText(gm('Génie civil · Atelier GI', ''), 11, Color(0xFF57545F)), show: demoContent),
      gP(276, 692, 80, 32, gBox(color: Color(0xFF111015), radii: [16, 16, 16, 16]), show: demoContent),
      gP(287, 700, 58, 14, gText('S’abonner', 11.5, Color(0xFFFFFFFF), weight: 600, align: TextAlign.center), show: demoContent),
      gP(36, 744, 183, 21, gText(gm('Lampe en bois recyclé', ''), 17, Color(0xFF111015), weight: 600), show: demoContent),
      // Maquette (étoiles, compteurs, « Dans le même métier », angles du produit, recommandations) : jamais affichée en production.
      if (demoContent) ...[
      gP(34.083, 770.083, 16.833, 16.292, gImg('assets/figma/v/a191f48b00a67b.svg')),
      gP(50.083, 770.083, 16.833, 16.292, gImg('assets/figma/v/a191f48b00a67b.svg')),
      gP(66.083, 770.083, 16.833, 16.292, gImg('assets/figma/v/a191f48b00a67b.svg')),
      gP(82.083, 770.083, 16.833, 16.292, gImg('assets/figma/v/a191f48b00a67b.svg')),
      gP(98.083, 770.083, 16.833, 16.292, gImg('assets/figma/v/a191f48b00a67b.svg')),
      gP(112, 771, 57, 14, gText(gm('4,8 · 12 avis', ''), 11, Color(0xFF57545F))),
      gP(265, 744, 89, 18, gText(demoContent ? '25 000 FCFA' : '', 14, Color(0xFF5A3FE0), weight: 700, align: TextAlign.right), show: demoContent),
      gP(36, 796, 318, 1, gBox(color: Color(0xFFEEECF1))),
      gP(37.083, 807.875, 21.833, 20.25, gImg('assets/figma/v/cea60c0dbc6acf.svg')),
      gP(30.5, 800.5, 35, 35, GHeart()),
      gP(64, 810, 22, 14, gText(demoContent ? '248' : '', 11.5, Color(0xFF111015), weight: 500)),
      gP(119.875, 809.64, 20.25, 18.485, gImg('assets/figma/v/1df8f1ee696ea2.svg')),
      gP(146, 810, 12, 14, gText('31', 11.5, Color(0xFF111015), weight: 500)),
      gP(226, 810, 48, 14, gText('Partager', 11.5, Color(0xFF111015), weight: 500)),
      gP(289.083, 807.083, 21.833, 21.042, gImg('assets/figma/v/688d0474a3baef.svg')),
      gP(316, 810, 32, 14, gText('Noter', 11.5, Color(0xFF111015), weight: 500)),
      gP(20, 866, 151, 19, gText('Dans le même métier', 15, Color(0xFF111015), weight: 600)),
      gP(20, 900, 130, 210, gBox(image: 'assets/figma/img/e3a1b5107e8b2a5b3a542598c9ff80a2e1376935.png', fit: BoxFit.cover, shadows: [BoxShadow(color: Color(0x29403366), offset: Offset(0, 10), blurRadius: 18, spreadRadius: 0)], radii: [28, 28, 28, 28]), rot: 0.07),
      gP(74, 892, 130, 210, gBox(image: 'assets/figma/img/4b7b6cea2f4622846841cd8342842e81fa1ed891.png', fit: BoxFit.cover, shadows: [BoxShadow(color: Color(0x33403366), offset: Offset(0, 10), blurRadius: 18, spreadRadius: 0)], radii: [28, 28, 28, 28])),
      gP(128, 900, 130, 210, gBox(image: 'assets/figma/img/3772da6500f3556774cbcb6de8b57dfe17455f32.png', fit: BoxFit.cover, shadows: [BoxShadow(color: Color(0x29403366), offset: Offset(0, 10), blurRadius: 18, spreadRadius: 0)], radii: [28, 28, 28, 28]), rot: -0.07),
      gP(276, 900, 94, 100, gBox(image: 'assets/figma/img/4ca68f79023605aecb4f83724629d508e921e885.png', fit: BoxFit.cover, radii: [22, 22, 22, 22])),
      gP(276, 1010, 94, 100, gBox(image: 'assets/figma/img/d5a96228e65dc2920e40cfac9b1205c2faee3caf.png', fit: BoxFit.cover, radii: [22, 22, 22, 22])),
      gP(36, 1146, 128, 19, gText('Angles du produit', 15, Color(0xFF111015), weight: 600)),
      gP(36, 1170, 313, 16, gText('Touchez pour faire pivoter la lampe et voir chaque face.', 11.5, Color(0xFF57545F), lh: 16, wrap: true)),
      gP(36, 1196, 84, 24, gBox(color: Color(0xFFF1EEFB), radii: [12, 12, 12, 12])),
      gP(59.5, 1201, 37, 14, gText(gm('Vue 3D', ''), 11, Color(0xFF5A3FE0), weight: 500, align: TextAlign.center)),
      gP(20, 1252, 184, 19, gText('Recommandés pour vous', 15, Color(0xFF111015), weight: 600)),
      gP(20, 1284, 170, 150, gBox(image: 'assets/figma/img/4ca68f79023605aecb4f83724629d508e921e885.png', fit: BoxFit.cover, radii: [28, 28, 28, 28])),
      gP(34, 1452, 82, 16, gText(gm('Jus de bissap', ''), 13, Color(0xFF111015), weight: 600)),
      gP(34, 1474, 98, 13, gText(gm('Équipe BTA · 1 500 F', ''), 10.5, Color(0xFF57545F))),
      gP(31.75, 1487.75, 13.5, 13.125, gImg('assets/figma/v/7f531b21f45797.svg')),
      gP(43.75, 1487.75, 13.5, 13.125, gImg('assets/figma/v/7f531b21f45797.svg')),
      gP(55.75, 1487.75, 13.5, 13.125, gImg('assets/figma/v/7f531b21f45797.svg')),
      gP(67.75, 1487.75, 13.5, 13.125, gImg('assets/figma/v/7f531b21f45797.svg')),
      gP(79.75, 1487.75, 13.5, 13.125, gImg('assets/figma/v/7f531b21f45797.svg')),
      gP(200, 1284, 170, 150, gBox(image: 'assets/figma/img/d5a96228e65dc2920e40cfac9b1205c2faee3caf.png', fit: BoxFit.cover, radii: [28, 28, 28, 28])),
      gP(214, 1452, 62, 16, gText(gm('Kit solaire', ''), 13, Color(0xFF111015), weight: 600)),
      gP(214, 1474, 89, 13, gText(gm('Brice N. · 18 000 F', ''), 10.5, Color(0xFF57545F))),
      gP(211.75, 1487.75, 13.5, 13.125, gImg('assets/figma/v/7f531b21f45797.svg')),
      gP(223.75, 1487.75, 13.5, 13.125, gImg('assets/figma/v/7f531b21f45797.svg')),
      gP(235.75, 1487.75, 13.5, 13.125, gImg('assets/figma/v/7f531b21f45797.svg')),
      gP(247.75, 1487.75, 13.5, 13.125, gImg('assets/figma/v/7f531b21f45797.svg')),
      gP(259.75, 1487.75, 13.5, 13.125, gImg('assets/figma/v/7f531b21f45797.svg')),
      ],
      gP(22, 1520, 346, 64, gBox(color: Color(0x6BFFFFFF), border: Color(0xFFFFFFFF), bw: 1.5, shadows: [BoxShadow(color: Color(0x29403366), offset: Offset(0, 10), blurRadius: 24, spreadRadius: 0)], backBlur: 26, radii: [32, 32, 32, 32])),
      gP(47.5, 1541.5, 21, 21, const SizedBox.expand(), tap: () => gTab(context, '19')),
      gP(47.125, 1541.125, 20, 20, gImg('assets/figma/v/96285515fb0e14.svg')),
      gP(59.113, 1553.113, 9.762, 9.762, gImg('assets/figma/v/524f40fa464a05.svg')),
      gP(113.5, 1541.5, 21, 21, const SizedBox.expand(), tap: () => gTab(context, '52')),
      gP(112.25, 1541.118, 22.632, 22.632, gImg('assets/figma/v/5610544a74c77c.svg')),
      gP(255.5, 1541.5, 21, 21, const SizedBox.expand(), tap: () => gTab(context, '230')),
      gP(260.375, 1540.25, 11.25, 16.5, gImg('assets/figma/v/3adad339ddf7e4.svg')),
      gP(256.875, 1547.25, 18.25, 13, gImg('assets/figma/v/9c6e9349b8c3b4.svg')),
      gP(263, 1554.25, 6, 9.5, gImg('assets/figma/v/c403dd00a5d407.svg')),
      gP(321.5, 1541.5, 21, 21, const SizedBox.expand(), tap: () => gTab(context, '10')),
      gP(324.625, 1541.125, 14.75, 14.75, gImg('assets/figma/v/c6a28fb600186c.svg')),
      gP(322, 1549.875, 20, 13, gImg('assets/figma/v/de7faa24b27dad.svg')),
      gP(169, 1526, 52, 52, gBox(gradient: RadialGradient(center: Alignment(0, 0), radius: 0.5, colors: [Color(0xFF2A2D36), Color(0xFF0E0F14)], stops: [0, 1]), border: Color(0xFFFF8A3D), bw: 2.5, shadows: [BoxShadow(color: Color(0x59FF8A3D), offset: Offset(-2, 2), blurRadius: 10, spreadRadius: 0), BoxShadow(color: Color(0x594F8CFF), offset: Offset(2, -1), blurRadius: 10, spreadRadius: 0)], oval: true), tap: () => gTab(context, '03')),
      gP(184, 1541, 22, 22, const SizedBox.expand(), tap: () => gTab(context, '03')),
      gP(183.75, 1539.852, 22.5, 23.398, gImg('assets/figma/v/af3cc156833fdf.svg')),
      gP(200.333, 815, 19.333, 14.333, gImg('assets/figma/v/9c92298f9fd6b2.svg'), show: demoContent),
      gP(203.667, 806.667, 12.667, 9.333, gImg('assets/figma/v/bb8ad3c4792df6.svg'), show: demoContent),
      gP(207, 806.667, 6, 16.833, gImg('assets/figma/v/5bb53be308dfb1.svg'), show: demoContent),
      gTap(317.5, 104, 59, 32, () { gOpen(context, '223'); }), // audit 01/11 : « Voir tout » n'avait aucun effet
      if (demoContent) gTap(276, 692, 80, 32, () { uiFollow(context); }), // audit 01/11 : « S’abonner » n'avait aucun effet
      if (demoContent) gTap(220, 801, 60, 32, () { uiCopy(context, uiLink('V1'), 'Lien de la vitrine'); }), // audit 01/11 : « Partager » n'avait aucun effet
      if (demoContent) gTap(310, 801, 44, 32, () { gOpen(context, '31'); }), // audit 01/11 : « Noter » n'avait aucun effet
      if (!demoContent) gP(24, 125, 342, 620, const LiveRoom(width: 342, height: 620)),
    ]);
  }
}
