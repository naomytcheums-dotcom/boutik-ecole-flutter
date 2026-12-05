import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';

import '../gdata.dart' show gNetImage;
import '../gen.dart' show gAlert;
import '../i18n.dart' show Text;
import 'auth.dart';
import 'backend.dart';
import 'circle_feed.dart' show purgeReplacedPostMedia;
import 'media_access.dart';
import 'social_posts.dart' show uploadPostMedia;

/// Les trois cadres derrière le cercle photo d'un profil (écran 10 : étudiant, organisation, entreprise, personne consultée).
/// Un seul composant pour tous les profils : le média téléversé est toujours recadré au format du cadre (comme la couverture d'une page
/// Facebook : le fichier original est conservé tel quel sur le serveur, seul l'affichage est recadré, au centre).

const _grey = Color(0xFF57545F);
const _ink = Color(0xFF111015);
const _violet = Color(0xFF5A3FE0);
const _frameRadius = BorderRadius.all(Radius.circular(26));

typedef CoverMap = Map<int, ({String path, String kind})>;

/// Couvertures d'une personne ([userId] vide : les miennes), relues du serveur à chaque ouverture du profil. Une erreur est une erreur :
/// elle n'est jamais présentée comme « aucune couverture » (le cadre propose alors « Réessayer »).
final profileCoversProvider = FutureProvider.autoDispose.family<CoverMap, String>((ref, userId) async {
  ref.watch(authProvider.select((a) => a.current?.serverId));
  if (!Backend.ready) return const {};
  final r = await Backend.rpc('profile_covers_get', {if (userId.isNotEmpty) 'p_user': userId});
  if (r.error != null) throw StateError(r.error!);
  if (r.data is! List) throw StateError('Réponse inattendue du serveur.');
  final covers = <int, ({String path, String kind})>{
    for (final x in r.data as List)
      if (x is Map && x['slot'] is num) (x['slot'] as num).toInt(): (path: '${x['path']}', kind: '${x['kind']}'),
  };
  // Prépare l'adresse de lecture (URL signée si le fichier est dans le compartiment privé) avant l'affichage.
  if (covers.isNotEmpty) await MediaAccess.warm([for (final c in covers.values) c.path]);
  return covers;
}, retry: (n, _) => n < 2 ? Duration(seconds: 3 * (n + 1)) : null);

/// Image ou vidéo dans un cadre : toujours recadrée pour remplir le cadre (aucune bande vide, aucune déformation).
class CoverMedia extends StatelessWidget {
  const CoverMedia({super.key, required this.url, required this.video, this.interactive = true, this.focus = Alignment.center});
  final String url;
  final bool video;

  /// Vidéo : le toucher met en pause / relance la lecture.
  final bool interactive;

  /// Point du média qui reste visible quand le cadre en coupe une partie (centre par défaut).
  final Alignment focus;

  @override
  Widget build(BuildContext context) {
    if (video) return CoverVideo(url: url, interactive: interactive, focus: focus);
    return SizedBox.expand(
      child: gNetImage(
        url,
        fit: BoxFit.cover,
        alignment: focus,
        gaplessPlayback: true,
        loadingBuilder: (_, child, p) => p == null ? child : const ColoredBox(color: Color(0xFFEDE9F6)),
        errorBuilder: (_, _, _) => const ColoredBox(color: Color(0xFFEDE9F6), child: Center(child: Icon(Icons.broken_image_outlined, color: _grey, size: 26))),
      ),
    );
  }
}

/// Vidéo d'un cadre : lecture automatique, en boucle et SANS son (obligatoire pour démarrer seule sur un navigateur) ; l'icône du son
/// l'active ou le coupe. Le cadre recadre la vidéo (remplissage), il ne la déforme pas.
class CoverVideo extends StatefulWidget {
  const CoverVideo({super.key, required this.url, this.interactive = true, this.focus = Alignment.center});
  final String url;
  final bool interactive;
  final Alignment focus;

  @override
  State<CoverVideo> createState() => _CoverVideoState();
}

class _CoverVideoState extends State<CoverVideo> {
  VideoPlayerController? _c;
  bool _failed = false, _sound = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void didUpdateWidget(CoverVideo old) {
    super.didUpdateWidget(old);
    if (old.url != widget.url) {
      _c?.dispose();
      _c = null;
      _start();
    }
  }

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    if (mounted) setState(() => _failed = false);
    final c = VideoPlayerController.networkUrl(Uri.parse(widget.url));
    try {
      await c.initialize();
      await c.setLooping(true);
      await c.setVolume(0);
      await c.play();
      if (!mounted) return await c.dispose();
      setState(() {
        _c = c;
        _sound = false;
      });
    } catch (_) {
      await c.dispose();
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _toggleSound() async {
    final c = _c;
    if (c == null) return;
    final on = !_sound;
    await c.setVolume(on ? 1 : 0);
    if (mounted) setState(() => _sound = on);
  }

  Future<void> _togglePlay() async {
    final c = _c;
    if (c == null) return;
    c.value.isPlaying ? await c.pause() : await c.play();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    if (_failed) {
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _start,
        child: const ColoredBox(
          color: Color(0xFF18171F),
          child: Center(child: Padding(padding: EdgeInsets.all(8), child: Icon(Icons.refresh_rounded, color: Colors.white, size: 28, semanticLabel: 'Vidéo indisponible : réessayer'))),
        ),
      );
    }
    if (c == null || !c.value.isInitialized) {
      return const ColoredBox(color: Color(0xFF18171F), child: Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))));
    }
    final size = c.value.size;
    return Stack(fit: StackFit.expand, children: [
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.interactive ? _togglePlay : null,
        child: ColoredBox(
          color: const Color(0xFF18171F),
          child: FittedBox(
            fit: BoxFit.cover,
            alignment: widget.focus,
            clipBehavior: Clip.hardEdge,
            child: SizedBox(width: size.width <= 0 ? 1 : size.width, height: size.height <= 0 ? 1 : size.height, child: VideoPlayer(c)),
          ),
        ),
      ),
      if (!c.value.isPlaying) const IgnorePointer(child: Center(child: Icon(Icons.play_circle_fill, color: Colors.white, size: 40))),
      Positioned(
        left: 2,
        bottom: 2,
        child: Semantics(
          button: true,
          label: _sound ? 'Couper le son' : 'Activer le son',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _toggleSound,
            child: SizedBox(
              width: 44,
              height: 44,
              child: Center(child: CircleAvatar(radius: 14, backgroundColor: const Color(0x99000000), child: Icon(_sound ? Icons.volume_up_rounded : Icons.volume_off_rounded, color: Colors.white, size: 16))),
            ),
          ),
        ),
      ),
    ]);
  }
}

enum _CoverChoice { photo, video, remove }

/// Menu d'un cadre : photo, vidéo, ou retrait (si le cadre est déjà rempli). Le propriétaire choisit ensuite le fichier.
Future<void> editProfileCover(BuildContext context, WidgetRef ref, int slot, {required bool filled}) async {
  if (!Backend.ready) return;
  if (!await requireLogin(context, ref, 'modifier vos couvertures') || !context.mounted) return;
  final choice = await showModalBottomSheet<_CoverChoice>(
    context: context,
    backgroundColor: Colors.white,
    constraints: const BoxConstraints(maxWidth: 480),
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (c) => SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const SizedBox(height: 14),
        Text('Couverture ${slot + 1}', style: const TextStyle(fontFamily: 'PlusJakartaSans', fontSize: 16, fontWeight: FontWeight.w700, color: _ink)),
        const Padding(
          padding: EdgeInsets.fromLTRB(24, 4, 24, 8),
          child: Text('Le média est recadré automatiquement au format du cadre. Les vidéos se lisent seules, sans le son : touchez l’icône du son pour l’activer.', textAlign: TextAlign.center, style: TextStyle(fontFamily: 'PlusJakartaSans', fontSize: 12, height: 1.4, color: _grey)),
        ),
        ListTile(leading: const Icon(Icons.photo_outlined, color: _violet), title: Text(filled ? 'Remplacer par une photo' : 'Choisir une photo'), onTap: () => Navigator.pop(c, _CoverChoice.photo)),
        ListTile(leading: const Icon(Icons.videocam_outlined, color: _violet), title: Text(filled ? 'Remplacer par une vidéo' : 'Choisir une vidéo'), onTap: () => Navigator.pop(c, _CoverChoice.video)),
        if (filled) ListTile(leading: const Icon(Icons.delete_outline, color: Color(0xFFD92D20)), title: Text('Retirer cette couverture'), onTap: () => Navigator.pop(c, _CoverChoice.remove)),
        const SizedBox(height: 6),
      ]),
    ),
  );
  if (choice == null || !context.mounted) return;
  if (choice == _CoverChoice.remove) return _clearCover(context, ref, slot);
  return _setCover(context, ref, slot, video: choice == _CoverChoice.video);
}

Future<void> _setCover(BuildContext context, WidgetRef ref, int slot, {required bool video}) async {
  final p = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: video ? const ['mp4', 'mov'] : const ['jpg', 'jpeg', 'png', 'webp']);
  if (p.isEmpty || !context.mounted) return;
  final up = await uploadPostMedia(context, p.first);
  if (up == null || !context.mounted) return;
  if ((up.kind == 'video') != video) {
    await Backend.removeFile(MediaAccess.publicBucket, up.path);
    if (context.mounted) await gAlert(context, 'Fichier inattendu', video ? 'Choisissez une vidéo MP4 ou MOV.' : 'Choisissez une photo JPG, PNG ou WebP.');
    return;
  }
  final res = await Backend.rpc('profile_cover_set', {'p_slot': slot, 'p_path': up.path, 'p_kind': up.kind});
  if (!context.mounted) return;
  if (res.error != null) {
    await Backend.removeFile(MediaAccess.publicBucket, up.path);
    if (context.mounted) await gAlert(context, 'Ajout impossible', Backend.userMessage(res.error!));
    return;
  }
  await purgeReplacedPostMedia(res.data);
  ref.invalidate(profileCoversProvider);
}

Future<void> _clearCover(BuildContext context, WidgetRef ref, int slot) async {
  final res = await Backend.rpc('profile_cover_clear', {'p_slot': slot});
  if (!context.mounted) return;
  if (res.error != null) return gAlert(context, 'Suppression impossible', Backend.userMessage(res.error!));
  await purgeReplacedPostMedia(res.data);
  ref.invalidate(profileCoversProvider);
}

/// Un des trois cadres du profil ([slot] 0, 1 ou 2). [userId] : profil d'une autre personne (lecture seule) ; vide : le mien.
class FeaturedVideo extends ConsumerWidget {
  const FeaturedVideo({super.key, required this.slot, this.userId});
  final int slot;
  final String? userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(authProvider.select((a) => a.current?.serverId ?? ''));
    final who = (userId ?? '').isNotEmpty ? userId! : me;
    final mine = who == me;
    if (who.isEmpty) {
      // Personne connectée : cadres vides ; le toucher propose la connexion.
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => editProfileCover(context, ref, slot, filled: false),
        child: Container(
          decoration: BoxDecoration(color: const Color(0x66FFFFFF), borderRadius: _frameRadius, border: Border.all(color: const Color(0xCCFFFFFF), width: 1.2)),
          alignment: Alignment.center,
          child: const Icon(Icons.add_circle_outline, size: 34, color: _grey, semanticLabel: 'Ajouter une photo ou une vidéo'),
        ),
      );
    }
    final async = ref.watch(profileCoversProvider(mine ? '' : who));
    final covers = async.value;
    final c = covers?[slot];

    Widget plain({Widget? child}) => Container(
          decoration: BoxDecoration(color: const Color(0x66FFFFFF), borderRadius: _frameRadius, border: Border.all(color: const Color(0xCCFFFFFF), width: 1.2)),
          alignment: Alignment.center,
          child: child,
        );
    if (covers == null) {
      if (async.hasError) {
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => ref.invalidate(profileCoversProvider),
          child: plain(
            child: const Padding(
              padding: EdgeInsets.all(6),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.refresh_rounded, size: 26, color: _grey, semanticLabel: 'Réessayer'),
                SizedBox(height: 4),
                Text('Couverture indisponible · réessayer', textAlign: TextAlign.center, style: TextStyle(fontFamily: 'PlusJakartaSans', fontSize: 10, color: _grey)),
              ]),
            ),
          ),
        );
      }
      return plain(child: const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2)));
    }
    if (c == null) {
      final box = plain(child: mine ? const Icon(Icons.add_circle_outline, size: 34, color: _grey, semanticLabel: 'Ajouter une photo ou une vidéo') : null);
      return mine ? GestureDetector(behavior: HitTestBehavior.opaque, onTap: () => editProfileCover(context, ref, slot, filled: false), child: box) : box;
    }
    final url = Backend.postMediaUrl(c.path);
    final video = c.kind == 'video';
    return ClipRRect(
      borderRadius: _frameRadius,
      child: Stack(fit: StackFit.expand, children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: mine && !video ? () => editProfileCover(context, ref, slot, filled: true) : null,
          child: CoverMedia(key: ValueKey('cover-$slot-${c.path}'), url: url, video: video),
        ),
        if (mine)
          Positioned(
            top: 2,
            right: 2,
            child: Semantics(
              button: true,
              label: 'Modifier la couverture',
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => editProfileCover(context, ref, slot, filled: true),
                child: const SizedBox(width: 44, height: 44, child: Center(child: CircleAvatar(radius: 14, backgroundColor: Color(0x99000000), child: Icon(Icons.more_horiz, color: Colors.white, size: 18)))),
              ),
            ),
          ),
      ]),
    );
  }
}
