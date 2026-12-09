import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;

import 'package:flutter/material.dart' hide Text;
import '../i18n.dart' show Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';

import 'auth.dart';
import 'backend.dart';
import 'tp_ui.dart';

/// Formulaire « Nouveau produit » (58) : photos choisies avant l'enregistrement, remise à zéro à l'ouverture.

/// Photo choisie dans le formulaire, envoyée au stockage une fois l'annonce créée.
class PickedPhoto {
  const PickedPhoto(this.bytes, this.name, this.mime);
  final Uint8List bytes;
  final String name, mime;
}

/// Plafond unique de photos par annonce (base de données, fiche 60 et espace vendeur).
const maxListingPhotos = 8;
const maxPhotoBytes = 5 * 1024 * 1024;

/// Minimum demandé pour envoyer un produit en validation : 4 photos et une vidéo de 3 minutes au plus.
const minListingPhotos = 4;
const maxVideoBytes = 30 * 1024 * 1024;
const maxVideoDuration = Duration(minutes: 3);

/// Vidéo choisie dans le formulaire ([path] sert à l'aperçu avant envoi).
class PickedVideo {
  const PickedVideo(this.bytes, this.name, this.mime, this.path);
  final Uint8List bytes;
  final String name, mime, path;
}

class NewProductVideo extends Notifier<PickedVideo?> {
  @override
  PickedVideo? build() => null;
  void set(PickedVideo? v) => state = v;
}

final newProductVideoProvider = NotifierProvider<NewProductVideo, PickedVideo?>(NewProductVideo.new);

/// Contrôles d'une vidéo choisie ; renvoie le message à afficher, ou null si elle convient.
String? videoRefusal({required String name, required int bytes, Duration? duration, int maxBytes = maxVideoBytes, bool allowMov = false}) {
  final n = name.toLowerCase();
  if (!n.endsWith('.mp4') && !n.endsWith('.webm') && !(allowMov && n.endsWith('.mov'))) return 'Format de vidéo accepté : MP4 ou WebM${allowMov ? ' ou MOV' : ''}.';
  if (bytes > maxBytes) return 'Vidéo trop lourde (${maxBytes ~/ (1024 * 1024)} Mo maximum).';
  if (duration != null && duration > maxVideoDuration) return 'Vidéo trop longue : 3 minutes au maximum.';
  return null;
}

VideoPlayerController _controllerOf(String path) => VideoPlayerController.networkUrl(kIsWeb || path.startsWith('http') ? Uri.parse(path) : Uri.file(path));

/// Choisit une vidéo et la contrôle (format, poids, durée).
Future<({PickedVideo? video, String? error})> pickListingVideo({int maxBytes = maxVideoBytes, bool allowMov = false}) async {
  try {
    final x = await ImagePicker().pickVideo(source: ImageSource.gallery);
    if (x == null) return (video: null, error: null);
    final name = x.name.isEmpty ? 'video.mp4' : x.name;
    final bytes = await x.readAsBytes();
    Duration? duration;
    final probe = _controllerOf(x.path);
    try {
      await probe.initialize().timeout(const Duration(seconds: 20));
      duration = probe.value.duration;
    } catch (_) {} // durée illisible : le poids maximal borne tout de même la vidéo
    await probe.dispose();
    final refusal = videoRefusal(name: name, bytes: bytes.length, duration: duration, maxBytes: maxBytes, allowMov: allowMov);
    if (refusal != null) return (video: null, error: refusal);
    final low = name.toLowerCase();
    final mime = low.endsWith('.webm') ? 'video/webm' : (low.endsWith('.mov') ? 'video/quicktime' : 'video/mp4');
    return (video: PickedVideo(bytes, name, mime, x.path), error: null);
  } catch (_) {
    return (video: null, error: 'Impossible d’ajouter cette vidéo.');
  }
}

/// Ajoute des photos choisies à la liste du formulaire ; renvoie le message d'erreur éventuel.
Future<String?> addNewProductPhotos(WidgetRef ref) async {
  try {
    final picked = await ImagePicker().pickMultiImage(maxWidth: 1600, imageQuality: 85);
    if (picked.isEmpty) return null;
    final next = [...ref.read(newProductPhotosProvider)];
    String? err;
    for (final x in picked) {
      if (next.length >= maxListingPhotos) {
        err = '$maxListingPhotos photos au maximum.';
        break;
      }
      final n = x.name.toLowerCase();
      final mime = x.mimeType ?? (n.endsWith('.png') ? 'image/png' : (n.endsWith('.webp') ? 'image/webp' : 'image/jpeg'));
      if (!const ['image/jpeg', 'image/png', 'image/webp'].contains(mime)) {
        err = 'Format accepté : JPEG, PNG ou WebP.';
        continue;
      }
      final bytes = await x.readAsBytes();
      if (bytes.length > maxPhotoBytes) {
        err = 'Photo trop lourde (5 Mo maximum).';
        continue;
      }
      next.add(PickedPhoto(bytes, x.name, mime));
    }
    ref.read(newProductPhotosProvider.notifier).set(next);
    return err;
  } catch (_) {
    return 'Impossible d’ajouter cette photo.';
  }
}

/// Aperçu d'une vidéo, lue automatiquement, en boucle et sans le son ; toucher pour mettre en pause.
class VideoPreview extends StatefulWidget {
  const VideoPreview(this.path, {super.key});
  final String path;
  @override
  State<VideoPreview> createState() => _VideoPreviewState();
}

class _VideoPreviewState extends State<VideoPreview> {
  VideoPlayerController? c;
  bool failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final v = _controllerOf(widget.path);
      c = v;
      await v.initialize();
      await v.setVolume(0);
      await v.setLooping(true);
      await v.play();
    } catch (_) {
      failed = true;
    }
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final v = c;
    if (failed) return Center(child: Text('Aperçu indisponible', style: tpSt(12.5, c: Colors.white)));
    if (v == null || !v.value.isInitialized) return const Center(child: CircularProgressIndicator(strokeWidth: 2));
    return GestureDetector(
      onTap: () => v.value.isPlaying ? v.pause() : v.play(),
      child: Center(child: AspectRatio(aspectRatio: v.value.aspectRatio, child: VideoPlayer(v))),
    );
  }
}

Widget _removeDot(String label, VoidCallback onTap) => Positioned(
      right: 4,
      top: 4,
      child: Semantics(
        button: true,
        label: label,
        child: GestureDetector(onTap: onTap, child: Container(width: 28, height: 28, alignment: Alignment.center, decoration: const BoxDecoration(color: Color(0xD9111015), shape: BoxShape.circle), child: const Icon(Icons.close, size: 16, color: Colors.white))),
      ),
    );

Widget _addTile(String label, IconData icon, VoidCallback onTap, {bool wide = false}) => Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: wide ? double.infinity : 82,
          height: 82,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: const Color(0xCCFFFFFF), borderRadius: BorderRadius.circular(16), border: Border.all(color: tpLine)),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, color: tpViolet),
            if (wide) Padding(padding: const EdgeInsets.only(top: 6), child: Text(label, style: tpSt(13, w: FontWeight.w600))),
          ]),
        ),
      ),
    );

/// Photos (4 à 8) et vidéo du nouveau produit : aperçu visible dans le formulaire, retrait par la croix.
class NewProductMediaSection extends ConsumerStatefulWidget {
  const NewProductMediaSection({super.key});
  @override
  ConsumerState<NewProductMediaSection> createState() => _NewProductMediaSectionState();
}

class _NewProductMediaSectionState extends ConsumerState<NewProductMediaSection> {
  String? error;
  bool loadingVideo = false;

  Future<void> _photos() async {
    final e = await addNewProductPhotos(ref);
    if (mounted) setState(() => error = e);
  }

  Future<void> _video() async {
    setState(() => loadingVideo = true);
    final r = await pickListingVideo();
    if (!mounted) return;
    if (r.video != null) ref.read(newProductVideoProvider.notifier).set(r.video);
    setState(() {
      loadingVideo = false;
      error = r.error;
    });
  }

  void _view(PickedPhoto p) => showDialog<void>(
        context: context,
        builder: (ctx) => GestureDetector(onTap: () => Navigator.of(ctx).pop(), child: InteractiveViewer(child: Image.memory(p.bytes, fit: BoxFit.contain))),
      );

  @override
  Widget build(BuildContext context) {
    final photos = ref.watch(newProductPhotosProvider);
    final video = ref.watch(newProductVideoProvider);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(photos.isEmpty ? 'Photos *' : 'Photos * (${photos.length}/$maxListingPhotos)', style: tpSt(12.5, w: FontWeight.w600)),
        const SizedBox(height: 2),
        Text('$minListingPhotos au minimum, $maxListingPhotos au maximum. La première sert de couverture. JPG, PNG ou WebP, 5 Mo chacune.', style: tpSt(11.5, c: tpGrey, h: 1.4)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (var i = 0; i < photos.length; i++)
            SizedBox(
              width: 82,
              height: 82,
              child: Stack(fit: StackFit.expand, children: [
                GestureDetector(onTap: () => _view(photos[i]), child: ClipRRect(borderRadius: BorderRadius.circular(16), child: Image.memory(photos[i].bytes, fit: BoxFit.cover))),
                _removeDot('Retirer la photo ${i + 1}', () => ref.read(newProductPhotosProvider.notifier).set([...photos]..removeAt(i))),
              ]),
            ),
          if (photos.length < maxListingPhotos) _addTile('Ajouter des photos', Icons.add_a_photo_outlined, _photos),
        ]),
        const SizedBox(height: 14),
        Text('Vidéo du produit *', style: tpSt(12.5, w: FontWeight.w600)),
        const SizedBox(height: 2),
        Text('3 minutes au maximum, MP4 ou WebM, 30 Mo au maximum.', style: tpSt(11.5, c: tpGrey, h: 1.4)),
        const SizedBox(height: 8),
        if (video == null)
          loadingVideo ? const SizedBox(height: 82, child: Center(child: CircularProgressIndicator(strokeWidth: 2))) : _addTile('Ajouter une vidéo', Icons.videocam_outlined, _video, wide: true)
        else
          Container(
            height: 200,
            width: double.infinity,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(16)),
            child: Stack(fit: StackFit.expand, children: [
              VideoPreview(video.path, key: ValueKey(video.path)),
              _removeDot('Retirer la vidéo', () => ref.read(newProductVideoProvider.notifier).set(null)),
            ]),
          ),
        if (error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(error!, style: tpSt(12.5, w: FontWeight.w600, c: tpRed))),
      ]),
    );
  }
}

class NewProductPhotos extends Notifier<List<PickedPhoto>> {
  @override
  List<PickedPhoto> build() => const [];
  void set(List<PickedPhoto> v) => state = v;
  void clear() => state = const [];
}

final newProductPhotosProvider = NotifierProvider<NewProductPhotos, List<PickedPhoto>>(NewProductPhotos.new);

const newProductKeys = ['np_title', 'np_price', 'np_cat', 'np_stock', 'np_desc', 'np_sup'];

/// Vide le formulaire (valeurs, erreurs, photos) : sans cela, l'état global gardait la description de l'annonce précédente.
void resetNewProduct(WidgetRef ref) {
  ref.read(formProvider.notifier).clear(newProductKeys);
  ref.read(errorsProvider.notifier).clear();
  ref.read(newProductPhotosProvider.notifier).clear();
  ref.read(newProductVideoProvider.notifier).set(null);
}

/// Élément invisible posé dans l'écran : remet le formulaire à zéro à son ouverture.
class NewProductReset extends ConsumerStatefulWidget {
  const NewProductReset({super.key});
  @override
  ConsumerState<NewProductReset> createState() => _NewProductResetState();
}

class _NewProductResetState extends ConsumerState<NewProductReset> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) resetNewProduct(ref);
    });
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

/// Libellé sous « Ajouter des photos ».
class NewProductPhotoCount extends ConsumerWidget {
  const NewProductPhotoCount({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final n = ref.watch(newProductPhotosProvider).length;
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(n == 0 ? 'Jusqu’à $maxListingPhotos photos · JPG, PNG, WebP · 5 Mo max' : '$n photo${n > 1 ? 's' : ''} sur $maxListingPhotos · touchez pour gérer', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(inherit: false, fontFamily: 'PlusJakartaSans', fontSize: 11.5, color: Color(0xFF57545F), textBaseline: TextBaseline.alphabetic)),
    );
  }
}

/// Fenêtre de gestion des photos : aperçu, retrait, ajout (plusieurs à la fois).
Future<void> managePhotos(BuildContext context, WidgetRef ref) async {
  String? error;
  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(builder: (ctx, set) {
      final photos = ref.read(newProductPhotosProvider);
      Future<void> add() async {
        try {
          final picked = await ImagePicker().pickMultiImage(maxWidth: 1600, imageQuality: 85);
          if (picked.isEmpty) return;
          final next = [...ref.read(newProductPhotosProvider)];
          String? err;
          for (final x in picked) {
            if (next.length >= maxListingPhotos) {
              err = '$maxListingPhotos photos au maximum.';
              break;
            }
            final n = x.name.toLowerCase();
            final mime = x.mimeType ?? (n.endsWith('.png') ? 'image/png' : (n.endsWith('.webp') ? 'image/webp' : 'image/jpeg'));
            if (!const ['image/jpeg', 'image/png', 'image/webp'].contains(mime)) {
              err = 'Format accepté : JPEG, PNG ou WebP.';
              continue;
            }
            final bytes = await x.readAsBytes();
            if (bytes.length > maxPhotoBytes) {
              err = 'Photo trop lourde (5 Mo maximum).';
              continue;
            }
            next.add(PickedPhoto(bytes, x.name, mime));
          }
          ref.read(newProductPhotosProvider.notifier).set(next);
          set(() => error = err);
        } catch (_) {
          set(() => error = 'Impossible d’ajouter cette photo.');
        }
      }

      const st = TextStyle(inherit: false, fontFamily: 'PlusJakartaSans', fontSize: 13.5, color: Color(0xFF111015), textBaseline: TextBaseline.alphabetic);
      return AlertDialog(
        backgroundColor: Colors.white,
        title: Text('Photos du produit (${photos.length}/$maxListingPhotos)', style: st.copyWith(fontSize: 16, fontWeight: FontWeight.w700)),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('La première photo sert de couverture. Les photos sont envoyées quand vous enregistrez le produit.', style: st.copyWith(fontSize: 12, color: const Color(0xFF57545F))),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (var i = 0; i < photos.length; i++)
                Stack(clipBehavior: Clip.none, children: [
                  ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.memory(photos[i].bytes, width: 72, height: 72, fit: BoxFit.cover)),
                  Positioned(
                    right: -6,
                    top: -6,
                    child: Semantics(
                      button: true,
                      label: 'Retirer la photo ${i + 1}',
                      child: GestureDetector(
                        onTap: () {
                          ref.read(newProductPhotosProvider.notifier).set([...photos]..removeAt(i));
                          set(() => error = null);
                        },
                        child: Container(width: 26, height: 26, alignment: Alignment.center, decoration: const BoxDecoration(color: Color(0xFF111015), shape: BoxShape.circle), child: const Icon(Icons.close, size: 15, color: Colors.white)),
                      ),
                    ),
                  ),
                ]),
              if (photos.length < maxListingPhotos)
                Semantics(button: true, label: 'Ajouter des photos', child: GestureDetector(onTap: add, child: Container(width: 72, height: 72, alignment: Alignment.center, decoration: BoxDecoration(color: const Color(0xFFF1EEFB), borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.add_a_photo_outlined, color: Color(0xFF6D4AFF))))),
            ]),
            if (error != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(error!, style: st.copyWith(color: const Color(0xFFD64545), fontSize: 12.5, fontWeight: FontWeight.w600))),
          ]),
        ),
        actions: [TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text('Terminé', style: st))],
      );
    }),
  );
}

/// Envoie la vidéo choisie et la rattache à l'annonce ; renvoie le message d'erreur éventuel.
Future<String?> uploadListingVideo(String listingId, PickedVideo v) async {
  final r = await Backend.uploadPublic('listing-videos', listingId, v.bytes, v.name, v.mime);
  if (r.error != null) return r.error;
  return Backend.updateListing(listingId, {'video_url': r.url});
}

/// Envoie les photos choisies vers l'annonce créée ; renvoie le nombre de photos qui n'ont pas pu partir.
Future<int> uploadPickedPhotos(String listingId, List<PickedPhoto> photos) async {
  var current = <String>[];
  var failed = 0;
  for (final p in photos) {
    final r = await Backend.addListingImage(listingId, current, p.bytes, p.name, p.mime);
    if (r.error != null) {
      failed++;
    } else {
      current = r.images;
    }
  }
  return failed;
}
