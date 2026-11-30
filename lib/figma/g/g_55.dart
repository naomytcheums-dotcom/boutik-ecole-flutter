// GÉNÉRÉ par tool/figma_export/convert.py — écran 55 (nœud Figma 54:1099). Ne pas éditer à la main.
// ignore_for_file: camel_case_types, prefer_is_empty, prefer_interpolation_to_compose_strings, unnecessary_string_interpolations, unused_import, prefer_const_constructors, prefer_const_literals_to_create_immutables
import '../live/desktop_more.dart' show WideChat;
import '../live/desktop_pages.dart' show wideLayout;
import '../live/desktop_rest.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../gen.dart';
import '../nav.dart';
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
import '../live/chat_server.dart' show ServerChatPanel;
import '../live/messages.dart' show chatHeaderName, chatHeaderSub;
import '../live/share.dart';
import '../live/pay.dart';
import '../../data/repositories/repositories.dart' show cartProvider;

class G_55 extends ConsumerWidget {
  const G_55({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (wideLayout(context)) return const WideChat();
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
      gP(355, 23, 8, 10, gImg('assets/figma/v/6ed615efa73f1c.svg')),
      gP(31, 71, 22, 22, const SizedBox.expand(), tap: () => gBack(context)),
      gP(21.98, 61.98, 40, 40, const GGlassCircle()),
      gP(32.583, 72.583, 12.417, 18.833, gImg('assets/figma/v/65dc27d13237d5.svg')),
      gP(32.583, 79, 18.833, 6, gImg('assets/figma/v/cfefc4b0da4201.svg')),
      gP(76, 70, 189, 26, gText(gm('Orange Cameroun', ''), 21, Color(0xFF111015), weight: 700), show: demoContent),
      if (!demoContent) chatHeaderName('Conversation'),
      if (!demoContent) chatHeaderSub(),
      gP(76, 96, 203, 15, gText('Partenaire vérifié · Répond sous 24 h', 12, Color(0xFF57545F)), show: demoContent),
      gP(36, 133, 40, 40, gBox(color: Color(0xFFF1EEFB), radii: [13, 13, 13, 13]), show: demoContent),
      gP(44.667, 145.833, 22.667, 17.667, gImg('assets/figma/v/0b1915710c6b88.svg'), show: demoContent),
      gP(49.667, 142.5, 12.667, 21, gImg('assets/figma/v/baf18a4f525e16.svg'), show: demoContent),
      gP(88, 132, 185, 17, gText(gm('Besoin : application de suiv…', ''), 13.5, Color(0xFF111015), weight: 600), show: demoContent),
      gP(88, 154, 188, 14, gText(gm('Budget 300 000 – 500 000 FCFA', ''), 11.5, Color(0xFF57545F)), show: demoContent),
      gP(293.6, 142, 58.4, 22, gBox(color: Color(0xFFDDF5EC), radii: [11, 11, 11, 11]), show: demoContent),
      gP(303.8, 146, 38, 14, gText('Ouvert', 11, Color(0xFF0F7A52), weight: 600, align: TextAlign.center), show: demoContent),
      gP(38, 211, 221.24, 54, gText(gm('Bonjour Mariam, votre proposition nous intéresse. Pouvez-vous présenter votre portfolio ?', ''), 12.5, Color(0xFF111015), lh: 18, wrap: true), show: demoContent),
      gP(30, 280, 30, 13, gText(gm('09:30', ''), 10, Color(0xFF8793A5)), show: demoContent),
      gP(119.76, 302, 246.24, 58, gBox(color: Color(0xFF111015), radii: [18, 18, 18, 18]), show: demoContent),
      gP(133.76, 313, 221.24, 36, gText('Bonjour, voici mon portfolio et deux références.', 12.5, Color(0xFFFFFFFF), lh: 18, wrap: true), show: demoContent),
      gP(331, 364, 29, 13, gText(gm('09:42', ''), 10, Color(0xFF8793A5), align: TextAlign.right), show: demoContent),
      gP(24, 386, 246.24, 58, gBox(color: Color(0xFFFFFFFF), shadows: [BoxShadow(color: Color(0x12403366), offset: Offset(0, 6), blurRadius: 18, spreadRadius: 0)], radii: [28, 28, 28, 28]), show: demoContent),
      gP(38, 397, 221.24, 36, gText('Parfait, nous planifions un entretien jeudi.', 12.5, Color(0xFF111015), lh: 18, wrap: true), show: demoContent),
      gP(30, 448, 28, 13, gText(gm('10:05', ''), 10, Color(0xFF8793A5)), show: demoContent),
      gP(24, 568, 0, 16, gText('', 12.5, Color(0xFF111015), weight: 600), show: demoContent),
      gP(24, 748, 342, 56, GField(hint: 'Répondre à l’entreprise…', size: 13, hintColor: Color(0xFF57545F), weight: 400, padL: 56), show: demoContent),
      gP(33, 757, 38, 38, gBox(color: Color(0xFFF1EEFB), oval: true), show: demoContent),
      gP(41.036, 764.624, 21.406, 22.341, gImg('assets/figma/v/b9f90829d9eec8.svg'), show: demoContent),
      gP(286.667, 766.333, 22.667, 19.333, gImg('assets/figma/v/b357168830edbf.svg'), show: demoContent),
      gP(292.5, 771.333, 11, 11, gImg('assets/figma/v/3bae74da037db6.svg'), show: demoContent),
      gP(318, 756, 40, 40, gBox(color: Color(0xFF111015), oval: true), show: demoContent),
      gP(328.5, 766.5, 19, 19, const SizedBox.expand(), tap: () => gTab(context, '230'), show: demoContent),
      gP(332.625, 765.083, 10.75, 15.5, gImg('assets/figma/v/ad77f88d6a6e8f.svg'), show: demoContent),
      gP(329.458, 771.417, 17.083, 12.333, gImg('assets/figma/v/590a1cb98d88e9.svg'), show: demoContent),
      gP(335, 777.75, 6, 9.167, gImg('assets/figma/v/6c8704a6160690.svg'), show: demoContent),
      gP(125, 830, 140, 5, gBox(color: Color(0xFF111015), radii: [3, 3, 3, 3])),
      if (!demoContent) const Positioned.fill(child: ServerChatPanel()),
    ]);
  }
}
