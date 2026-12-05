// GÉNÉRÉ par tool/figma_export/convert.py — écran 94 (nœud Figma 54:1288). Ne pas éditer à la main.
// ignore_for_file: camel_case_types, prefer_is_empty, prefer_interpolation_to_compose_strings, unnecessary_string_interpolations, unused_import, prefer_const_constructors, prefer_const_literals_to_create_immutables
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../gen.dart';
import '../nav.dart';
import '../live/store.dart';
import '../live/lot20b.dart';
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

class G_94 extends ConsumerWidget {
  const G_94({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GScreen(w: 390, h: 844, radius: 34, bg: LinearGradient(begin: Alignment(0, -1), end: Alignment(0, 1), colors: [Color(0xFFF4EFE6), Color(0xFFEEE8F3), Color(0xFFF7E6D6)], stops: [0, 0.5, 1]), children: [
      gP(200, 128.52, 300, 300, gBox(color: Color(0x8CCDB2F2), layerBlur: 120, oval: true), fx: 'halo', show: demoContent),
      gP(-110, 575.84, 300, 300, gBox(color: Color(0x80FFC38A), layerBlur: 120, oval: true), fx: 'halo'),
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
      gP(76, 70, 271, 26, gText('Comparer les propositions', 21, Color(0xFF111015), weight: 700)),
      if (demoContent) Positioned.fill(child: GChoiceGroup(chips: [GChip(24, 120, 55.6, 34, 'Prix', 12.5, 600), GChip(87.6, 120, 63, 34, 'Délai', 12.5, 500), GChip(158.6, 120, 55.6, 34, 'Note', 12.5, 500), GChip(222.2, 120, 92.6, 34, 'Portfolio', 12.5, 500)], selected: 0, selFill: Color(0xFF111015), unselFill: Color(0xFFF2EFF6), selText: Color(0xFFFFFFFF), unselText: Color(0xFF57545F), radius: 17)),
      gP(25, 169, 340, 39, gBox(color: Color(0xFFF4F1F8), radii: [15, 15, 15, 15]), show: demoContent),
      gP(40, 181, 38, 14, gText('Critère', 11, Color(0xFF57545F), weight: 600), show: demoContent),
      gP(126.8, 181, 52, 14, gText(gSelf(ref, 'Mariam E.'), 11, Color(0xFF57545F), weight: 600), show: demoContent),
      gP(201.2, 181, 63, 14, gText(gm('Team Innov’', ''), 11, Color(0xFF57545F), weight: 600), show: demoContent),
      gP(281.8, 181, 58, 14, gText(gm('Aminata B.', ''), 11, Color(0xFF57545F), weight: 600), show: demoContent),
      gP(40, 222, 22, 15, gText('Prix', 12, Color(0xFF111015), weight: 600), show: demoContent),
      gP(126.8, 222, 45, 15, gText(demoContent ? '80 000' : '', 12, Color(0xFF4A4854)), show: demoContent),
      gP(201.2, 222, 49, 15, gText(demoContent ? '120 000' : '', 12, Color(0xFF4A4854)), show: demoContent),
      gP(281.8, 222, 43, 15, gText(demoContent ? '65 000' : '', 12, Color(0xFF4A4854)), show: demoContent),
      gP(36, 252, 318, 1, gBox(color: Color(0xFFF2EFF6)), show: demoContent),
      gP(40, 266, 30, 15, gText('Délai', 12, Color(0xFF111015), weight: 600), show: demoContent),
      gP(126.8, 266, 37, 15, gText(gm('7 jours', ''), 12, Color(0xFF4A4854)), show: demoContent),
      gP(201.2, 266, 43, 15, gText(gm('10 jours', ''), 12, Color(0xFF4A4854)), show: demoContent),
      gP(281.8, 266, 37, 15, gText(gm('6 jours', ''), 12, Color(0xFF4A4854)), show: demoContent),
      gP(36, 296, 318, 1, gBox(color: Color(0xFFF2EFF6)), show: demoContent),
      gP(40, 310, 29, 15, gText('Note', 12, Color(0xFF111015), weight: 600), show: demoContent),
      gP(126.8, 310, 19, 15, gText(demoContent ? '4.9' : '', 12, Color(0xFF4A4854)), show: demoContent),
      gP(201.2, 310, 19, 15, gText(demoContent ? '4.8' : '', 12, Color(0xFF4A4854)), show: demoContent),
      gP(281.8, 310, 19, 15, gText(demoContent ? '4.8' : '', 12, Color(0xFF4A4854)), show: demoContent),
      gP(36, 340, 318, 1, gBox(color: Color(0xFFF2EFF6)), show: demoContent),
      gP(40, 354, 55, 15, gText('Révisions', 12, Color(0xFF111015), weight: 600), show: demoContent),
      gP(126.8, 354, 8, 15, gText('2', 12, Color(0xFF4A4854)), show: demoContent),
      gP(201.2, 354, 8, 15, gText('3', 12, Color(0xFF4A4854)), show: demoContent),
      gP(281.8, 354, 5, 15, gText('1', 12, Color(0xFF4A4854)), show: demoContent),
      gP(36, 384, 318, 1, gBox(color: Color(0xFFF2EFF6)), show: demoContent),
      gP(40, 398, 51, 15, gText('Portfolio', 12, Color(0xFF111015), weight: 600), show: demoContent),
      gP(126.8, 398, 12, 15, gText('18', 12, Color(0xFF4A4854)), show: demoContent),
      gP(201.2, 398, 8, 15, gText('9', 12, Color(0xFF4A4854)), show: demoContent),
      gP(281.8, 398, 12, 15, gText('12', 12, Color(0xFF4A4854)), show: demoContent),
      gP(24, 442, 342, 62, gBox(color: Color(0xFFF2EFF6), radii: [20, 20, 20, 20]), show: demoContent),
      gP(36, 457, 32, 32, gBox(color: Color(0xFFFFFFFF), radii: [11, 11, 11, 11]), show: demoContent),
      gP(41.917, 462.917, 20.167, 20.167, gImg('assets/figma/v/48fd286aff90cc.svg'), show: demoContent),
      gP(49, 470, 6, 8.833, gImg('assets/figma/v/9fc27387b9ffa1.svg'), show: demoContent),
      gP(49, 467.167, 6.007, 6, gImg('assets/figma/v/c499ab72bb5251.svg'), show: demoContent),
      gP(76, 456, 277, 34, gText('Comparez les critères puis acceptez la proposition qui répond le mieux à votre besoin.', 12, Color(0xFF4A4854), lh: 17, wrap: true), show: demoContent),
      gP(0, 744, 390, 100, gBox(color: Color(0x00FFFFFF))),
      gP(24, 760, 342, 54, gBox(color: Color(0xFF111015), shadows: [BoxShadow(color: Color(0x24122640), offset: Offset(0, 4), blurRadius: 10, spreadRadius: 0)], radii: [27, 27, 27, 27]), tap: () => demoContent ? gOpen(context, '93b') : chooseCompared(context, ref)),
      gP(114, 778, 162, 18, gText('Choisir une proposition', 14.5, Color(0xFFFFFFFF), weight: 600, align: TextAlign.center)),
      gP(125, 830, 140, 5, gBox(color: Color(0xFF111015), radii: [3, 3, 3, 3])),
      if (!demoContent) gP(24, 112, 342, 624, LayoutBuilder(builder: (_, k) => CompareProposals(width: k.maxWidth, height: k.maxHeight))),
    ]);
  }
}
