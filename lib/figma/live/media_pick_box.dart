import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';

import '../i18n.dart' show Text;
import 'marche/marche_data.dart';

/// Formats acceptés pour l'image ou la vidéo d'une annonce ou d'une offre.
const mediaPickExtensions = ['jpg', 'jpeg', 'png', 'webp', 'mp4', 'mov'];

/// Ouvre le sélecteur de fichiers sur TOUS les images et vidéos de l'appareil (filtre « image/* , video/* »), puis refuse
/// poliment un format non géré. Renvoie null si la personne annule ou si le fichier est refusé ([onRefuse] reçoit le message).
Future<PlatformFile?> pickImageOrVideo({void Function(String message)? onRefuse}) async {
  final r = await FilePicker.pickFiles(type: FileType.media);
  if (r.isEmpty) return null;
  final f = r.first;
  final ext = f.name.contains('.') ? f.name.split('.').last.toLowerCase() : '';
  if (!mediaPickExtensions.contains(ext)) {
    onRefuse?.call('Format refusé. Images JPG, PNG ou WebP, vidéos MP4 ou MOV.');
    return null;
  }
  return f;
}

String _taille(int octets) => octets >= 1024 * 1024 ? '${(octets / 1048576).toStringAsFixed(1).replaceAll('.', ',')} Mo' : '${(octets / 1024).round()} Ko';

/// Zone d'ajout d'une image ou d'une vidéo : un seul bouton aligné à gauche, aperçu de l'image choisie, taille du fichier et barre
/// d'envoi visible pendant le dépôt.
class MediaPickBox extends StatelessWidget {
  const MediaPickBox({super.key, required this.file, required this.onPick, required this.onClear, this.uploading = false, this.label = 'Image ou vidéo (obligatoire)'});
  final PlatformFile? file;
  final VoidCallback onPick, onClear;
  final bool uploading;
  final String label;

  bool get _isVideo {
    final n = (file?.name ?? '').toLowerCase();
    return n.endsWith('.mp4') || n.endsWith('.mov');
  }

  Future<Uint8List?> _bytes() async {
    final f = file;
    if (f == null || _isVideo) return null;
    try {
      return await f.readAsBytes();
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final f = file;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: mst(12.5, w: FontWeight.w700)),
      const SizedBox(height: 8),
      if (f == null) ...[
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: onPick,
            icon: const Icon(Icons.add_photo_alternate_outlined, size: 20),
            label: const Text('Choisir une image ou une vidéo'),
          ),
        ),
        const SizedBox(height: 6),
        Text('JPG, PNG, WebP, MP4 ou MOV · 50 Mo au plus', style: mst(11.5, c: kGrey)),
      ] else
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFE4DFEC))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  width: 72,
                  height: 72,
                  child: _isVideo
                      ? const ColoredBox(color: Color(0xFFEDE9F6), child: Icon(Icons.play_circle_outline_rounded, size: 34, color: Color(0xFF5B3FD0)))
                      : FutureBuilder<Uint8List?>(
                          future: _bytes(),
                          builder: (_, s) => s.data == null
                              ? const ColoredBox(color: Color(0xFFEDE9F6), child: Icon(Icons.image_outlined, size: 30, color: Color(0xFF5B3FD0)))
                              : Image.memory(s.data!, fit: BoxFit.cover, errorBuilder: (_, _, _) => const ColoredBox(color: Color(0xFFEDE9F6))),
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(f.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: mst(13.5, w: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text([_isVideo ? 'Vidéo' : 'Image', if (f.lengthSync() != null) _taille(f.lengthSync()!)].join(' · '), style: mst(12, c: kGrey)),
                ]),
              ),
              if (!uploading) TextButton(onPressed: onClear, child: const Text('Retirer')),
            ]),
            if (uploading) ...[
              const SizedBox(height: 10),
              const LinearProgressIndicator(minHeight: 5),
              const SizedBox(height: 6),
              Text('Envoi du fichier en cours, ne fermez pas la page…', style: mst(12, c: kGrey)),
            ],
          ]),
        ),
    ]);
  }
}
