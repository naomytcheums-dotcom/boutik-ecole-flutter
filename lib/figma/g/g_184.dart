// GÉNÉRÉ par tool/figma_export/convert.py — écran 184 (nœud Figma 61:1035). Ne pas éditer à la main.
// ignore_for_file: camel_case_types, prefer_is_empty, prefer_interpolation_to_compose_strings, unnecessary_string_interpolations, unused_import, prefer_const_constructors, prefer_const_literals_to_create_immutables
import 'package:flutter/material.dart' hide Text;
import '../i18n.dart' show Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../gen.dart';
import '../nav.dart';
import '../live/store.dart';
import '../live/device_prefs.dart';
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
import '../live/economie_page.dart';
import '../../data/repositories/repositories.dart' show cartProvider;

class G_184 extends ConsumerWidget {
  const G_184({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!demoContent) return const EconomieDonneesLive();
    return GScreen(w: 390, h: 844, radius: 34, bg: LinearGradient(begin: Alignment(0, -1), end: Alignment(0, 1), colors: [Color(0xFFF7F5FB), Color(0xFFEEE8F3), Color(0xFFF7E6D6)], stops: [0, 0.5, 1]), children: [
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
      gP(76, 70, 227, 26, gText('Économie de données', 21, Color(0xFF111015), weight: 700)),
      gP(40, 132, 186, 17, gText('Mode économie de données', 13.5, Color(0xFF111015), weight: 600)),
      gP(40, 154, 133, 14, gText('Charger moins d’images', 11.5, Color(0xFF57545F))),
      gP(308, 141, 42, 24, GToggle(on: ref.watch(dataPrefsProvider)['data_saver'] ?? true, onChanged: (v) => ref.read(dataPrefsProvider.notifier).set('data_saver', v), onColor: Color(0xFF111015), offColor: Color(0xFFDAD8DF), knob: 18)),
      gP(40, 186, 314, 1, gBox(color: Color(0xFFF2EFF6))),
      gP(40, 198, 252, 17, gText(gm('Images basse qualité sur réseau mobi…', 'Images réduites sur réseau mobile'), 13.5, Color(0xFF111015), weight: 600)),
      gP(40, 220, 132, 14, gText('Réduit la consommation', 11.5, Color(0xFF57545F))),
      gP(308, 207, 42, 24, GToggle(on: ref.watch(dataPrefsProvider)['low_images'] ?? true, onChanged: (v) => ref.read(dataPrefsProvider.notifier).set('low_images', v), onColor: Color(0xFF111015), offColor: Color(0xFFDAD8DF), knob: 18)),
      gP(40, 252, 314, 1, gBox(color: Color(0xFFF2EFF6))),
      gP(40, 264, 256, 17, gText(gm('Téléchargement des vidéos en Wi-Fi u…', 'Vidéos : téléchargement en Wi-Fi'), 13.5, Color(0xFF111015), weight: 600)),
      gP(40, 286, 250, 14, Consumer(builder: (context, ref, _) => gText((ref.watch(dataPrefsProvider)['wifi_video'] ?? true) ? 'Wi-Fi uniquement' : 'Wi-Fi + données mobiles', 11.5, Color(0xFF57545F)))),
      gP(308, 273, 42, 24, GToggle(on: ref.watch(dataPrefsProvider)['wifi_video'] ?? true, onChanged: (v) => ref.read(dataPrefsProvider.notifier).set('wifi_video', v), onColor: Color(0xFF111015), offColor: Color(0xFFDAD8DF), knob: 18)),
      gP(40, 318, 314, 1, gBox(color: Color(0xFFF2EFF6))),
      gP(40, 330, 205, 17, gText('Synchronisation en arrière-plan', 13.5, Color(0xFF111015), weight: 600)),
      gP(40, 352, 250, 14, Consumer(builder: (context, ref, _) => gText((ref.watch(dataPrefsProvider)['sync_never'] ?? false) ? 'Jamais' : ((ref.watch(dataPrefsProvider)['wifi_sync'] ?? true) ? 'Wi-Fi uniquement' : 'Toujours'), 11.5, Color(0xFF57545F)))),
      gP(308, 339, 42, 24, GToggle(on: ref.watch(dataPrefsProvider)['wifi_sync'] ?? true, onChanged: (v) => ref.read(dataPrefsProvider.notifier).set('wifi_sync', v), onColor: Color(0xFF111015), offColor: Color(0xFFE6E1EE), knob: 18)),
      gP(40, 384, 250, 17, gText('Ne jamais synchroniser', 13.5, Color(0xFF111015), weight: 600), show: !demoContent),
      gP(308, 381, 42, 24, GToggle(on: ref.watch(dataPrefsProvider)['sync_never'] ?? false, onChanged: (v) => ref.read(dataPrefsProvider.notifier).set('sync_never', v), onColor: Color(0xFF111015), offColor: Color(0xFFE6E1EE), knob: 18), show: !demoContent),
      gP(40, 412, 106, 18, gText('Consommation', 14, Color(0xFF111015), weight: 700), show: demoContent),
      gP(40, 446, 136, 16, gText('Données utilisées (30 j)', 12.5, Color(0xFF57545F)), show: demoContent),
      gP(308, 446, 42, 16, gText(gm('182 Mo', ''), 12.5, Color(0xFF111015), weight: 600, align: TextAlign.right), show: demoContent),
      gP(40, 471, 310, 1, gBox(color: Color(0xFFF2EFF6)), show: demoContent),
      gP(40, 480, 173, 16, gText('Économisées grâce au mode', 12.5, Color(0xFF57545F)), show: demoContent),
      gP(312, 480, 38, 16, gText(gm('64 Mo', ''), 12.5, Color(0xFF111015), weight: 700, align: TextAlign.right), show: demoContent),
      gP(24, 532, 342, 62, gBox(color: Color(0xFFF2EFF6), radii: [20, 20, 20, 20]), show: demoContent),
      gP(36, 547, 32, 32, gBox(color: Color(0xFFFFFFFF), radii: [11, 11, 11, 11]), show: demoContent),
      gP(43.318, 552.917, 18.057, 18.75, gImg('assets/figma/v/6b32e99463f5ba.svg'), show: demoContent),
      gP(41.917, 560, 13.792, 12.375, gImg('assets/figma/v/5a42605c735300.svg'), show: demoContent),
      gP(76, 546, 277, 34, gText('Le mode économie réduit la taille des images et reporte les contenus lourds.', 12, Color(0xFF4A4854), lh: 17, wrap: true), show: demoContent),
      gP(125, 830, 140, 5, gBox(color: Color(0xFF111015), radii: [3, 3, 3, 3])),
      if (!demoContent) gP(40, 436, 314, 120, const Text('La consommation de données n’est pas mesurée par l’application. Ces réglages sont mémorisés sur cet appareil.', style: TextStyle(fontFamily: 'PlusJakartaSans', fontSize: 12.5, color: Color(0xFF57545F), height: 1.5))),
    ]);
  }
}
