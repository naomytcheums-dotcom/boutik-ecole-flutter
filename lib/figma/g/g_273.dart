// GÉNÉRÉ par tool/figma_export/convert.py — écran 273 (nœud Figma 200:137). Ne pas éditer à la main.
// ignore_for_file: camel_case_types, prefer_is_empty, prefer_interpolation_to_compose_strings, unnecessary_string_interpolations, unused_import, prefer_const_constructors, prefer_const_literals_to_create_immutables
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../gen.dart';
import '../nav.dart';
import '../live/store.dart';
import '../live/decisions.dart';
import '../live/l06.dart';
import '../live/l09.dart';
import '../live/lfav.dart';
import '../live/auth.dart';
import '../live/backend.dart';
import '../live/data_export.dart';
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
import '../live/engage.dart';
import '../../data/repositories/repositories.dart' show cartProvider;

class G_273 extends ConsumerWidget {
  const G_273({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GScreen(w: 390, h: 844, radius: 46, bg: LinearGradient(begin: Alignment(0, -1), end: Alignment(0, 1), colors: [Color(0xFFF4EFE6), Color(0xFFEEE8F3), Color(0xFFF7E6D6)], stops: [0, 0.5, 1]), children: [
      gP(200, 140, 300, 300, gBox(color: Color(0x8CCDB2F2), layerBlur: 120, oval: true), fx: 'halo'),
      gP(-110, 580, 300, 300, gBox(color: Color(0x80FFC38A), layerBlur: 120, oval: true), fx: 'halo'),
      gP(30, 14, 28, 18, gText('9:41', 14, Color(0xFF111015), weight: 600)),
      gP(140, 10, 110, 30, gBox(color: Color(0xFF000000), radii: [15, 15, 15, 15])),
      gP(31, 71, 22, 22, const SizedBox.expand(), tap: () => gBack(context)),
      gP(21.98, 61.98, 40, 40, const GGlassCircle()),
      gP(32.583, 72.583, 12.417, 18.833, gImg('assets/figma/v/65dc27d13237d5.svg')),
      gP(32.583, 79, 18.833, 6, gImg('assets/figma/v/cfefc4b0da4201.svg')),
      gP(76, 70, 244, 26, gText('Mes données', 21, Color(0xFF111015), weight: 700)),
      gP(76, 98, 244, 15, gText('Confidentialité et droits', 12, Color(0xFF57545F))),
      gP(189.25, 144.75, 11.5, 57.5, gImg('assets/figma/r/200_236.png')),
      gP(170.084, 171.584, 49.833, 30.666, gImg('assets/figma/r/200_237.png')),
      gP(158.583, 209.917, 72.833, 11.5, gImg('assets/figma/r/200_238.png')),
      gP(81.5, 250, 227, 25, gText('Vous gardez le contrôle', 20, Color(0xFF111015), weight: 700)),
      gP(26.5, 280, 337, 16, gText('Téléchargez ou supprimez vos données à tout moment.', 13, Color(0xFF57545F))),
      gP(44, 338, 163, 19, gText('Exporter mes données', 15, Color(0xFF111015), weight: 600)),
      gP(44, 360, 302, 32, gText(gm('Profil, projets, commandes, messages · ZIP + JSON', 'Profil, annonces, commandes, messages, favoris, adresses… · un fichier JSON (pas de PDF)'), 12, Color(0xFF57545F), lh: 16, wrap: true)),
      gP(44, 394, 302, 32, gText(gm('Prêt sous 24 h · lien envoyé par e-mail', 'Téléchargé aussitôt sur votre appareil. Les photos et pièces déposées n’y sont pas incluses.'), 12, Color(0xFF57545F), lh: 16, wrap: true)),
      gP(44, 434, 160, 40, gBox(color: Color(0xFF111015), radii: [20, 20, 20, 20]), tap: () => Backend.ready ? exportMyData(context, ref) : engageAction(context, ref, 'data_export_request', 'me', success: 'Demande d’export envoyée. Vous recevrez vos données par e-mail.', need: 'demander l’export de vos données', already: 'Une demande d’export est déjà en cours.')),
      gP(44, 446, 160, 16, gText(gm('Demander l’export', 'Télécharger'), 13, Color(0xFFFFFFFF), weight: 600, align: TextAlign.center)),
      gP(44, 508, 172, 19, gText('Supprimer mon compte', 15, Color(0xFFC2410C), weight: 600)),
      gP(44, 530, 302, 96, gText(gm('Délai de rétractation de 30 jours. Les certificats émis et les factures sont conservés (obligation légale).', 'Délai de rétractation de 30 jours : vous pouvez annuler la demande depuis cet écran. Ensuite le compte est désactivé et vos données personnelles anonymisées (c’est définitif). Les commandes, paiements, factures et certificats sont conservés sans votre identité (obligation légale). Refusée tant que des commandes, un séquestre, un solde ou un litige sont en cours.'), 11.5, Color(0xFF57545F), lh: 15.5, wrap: true)),
      if (!demoContent) gP(44, 630, 302, 62, Consumer(builder: (context, ref, _) {
        final d = ref.watch(myDeletionProvider).value;
        if (d == null) return const SizedBox.shrink();
        final blocked = d['blocked'] == true && '${d['blocked_reason'] ?? ''}'.isNotEmpty;
        return gText(
          blocked
              ? 'Suppression à partir du ${deletionDate(d['scheduled_for'])}, suspendue tant que : ${d['blocked_reason']}. Touchez « Annuler la demande » pour garder votre compte.'
              : 'Demande enregistrée : suppression à partir du ${deletionDate(d['scheduled_for'])}. Touchez « Annuler la demande » pour garder votre compte.',
          blocked ? 11.5 : 12.5, Color(0xFFC2410C), weight: 600, lh: blocked ? 15 : 17, wrap: true);
      })),
      gP(44, 696, 170, 40, gBox(color: Color(0xFFFFFFFF), border: Color(0xFFC2410C), bw: 1.5, radii: [20, 20, 20, 20]), tap: () => requestAccountDeletion(context, ref)),
      gP(44, 708, 170, 16, Consumer(builder: (context, ref, _) => gText(!demoContent && ref.watch(myDeletionProvider).value != null ? 'Annuler la demande' : 'Supprimer le compte', 13, Color(0xFFC2410C), weight: 600, align: TextAlign.center))),
      gP(24, 668, 212, 15, gText(gm('Dernier export : 12 mars 2026 · 4,2 Mo', ''), 12, Color(0xFF57545F), weight: 500)),
      if (!demoContent) gP(0, 100, 390, 740, const CmsPageOverlay(title: 'Mes données', height: 740)),
    ]);
  }
}
