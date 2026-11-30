// GÉNÉRÉ par tool/figma_export/convert.py — écran 93 (nœud Figma 39:756). Ne pas éditer à la main.
// ignore_for_file: camel_case_types, prefer_is_empty, prefer_interpolation_to_compose_strings, unnecessary_string_interpolations, unused_import, prefer_const_constructors, prefer_const_literals_to_create_immutables
import '../live/desktop_pages.dart' show wideLayout;
import '../live/desktop_rest.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../gen.dart';
import '../nav.dart';
import '../live/store.dart';
import '../live/entreprise.dart';
import '../live/ent_f3b.dart';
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

class G_93 extends ConsumerWidget {
  const G_93({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (wideLayout(context)) return const WideProposals();
    return GScreen(w: 390, h: 844, radius: 34, bg: LinearGradient(begin: Alignment(0, -1), end: Alignment(0, 1), colors: [Color(0xFFF4EFE6), Color(0xFFEEE8F3), Color(0xFFF7E6D6)], stops: [0, 0.5, 1]), children: [
      gP(200, 128.52, 300, 300, gBox(color: Color(0x8CCDB2F2), layerBlur: 120, oval: true), fx: 'halo'),
      gP(-110, 575.84, 300, 300, gBox(color: Color(0x80FFC38A), layerBlur: 120, oval: true), fx: 'halo', show: demoContent),
      gP(30, 14, 30, 18, gText('9:41', 14.5, Color(0xFF111015), weight: 700), show: demoContent),
      gP(281, 27, 9, 11, gImg('assets/figma/v/b121442ee3614d.svg')),
      gP(286, 24, 9, 14, gImg('assets/figma/v/c57de3594f8754.svg')),
      gP(291, 21, 9, 17, gImg('assets/figma/v/a1b9d0cbd609c8.svg')),
      gP(296, 18, 9, 20, gImg('assets/figma/v/5b8887c3459f31.svg')),
      gP(307, 19.941, 20, 12.259, gImg('assets/figma/v/560b90a7edf47b.svg')),
      gP(312.4, 27.8, 9.2, 9.2, gImg('assets/figma/v/415c542d2adf04.svg')),
      gP(331.5, 19.5, 28, 17, gImg('assets/figma/v/6a818f3296df50.svg')),
      gP(333.5, 21.5, 22, 13, gImg('assets/figma/v/270d9e714b8cbf.svg')),
      gP(355, 23, 8, 10, gImg('assets/figma/v/6ed615efa73f1c.svg')),
      gP(31, 71, 22, 22, const SizedBox.expand(), tap: () => gBack(context)),
      gP(21.98, 61.98, 40, 40, const GGlassCircle()),
      gP(32.583, 72.583, 12.417, 18.833, gImg('assets/figma/v/65dc27d13237d5.svg')),
      gP(32.583, 79, 18.833, 6, gImg('assets/figma/v/cfefc4b0da4201.svg')),
      gP(76, 70, 204, 26, gText('Propositions reçues', 21, Color(0xFF111015), weight: 700)),
      if (demoContent) Positioned.fill(child: GChoiceGroup(chips: [GChip(24, 120, 107.4, 34, 'Toutes (23)', 12.5, 600), GChip(139.4, 120, 144.4, 34, 'Présélection (4)', 12.5, 500), GChip(291.8, 120, 85.2, 34, 'Refusées', 12.5, 500)], selected: 0, selFill: Color(0xFF111015), unselFill: Color(0xFFF2EFF6), selText: Color(0xFFFFFFFF), unselText: Color(0xFF57545F), radius: 17)),
      gP(36, 176, 50, 50, gBox(image: 'assets/figma/img/182e32fd66d212ef3f18ac6a5a7fb09c404b45a7.png', fit: BoxFit.cover, radii: [25, 25, 25, 25]), show: demoContent),
      gP(98, 180, 98, 17, gText(gSelf(ref, 'Mariam Essono'), 13.5, Color(0xFF111015), weight: 600), show: demoContent),
      gP(98, 202, 116, 14, gText(gm('80 000 FCFA · 7 jours', ''), 11.5, Color(0xFF57545F)), show: demoContent),
      gP(300, 190, 52, 22, gBox(color: Color(0xFFEEE9FF), radii: [11, 11, 11, 11]), show: demoContent),
      gP(311, 194, 30, 14, gText('4.9 ★', 11, Color(0xFF8F5400), weight: 600, align: TextAlign.center), show: demoContent),
      gP(98, 234, 256, 1, gBox(color: Color(0xFFF2EFF6)), show: demoContent),
      gP(36, 242, 50, 50, gBox(image: 'assets/figma/img/c15478a4e0a5cc1be462d8179ed1a24390853242.png', fit: BoxFit.cover, radii: [25, 25, 25, 25]), show: demoContent),
      gP(98, 246, 126, 17, gText(gm('Équipe Team Innov’', ''), 13.5, Color(0xFF111015), weight: 600), show: demoContent),
      gP(98, 268, 127, 14, gText(gm('120 000 FCFA · 10 jours', ''), 11.5, Color(0xFF57545F)), show: demoContent),
      gP(300, 256, 52, 22, gBox(color: Color(0xFFEEE9FF), radii: [11, 11, 11, 11]), show: demoContent),
      gP(311, 260, 30, 14, gText('4.8 ★', 11, Color(0xFF8F5400), weight: 600, align: TextAlign.center), show: demoContent),
      gP(98, 300, 256, 1, gBox(color: Color(0xFFF2EFF6)), show: demoContent),
      gP(36, 308, 50, 50, gBox(image: 'assets/figma/img/8d2db59994dcfe0c5b9851845e0b9f6aec49d36d.png', fit: BoxFit.cover, radii: [25, 25, 25, 25]), show: demoContent),
      gP(98, 312, 90, 17, gText(gm('Aminata Bello', ''), 13.5, Color(0xFF111015), weight: 600), show: demoContent),
      gP(98, 334, 115, 14, gText(gm('65 000 FCFA · 6 jours', ''), 11.5, Color(0xFF57545F)), show: demoContent),
      gP(300, 322, 52, 22, gBox(color: Color(0xFFEEE9FF), radii: [11, 11, 11, 11]), show: demoContent),
      gP(311, 326, 30, 14, gText('4.8 ★', 11, Color(0xFF8F5400), weight: 600, align: TextAlign.center), show: demoContent),
      gP(25, 381, 340, 39, gBox(color: Color(0xFFF4F1F8), radii: [15, 15, 15, 15]), show: demoContent),
      gP(40, 393, 32, 14, gText('Talent', 11, Color(0xFF57545F), weight: 600), show: demoContent),
      gP(164, 393, 58, 14, gText('Prix (FCFA)', 11, Color(0xFF57545F), weight: 600), show: demoContent),
      gP(263.2, 393, 27, 14, gText('Délai', 11, Color(0xFF57545F), weight: 600), show: demoContent),
      gP(40, 434, 57, 15, gText(gSelf(ref, 'Mariam E.'), 12, Color(0xFF111015), weight: 600), show: demoContent),
      gP(164, 434, 45, 15, gText(demoContent ? '80 000' : '', 12, Color(0xFF4A4854)), show: demoContent),
      gP(263.2, 434, 37, 15, gText(gm('7 jours', ''), 12, Color(0xFF4A4854)), show: demoContent),
      gP(36, 464, 318, 1, gBox(color: Color(0xFFF2EFF6)), show: demoContent),
      gP(40, 478, 69, 15, gText(gm('Team Innov’', ''), 12, Color(0xFF111015), weight: 600), show: demoContent),
      gP(164, 478, 49, 15, gText(demoContent ? '120 000' : '', 12, Color(0xFF4A4854)), show: demoContent),
      gP(263.2, 478, 43, 15, gText(gm('10 jours', ''), 12, Color(0xFF4A4854)), show: demoContent),
      gP(36, 508, 318, 1, gBox(color: Color(0xFFF2EFF6)), show: demoContent),
      gP(40, 522, 63, 15, gText(gm('Aminata B.', ''), 12, Color(0xFF111015), weight: 600), show: demoContent),
      gP(164, 522, 43, 15, gText(demoContent ? '65 000' : '', 12, Color(0xFF4A4854)), show: demoContent),
      gP(263.2, 522, 37, 15, gText(gm('6 jours', ''), 12, Color(0xFF4A4854)), show: demoContent),
      gP(0, 744, 390, 100, gBox(color: Color(0x00FFFFFF))),
      gP(24, 760, 342, 54, demoContent ? gBox(color: Color(0xFF111015), shadows: [BoxShadow(color: Color(0x24122640), offset: Offset(0, 4), blurRadius: 10, spreadRadius: 0)], radii: [27, 27, 27, 27]) : const CompareButtonFace(), tap: () => demoContent ? gOpen(context, '94') : compareSelection(context, ref)),
      gP(118, 778, 154, 18, gText('Comparer la sélection', 14.5, Color(0xFFFFFFFF), weight: 600, align: TextAlign.center)),
      gP(125, 830, 140, 5, gBox(color: Color(0xFF111015), radii: [3, 3, 3, 3])),
      if (!demoContent) gP(24, 112, 342, 624, ProposalsPanel(width: 342, height: 624)),
    ]);
  }
}
