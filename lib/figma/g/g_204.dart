// GÉNÉRÉ par tool/figma_export/convert.py — écran 204 (nœud Figma 83:703). Ne pas éditer à la main.
// ignore_for_file: camel_case_types, prefer_is_empty, prefer_interpolation_to_compose_strings, unnecessary_string_interpolations, unused_import, prefer_const_constructors, prefer_const_literals_to_create_immutables
import '../live/desktop_pages.dart' show wideLayout;
import '../live/desktop_rest.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../gen.dart';
import '../nav.dart';
import '../live/store.dart';
import '../live/opportunites.dart';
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

class G_204 extends ConsumerWidget {
  const G_204({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (wideLayout(context)) return const WideStartup();
    return GScreen(w: 390, h: 844, radius: 34, bg: LinearGradient(begin: Alignment(0, -1), end: Alignment(0, 1), colors: [Color(0xFFF4EFE6), Color(0xFFEEE8F3), Color(0xFFF7E6D6)], stops: [0, 0.5, 1]), children: [
      gP(200, 128.52, 300, 300, gBox(color: Color(0x8CCDB2F2), layerBlur: 120, oval: true), fx: 'halo'),
      gP(-110, 575.84, 300, 300, gBox(color: Color(0x80FFC38A), layerBlur: 120, oval: true), fx: 'halo'),
      gP(30, 14, 30, 18, gText('9:41', 14.5, Color(0xFF111015), weight: 700)),
      gP(281, 27, 9, 11, gImg('assets/figma/v/b121442ee3614d.svg')),
      gP(286, 24, 9, 14, gImg('assets/figma/v/c57de3594f8754.svg')),
      gP(291, 21, 9, 17, gImg('assets/figma/v/a1b9d0cbd609c8.svg')),
      gP(296, 18, 9, 20, gImg('assets/figma/v/5b8887c3459f31.svg')),
      gP(307, 19.941, 20, 12.259, gImg('assets/figma/v/560b90a7edf47b.svg')),
      gP(312.4, 27.8, 9.2, 9.2, gImg('assets/figma/v/415c542d2adf04.svg')),
      gP(331.5, 19.5, 28, 17, gImg('assets/figma/v/6a818f3296df50.svg')),
      gP(333.5, 21.5, 22, 13, gImg('assets/figma/v/270d9e714b8cbf.svg')),
      gP(24, 70, 236, 26, gText(gm('Coup de pouce startup', 'Coup de pouce startup'), 21, Color(0xFF111015), weight: 700)),
      gP(24, 120, 342, 190, gBox(image: 'assets/figma/img/f3ac8a23af167606e6a405e8e1f7c01f5a723e60.png', fit: BoxFit.cover, radii: [26, 26, 26, 26])),
      gP(24, 120, 342, 190, gBox(gradient: LinearGradient(begin: Alignment(0, -1), end: Alignment(0, 1), colors: [Color(0x00111015), Color(0xC7111015)], stops: [0, 1]), radii: [26, 26, 26, 26])),
      gP(42, 248, 309, 23, gText('Lancez votre projet avec l’IUT', 18, Color(0xFFFFFFFF), weight: 800, wrap: true), show: demoContent),
      gP(42, 278, 309, 15, gText('Équipe, mentor, prototype, visibilité', 12, Color(0xD9FFFFFF), weight: 500, wrap: true), show: demoContent),
      gP(70.5, 338, 21, 25, gText(gm('12', ''), 20, Color(0xFF111015), weight: 800, align: TextAlign.center), show: demoContent),
      gP(61.5, 368, 39, 14, gText('Projets', 11.5, Color(0xFF57545F), align: TextAlign.center), show: demoContent),
      gP(188, 338, 14, 25, gText(gm('4', ''), 20, Color(0xFF111015), weight: 800, align: TextAlign.center), show: demoContent),
      gP(170.5, 368, 49, 14, gText('Financés', 11.5, Color(0xFF57545F), align: TextAlign.center), show: demoContent),
      gP(138, 338, 1, 48, gBox(color: Color(0xFFF2EFF6)), show: demoContent),
      gP(302.5, 338, 13, 25, gText(gm('6', ''), 20, Color(0xFF111015), weight: 800, align: TextAlign.center), show: demoContent),
      gP(286.5, 368, 45, 14, gText('Mentors', 11.5, Color(0xFF57545F), align: TextAlign.center), show: demoContent),
      gP(252, 338, 1, 48, gBox(color: Color(0xFFF2EFF6)), show: demoContent),
      gP(24, 414, 86, 19, gText('Le parcours', 15, Color(0xFF111015), weight: 700), show: demoContent),
      gP(60, 466, 68.667, 2, gBox(color: Color(0xFF111015), radii: [1, 1, 1, 1]), show: demoContent),
      gP(29, 452, 30, 30, gBox(color: Color(0xFF111015), oval: true), show: demoContent),
      gP(36, 460.25, 16, 12.875, gImg('assets/figma/v/515240907c423e.svg'), show: demoContent),
      gP(32, 490, 24, 14, gText('Idée', 11, Color(0xFF57545F), weight: 500, align: TextAlign.center), show: demoContent),
      gP(160.667, 466, 68.667, 2, gBox(color: Color(0xFFE6E1EE), radii: [1, 1, 1, 1]), show: demoContent),
      gP(127.667, 450, 34, 34, gBox(color: Color(0xFF111015), oval: true), show: demoContent),
      gP(125.667, 490, 38, 14, gText('Équipe', 11, Color(0xFF111015), weight: 700, align: TextAlign.center), show: demoContent),
      gP(261.333, 466, 68.667, 2, gBox(color: Color(0xFFE6E1EE), radii: [1, 1, 1, 1]), show: demoContent),
      gP(230.333, 452, 30, 30, gBox(color: Color(0xFFFFFFFF), border: Color(0xFFE6E1EE), bw: 2, oval: true), show: demoContent),
      gP(218.333, 490, 54, 14, gText('Prototype', 11, Color(0xFF57545F), weight: 500, align: TextAlign.center), show: demoContent),
      gP(331, 452, 30, 30, gBox(color: Color(0xFFFFFFFF), border: Color(0xFFE6E1EE), bw: 2, oval: true), show: demoContent),
      gP(332.5, 490, 27, 14, gText('Pitch', 11, Color(0xFF57545F), weight: 500, align: TextAlign.center), show: demoContent),
      gP(24, 520, 160, 19, gText('Projets accompagnés', 15, Color(0xFF111015), weight: 700), show: demoContent),
      gP(301, 522, 49, 15, gText('Voir tout', 12, Color(0xFF5A3FE0), weight: 500, align: TextAlign.right), show: demoContent),
      gP(352.5, 527, 13, 6, gImg('assets/figma/v/4159f10924eea0.svg'), show: demoContent),
      gP(356, 523.5, 9.5, 13, gImg('assets/figma/v/a365eb17b7a19f.svg'), show: demoContent),
      gP(36, 566, 50, 50, gBox(image: 'assets/figma/img/4ca68f79023605aecb4f83724629d508e921e885.png', fit: BoxFit.cover, radii: [12, 12, 12, 12]), show: demoContent),
      gP(98, 570, 111, 17, gText(gm('Serre intelligente', ''), 13.5, Color(0xFF111015), weight: 600), show: demoContent),
      gP(98, 592, 165, 14, gText(gm('BTA · Agronomie · 62 % financé', ''), 11.5, Color(0xFF57545F)), show: demoContent),
      gP(280.8, 580, 71.2, 22, gBox(color: Color(0xFFEFEBFA), radii: [11, 11, 11, 11]), show: demoContent),
      gP(293.9, 584, 45, 14, gText('En cours', 11, Color(0xFF5A3FE0), weight: 600, align: TextAlign.center), show: demoContent),
      gP(98, 624, 256, 1, gBox(color: Color(0xFFF2EFF6)), show: demoContent),
      gP(36, 632, 50, 50, gBox(image: 'assets/figma/img/d5a96228e65dc2920e40cfac9b1205c2faee3caf.png', fit: BoxFit.cover, radii: [12, 12, 12, 12]), show: demoContent),
      gP(98, 636, 133, 17, gText(gm('Borne solaire mobile', ''), 13.5, Color(0xFF111015), weight: 600), show: demoContent),
      gP(98, 658, 130, 14, gText(gm('ENR · GEII · 45 % financé', ''), 11.5, Color(0xFF57545F)), show: demoContent),
      gP(274.4, 646, 77.6, 22, gBox(color: Color(0xFFEEE9FF), radii: [11, 11, 11, 11]), show: demoContent),
      gP(285.7, 650, 55, 14, gText('Prototype', 11, Color(0xFF8F5400), weight: 600, align: TextAlign.center), show: demoContent),
      gP(125, 832, 140, 5, gBox(color: Color(0xFF111015), radii: [3, 3, 3, 3])),
      gP(22, 756, 346, 64, gBox(color: Color(0x6BFFFFFF), border: Color(0xFFFFFFFF), bw: 1.5, shadows: [BoxShadow(color: Color(0x29403366), offset: Offset(0, 10), blurRadius: 24, spreadRadius: 0)], backBlur: 26, radii: [32, 32, 32, 32])),
      gP(47.5, 777.5, 21, 21, const SizedBox.expand(), tap: () => gTab(context, '19')),
      gP(47.125, 777.125, 20, 20, gImg('assets/figma/v/96285515fb0e14.svg')),
      gP(59.113, 789.113, 9.762, 9.762, gImg('assets/figma/v/524f40fa464a05.svg')),
      gP(113.5, 777.5, 21, 21, const SizedBox.expand(), tap: () => gTab(context, '52')),
      gP(112.25, 777.118, 22.632, 22.632, gImg('assets/figma/v/5610544a74c77c.svg')),
      gP(255.5, 777.5, 21, 21, const SizedBox.expand(), tap: () => gTab(context, '230')),
      gP(260.375, 776.25, 11.25, 16.5, gImg('assets/figma/v/3adad339ddf7e4.svg')),
      gP(256.875, 783.25, 18.25, 13, gImg('assets/figma/v/9c6e9349b8c3b4.svg')),
      gP(263, 790.25, 6, 9.5, gImg('assets/figma/v/c403dd00a5d407.svg')),
      gP(321.5, 777.5, 21, 21, const SizedBox.expand(), tap: () => gTab(context, '10')),
      gP(324.625, 777.125, 14.75, 14.75, gImg('assets/figma/v/c6a28fb600186c.svg')),
      gP(322, 785.875, 20, 13, gImg('assets/figma/v/de7faa24b27dad.svg')),
      gP(169, 762, 52, 52, gBox(gradient: RadialGradient(center: Alignment(0, 0), radius: 0.5, colors: [Color(0xFF2A2D36), Color(0xFF0E0F14)], stops: [0, 1]), border: Color(0xFFFF8A3D), bw: 2.5, shadows: [BoxShadow(color: Color(0x59FF8A3D), offset: Offset(-2, 2), blurRadius: 10, spreadRadius: 0), BoxShadow(color: Color(0x594F8CFF), offset: Offset(2, -1), blurRadius: 10, spreadRadius: 0)], oval: true), tap: () => gTab(context, '03')),
      gP(184, 777, 22, 22, const SizedBox.expand(), tap: () => gTab(context, '03')),
      gP(183.75, 775.852, 22.5, 23.398, gImg('assets/figma/v/af3cc156833fdf.svg')),
      if (demoContent) gTap(295.5, 514, 61, 32, () { gOpen(context, '78'); }), // audit 01/11 : « Voir tout » n'avait aucun effet
      if (!demoContent) gP(24, 240, 342, 520, const StartupSupport(width: 342, height: 520)),
    ]);
  }
}
