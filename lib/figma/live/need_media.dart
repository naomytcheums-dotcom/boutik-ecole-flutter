import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart' hide Text;

import '../gen.dart' show gToast;
import '../i18n.dart' show Text;
import 'backend.dart';
import 'tp_ui.dart';

/// Médias d'un besoin (F-018) : images, vidéos, slides, documents et liens. Les fichiers vont dans le compartiment privé « need-media »
/// (dossier de la personne connectée) puis sont rattachés au besoin par need_media_add, qui revérifie le droit, le type et la taille.

const needMediaLabels = {
  'image': 'Image',
  'video': 'Vidéo',
  'slides': 'Slides',
  'document': 'Document',
  'link': 'Lien',
};

const needMediaIcons = {
  'image': Icons.image_outlined,
  'video': Icons.videocam_outlined,
  'slides': Icons.slideshow_rounded,
  'document': Icons.description_outlined,
  'link': Icons.link_rounded,
};

const _kindExtensions = {
  'image': ['jpg', 'jpeg', 'png', 'webp'],
  'video': ['mp4', 'webm', 'mov'],
  'slides': ['pdf', 'ppt', 'pptx'],
  'document': ['pdf', 'docx', 'zip'],
};

const _extMimes = {
  'jpg': 'image/jpeg', 'jpeg': 'image/jpeg', 'png': 'image/png', 'webp': 'image/webp',
  'mp4': 'video/mp4', 'webm': 'video/webm', 'mov': 'video/quicktime',
  'pdf': 'application/pdf', 'ppt': 'application/vnd.ms-powerpoint',
  'pptx': 'application/vnd.openxmlformats-officedocument.presentationml.presentation',
  'docx': 'application/vnd.openxmlformats-officedocument.wordprocessingml.document', 'zip': 'application/zip',
};

/// Taille maximale par type (Mo), identique à celle que le serveur impose.
const needMediaMaxMb = {'image': 5, 'video': 50, 'slides': 25, 'document': 25};

/// Nombre maximal par type et au total (identique au serveur).
const needMediaCaps = {'image': 8, 'video': 2, 'slides': 3, 'document': 5, 'link': 5};
const needMediaTotalCap = 12;

/// Formats d'accompagnement conseillés selon la catégorie (et la filière) choisies : l'ordre des types change, rien n'est interdit.
({List<String> kinds, String hint}) suggestedNeedMedia(String category, String filiere) {
  final t = '${category.toLowerCase()} ${filiere.toLowerCase()}';
  bool has(List<String> words) => words.any(t.contains);
  if (has(['développement', 'developpement', 'informatique', 'logiciel', 'application', 'site web', 'web', 'intelligence artificielle', 'cybersécurité', 'base de données', 'jeu vidéo', 'interface', 'automatisation', 'réseau', 'cloud', 'programmation'])) {
    return (kinds: ['slides', 'video', 'image', 'link', 'document'], hint: 'Pour un besoin de développement : maquettes ou captures d’écran, courte vidéo de démonstration, slides de présentation, lien vers un prototype ou un dépôt.');
  }
  if (has(['civil', 'plan', 'architect', 'topograph', 'béton', 'charpente', 'chantier', 'route', 'voirie', 'mines', 'carrière'])) {
    return (kinds: ['image', 'document', 'slides', 'video', 'link'], hint: 'Pour un besoin de construction ou de terrain : plans, photos du site, devis ou cahier des charges en document.');
  }
  if (has(['commerc', 'vente', 'marketing', 'publicit', 'communication', 'merchandising', 'prospection', 'client', 'réseaux sociaux', 'logistique', 'transport'])) {
    return (kinds: ['image', 'video', 'slides', 'document', 'link'], hint: 'Pour un besoin commercial ou de communication : visuels, brief en slides, courte vidéo de présentation.');
  }
  if (has(['compta', 'finance', 'audit', 'budget', 'fiscal', 'paie', 'trésorerie', 'gestion', 'ressources humaines', 'recrutement', 'administrati'])) {
    return (kinds: ['document', 'slides', 'image', 'link', 'video'], hint: 'Pour un besoin de gestion ou de finance : cahier des charges, tableaux et pièces en document, présentation en slides.');
  }
  if (has(['énergie', 'energie', 'maintenance', 'mécanique', 'électri', 'industri', 'thermique', 'métallurg', 'biomédical', 'médical', 'météo', 'alimentaire', 'solaire'])) {
    return (kinds: ['image', 'video', 'document', 'slides', 'link'], hint: 'Pour un besoin technique : photos de l’équipement ou du site, vidéo du problème, fiches techniques en document.');
  }
  return (kinds: ['image', 'video', 'slides', 'document', 'link'], hint: 'Images, vidéos, slides, documents ou liens : un besoin illustré reçoit de meilleures propositions.');
}

/// Média choisi sur l'appareil ou lien, en attente d'envoi avec le besoin.
class PendingNeedMedia {
  PendingNeedMedia.file(this.kind, this.name, this.bytes, this.mime) : link = '';
  PendingNeedMedia.link(this.link)
      : kind = 'link',
        name = link,
        bytes = null,
        mime = '';
  final String kind, name, mime, link;
  final Uint8List? bytes;
}

/// Ouvre le sélecteur de fichiers du type voulu, puis contrôle l'extension et la taille avant tout envoi.
Future<PendingNeedMedia?> Function(BuildContext context, String kind) pickNeedMedia = _pickNeedMedia; // remplaçable dans les tests

Future<PendingNeedMedia?> _pickNeedMedia(BuildContext context, String kind) async {
  final exts = _kindExtensions[kind];
  if (exts == null) return null;
  try {
    final r = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: exts);
    if (r.isEmpty) return null;
    final name = r.first.name;
    final ext = name.toLowerCase().split('.').last;
    final bytes = await r.first.readAsBytes();
    if (!context.mounted) return null;
    if (!exts.contains(ext)) {
      gToast(context, 'Format refusé. Formats acceptés : ${exts.map((e) => e.toUpperCase()).join(', ')}.');
      return null;
    }
    if (bytes.isEmpty) {
      gToast(context, 'Le fichier est vide.');
      return null;
    }
    final max = needMediaMaxMb[kind] ?? 25;
    if (bytes.length > max * 1024 * 1024) {
      gToast(context, 'Fichier trop lourd : $max Mo au maximum pour ce type.');
      return null;
    }
    return PendingNeedMedia.file(kind, name, bytes, _extMimes[ext] ?? 'application/octet-stream');
  } catch (_) {
    if (context.mounted) gToast(context, 'Impossible d’ouvrir le sélecteur de fichiers. Autorisez l’accès aux fichiers dans les réglages.');
    return null;
  }
}

/// Dépose le média puis le rattache au besoin ; renvoie un message d'erreur lisible, ou null si le média est enregistré.
Future<String?> sendNeedMedia(String missionId, PendingNeedMedia m) async {
  if (m.kind == 'link') {
    final r = await Backend.rpc('need_media_add', {'p_mission': missionId, 'p_kind': 'link', 'p_path': m.link, 'p_name': '', 'p_mime': '', 'p_size': 0, 'p_caption': ''});
    return r.error;
  }
  final uid = Backend.userId;
  final bytes = m.bytes;
  if (uid == null || bytes == null) return 'Connexion requise.';
  final safe = m.name.replaceAll(RegExp(r'[^A-Za-z0-9._-]+'), '_');
  final path = '$uid/${DateTime.now().microsecondsSinceEpoch}-$safe';
  final up = await Backend.uploadFile('need-media', path, bytes, m.mime);
  if (up != null) return up;
  final r = await Backend.rpc('need_media_add', {'p_mission': missionId, 'p_kind': m.kind, 'p_path': path, 'p_name': m.name, 'p_mime': m.mime, 'p_size': bytes.length, 'p_caption': ''});
  if (r.error != null) {
    await Backend.removeFile('need-media', path);
  }
  return r.error;
}

/// Ouvre un média enregistré : lien direct, ou adresse temporaire (1 h) d'un fichier privé.
Future<void> openNeedMedia(BuildContext context, Map<String, dynamic> media) async {
  final path = '${media['path'] ?? ''}';
  if ('${media['kind']}' == 'link') return tpOpenUrl(context, path);
  final url = await Backend.signedFileUrl('need-media', path);
  if (!context.mounted) return;
  if (url == null) return gToast(context, 'Ce média ne peut pas être ouvert pour le moment. Réessayez.');
  await tpOpenUrl(context, url);
}

/// Ligne d'un média (enregistré ou en attente) avec ouverture et retrait.
class NeedMediaTile extends StatelessWidget {
  const NeedMediaTile({super.key, required this.kind, required this.title, this.subtitle = '', this.onOpen, this.onRemove});
  final String kind, title, subtitle;
  final VoidCallback? onOpen, onRemove;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(children: [
          Icon(needMediaIcons[kind] ?? Icons.attach_file_rounded, size: 22, color: tpViolet),
          const SizedBox(width: 10),
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onOpen,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: tpSt(13, w: FontWeight.w600)),
                if (subtitle.isNotEmpty) Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: tpSt(11.5, c: tpGrey)),
              ]),
            ),
          ),
          if (onRemove != null)
            SizedBox(width: 48, height: 48, child: IconButton(tooltip: 'Retirer ce média', icon: const Icon(Icons.close_rounded, color: tpGrey), onPressed: onRemove)),
        ]),
      );
}
