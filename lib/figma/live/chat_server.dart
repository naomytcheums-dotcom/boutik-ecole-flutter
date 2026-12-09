import '../gdata.dart' show gNetImage;
import 'dart:async';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart' hide Text;
import '../i18n.dart' show Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:record/record.dart';

import '../gen.dart';
import 'backend.dart';
import 'messages.dart';
import 'retry_note.dart';
import 'share.dart';
import 'translate_message.dart';

/// Conversation réelle (écrans 53 et 54) : messages texte, photos, fichiers et vocaux enregistrés sur le serveur.
/// Les pièces jointes sont dans un stockage privé : seuls les deux participants obtiennent un lien temporaire.
class SMsg {
  const SMsg({required this.id, required this.mine, required this.time, required this.kind, required this.body, this.path, this.name, this.size, this.status = 'ok', this.retry, this.at});
  final String id, time, kind, body;
  final bool mine;
  final String? path, name;
  final int? size;
  final String status; // ok · sending · failed
  final VoidCallback? retry;
  final DateTime? at;
}

TextStyle _st(double s, {FontWeight w = FontWeight.w400, Color c = const Color(0xFF111015)}) =>
    TextStyle(inherit: false, fontFamily: 'PlusJakartaSans', fontSize: s, fontWeight: w, color: c, textBaseline: TextBaseline.alphabetic);

const _mimes = {
  'png': 'image/png',
  'jpg': 'image/jpeg',
  'jpeg': 'image/jpeg',
  'webp': 'image/webp',
  'pdf': 'application/pdf',
  'txt': 'text/plain',
  'docx': 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
  'xlsx': 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
};

String? mimeOf(String name) => _mimes[name.split('.').last.toLowerCase()];

class ServerChatPanel extends ConsumerStatefulWidget {
  const ServerChatPanel({super.key, this.wide = false});

  /// Tablette et ordinateur : le panneau remplit la place reçue au lieu des positions de la maquette du téléphone.
  final bool wide;
  @override
  ConsumerState<ServerChatPanel> createState() => _ServerChatPanelState();
}

class _ServerChatPanelState extends ConsumerState<ServerChatPanel> {
  final c = TextEditingController();
  final scroll = ScrollController();
  List<SMsg> msgs = const [];
  final List<SMsg> pending = [];
  Timer? _poll;
  String _cid = '';
  bool loading = true;
  bool loadFailed = false;
  DateTime? _otherRead;
  String _otherId = '';
  bool _blocked = false;
  int _limit = 100;
  bool _hasMore = false;
  bool _keepScroll = false;
  AudioRecorder? _rec;
  AudioRecorder get rec => _rec ??= AudioRecorder();
  bool recording = false;
  DateTime? started;
  final _urls = <String, Future<String?>>{};

  @override
  void initState() {
    super.initState();
    _poll = Timer.periodic(const Duration(seconds: 4), (_) => _load());
    Future.microtask(_load);
  }

  @override
  void dispose() {
    _poll?.cancel();
    c.dispose();
    scroll.dispose();
    _rec?.dispose();
    super.dispose();
  }

  String _time(String iso) {
    final d = DateTime.tryParse(iso)?.toLocal();
    return d == null ? '' : '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }

  Future<String?> _url(String path) => _urls.putIfAbsent(path, () => Backend.chatFileUrl(path));

  Future<void> _load() async {
    final cid = ref.read(selectedConversationProvider);
    if (cid.isNotEmpty && _cid.isNotEmpty && cid != _cid) _limit = 100;
    if (cid.isEmpty) {
      if (mounted && loading) setState(() => loading = false);
      return;
    }
    final rows = await Backend.messagesOrNull(cid, limit: _limit);
    if (rows == null) {
      // lecture échouée : le fil déjà affiché est conservé
      if (mounted) {
        setState(() {
          loading = false;
          loadFailed = true;
        });
      }
      return;
    }
    final parts = await Backend.rows('conversation_participants', 'user_id,last_read_at', eq: {'conversation_id': cid});
    final bl = await Backend.rows('user_blocks', 'blocked_id');
    if (!mounted) return;
    final me = Backend.currentUserId;
    DateTime? otherRead;
    var otherId = '';
    for (final x in parts.rows) {
      if ('${x['user_id']}' == me) continue;
      otherId = '${x['user_id']}';
      final d = DateTime.tryParse('${x['last_read_at']}');
      if (d != null && (otherRead == null || d.isAfter(otherRead))) otherRead = d;
    }
    _otherRead = otherRead;
    _otherId = otherId;
    _blocked = bl.rows.any((x) => '${x['blocked_id']}' == otherId);
    final grew = rows.length != msgs.length || cid != _cid;
    final older = _keepScroll;
    _keepScroll = false;
    setState(() {
      _cid = cid;
      loading = false;
      loadFailed = false;
      _hasMore = rows.length >= _limit;
      msgs = [
        for (final r in rows)
          SMsg(
            id: '${r['id']}',
            mine: r['sender_id'] == me,
            time: _time((r['created_at'] ?? '').toString()),
            kind: (r['kind'] ?? 'text').toString(),
            body: (r['body'] ?? '').toString(),
            path: r['attachment_path']?.toString(),
            name: r['attachment_name']?.toString(),
            size: (r['attachment_size'] as num?)?.toInt(),
            at: DateTime.tryParse((r['created_at'] ?? '').toString()),
          ),
      ];
    });
    if (grew && !older) {
      Backend.markConversationRead(cid).then((_) => ref.read(conversationsProvider.notifier).refresh());
      _toEnd();
    }
  }

  /// Charge les 100 messages précédents sans quitter la position de lecture.
  Future<void> _loadOlder() async {
    _limit += 100;
    _keepScroll = true;
    await _load();
  }

  Future<void> _menu(String v, String cid) async {
    if (v == 'archive') {
      final on = !(ref.read(archivedConversationsProvider).asData?.value.contains(cid) ?? false);
      final r = await Backend.rpc('conversation_archive', {'p_conversation': cid, 'p_on': on});
      if (!mounted) return;
      if (r.error != null) {
        gToast(context, Backend.userMessage(r.error!));
        return;
      }
      ref.invalidate(archivedConversationsProvider);
      gToast(context, on ? 'Conversation archivée : un nouveau message la fera revenir.' : 'Conversation désarchivée.');
      return;
    }
    if (v == 'block') {
      if (_otherId.isEmpty) return;
      final r = await Backend.rpc('block_user', {'p_user': _otherId, 'p_block': !_blocked});
      if (!mounted) return;
      if (r.error != null) {
        gToast(context, Backend.userMessage(r.error!));
        return;
      }
      gToast(context, _blocked ? 'Personne débloquée.' : 'Personne bloquée.');
      await _load();
    } else {
      final t = TextEditingController();
      final ok = await showDialog<bool>(context: context, builder: (d) => AlertDialog(title: const Text('Signaler la conversation'), content: TextField(controller: t, maxLines: 3, decoration: const InputDecoration(hintText: 'Que s’est-il passé ?')), actions: [TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Annuler')), TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('Signaler'))]));
      if (ok != true || !mounted) return;
      final r = await Backend.rpc('report_conversation', {'p_conversation': cid, 'p_reason': t.text});
      if (!mounted) return;
      gToast(context, r.error != null ? Backend.userMessage(r.error!) : 'Signalement transmis à la modération.');
    }
  }

  void _toEnd() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (scroll.hasClients) scroll.jumpTo(scroll.position.maxScrollExtent + 80);
      });

  /// Envois récents (messages de cette session) : au-delà de 18 par minute, l'envoi est suspendu côté application avant même que le serveur refuse.
  final List<DateTime> _sent = [];
  DateTime? _coolUntil;

  /// Vrai quand l'envoi doit attendre ; annonce alors le délai restant.
  bool _throttled() {
    final now = DateTime.now();
    _sent.removeWhere((d) => now.difference(d).inSeconds >= 60);
    final cool = _coolUntil;
    if (cool != null && now.isBefore(cool)) {
      gToast(context, 'Vous envoyez trop vite : patientez ${cool.difference(now).inSeconds + 1} s avant le prochain message.');
      return true;
    }
    if (_sent.length >= 18) {
      _coolUntil = _sent.first.add(const Duration(seconds: 60));
      gToast(context, 'Vous envoyez trop vite : patientez quelques secondes avant le prochain message.');
      return true;
    }
    _sent.add(now);
    return false;
  }

  /// Envoi avec état visible : « Envoi… », puis disparition si réussi, ou « Échec · réessayer ».
  Future<void> _run(SMsg draft, Future<String?> Function() send) async {
    setState(() => pending.add(draft));
    _toEnd();
    final err = await send();
    if (!mounted) return;
    setState(() => pending.removeWhere((p) => p.id == draft.id));
    if (err == null) {
      GSound.play('pop');
      await _load();
      return;
    }
    if (err.contains('trop de messages')) _coolUntil = DateTime.now().add(const Duration(seconds: 20));
    final failed = SMsg(id: draft.id, mine: true, time: draft.time, kind: draft.kind, body: draft.body, name: draft.name, status: 'failed', retry: () {
      setState(() => pending.removeWhere((p) => p.id == draft.id));
      _run(draft, send);
    });
    setState(() => pending.add(failed));
    gToast(context, 'Message non envoyé : $err');
    _toEnd();
  }

  void _sendText() {
    final t = c.text.trim();
    final cid = ref.read(selectedConversationProvider);
    if (t.isEmpty || cid.isEmpty) return;
    if (t.length > 4000) return gToast(context, 'Message trop long : ${t.length} caractères saisis, 4 000 au maximum. Raccourcissez-le ou envoyez-le en deux messages.');
    if (_throttled()) return;
    c.clear();
    setState(() {});
    _run(SMsg(id: 'p${DateTime.now().microsecondsSinceEpoch}', mine: true, time: '', kind: 'text', body: t, status: 'sending'), () => Backend.sendMessage(cid, t));
  }

  void _sendFile(String kind, Uint8List bytes, String name, String mime) {
    final cid = ref.read(selectedConversationProvider);
    if (cid.isEmpty) return;
    if (bytes.length > 10 * 1024 * 1024) {
      gToast(context, 'Fichier trop volumineux (10 Mo maximum).');
      return;
    }
    if (_throttled()) return;
    final label = kind == 'image' ? 'Photo' : (kind == 'voice' ? 'Message vocal' : name);
    _run(SMsg(id: 'p${DateTime.now().microsecondsSinceEpoch}', mine: true, time: '', kind: kind, body: label, name: name, status: 'sending'),
        () => Backend.sendAttachment(cid, kind, bytes, name, mime, label));
  }

  Future<void> _pickImage(ImageSource src) async {
    try {
      final x = await ImagePicker().pickImage(source: src, maxWidth: 1600, imageQuality: 80);
      if (x == null) return;
      final mime = x.mimeType ?? mimeOf(x.name) ?? 'image/jpeg';
      if (!mime.startsWith('image/')) return gToast(context, 'Format d’image non pris en charge.');
      _sendFile('image', await x.readAsBytes(), x.name, mime);
    } catch (_) {
      if (mounted) gToast(context, src == ImageSource.camera ? 'Appareil photo indisponible sur cet appareil.' : 'Impossible d’ouvrir la galerie.');
    }
  }

  Future<void> _pickFile() async {
    try {
      final r = await FilePicker.pickFiles();
      if (r.isEmpty) return;
      final f = r.first;
      final mime = mimeOf(f.name);
      if (mime == null) return gToast(context, 'Type de fichier non pris en charge (images, PDF, Word, Excel, texte).');
      final bytes = await f.readAsBytes();
      _sendFile(mime.startsWith('image/') ? 'image' : 'file', bytes, f.name, mime);
    } catch (_) {
      if (mounted) gToast(context, 'Impossible d’ouvrir les fichiers.');
    }
  }

  Future<void> _toggleVoice() async {
    if (recording) {
      final path = await rec.stop();
      setState(() => recording = false);
      GSound.play('mic_stop');
      if (path == null) return;
      final secs = DateTime.now().difference(started ?? DateTime.now()).inSeconds;
      try {
        final bytes = await XFile(path).readAsBytes();
        _sendFile('voice', bytes, 'vocal_${secs}s.${kIsWeb ? 'webm' : 'm4a'}', kIsWeb ? 'audio/webm' : 'audio/mp4');
      } catch (_) {
        if (mounted) gToast(context, 'Enregistrement illisible.');
      }
      return;
    }
    try {
      if (!await rec.hasPermission()) {
        if (mounted) gToast(context, 'Autorisez le micro pour enregistrer un message vocal.');
        return;
      }
      await rec.start(RecordConfig(encoder: kIsWeb ? AudioEncoder.opus : AudioEncoder.aacLc), path: 'voice_${DateTime.now().millisecondsSinceEpoch}.${kIsWeb ? 'webm' : 'm4a'}');
      started = DateTime.now();
      GSound.play('mic_start');
      setState(() => recording = true);
    } catch (_) {
      if (mounted) gToast(context, 'Micro indisponible sur cet appareil.');
    }
  }

  void _attachMenu() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFFF7F5FB),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const SizedBox(height: 8),
          for (final (icon, label, act) in <(IconData, String, VoidCallback)>[
            (Icons.photo_library_outlined, 'Photo depuis la galerie', () => _pickImage(ImageSource.gallery)),
            (Icons.photo_camera_outlined, 'Prendre une photo', () => _pickImage(ImageSource.camera)),
            (Icons.attach_file_rounded, 'Joindre un fichier (10 Mo max)', _pickFile),
          ])
            ListTile(
              leading: Icon(icon, color: const Color(0xFF111015)),
              title: Text(label, style: _st(14, w: FontWeight.w600)),
              onTap: () {
                Navigator.pop(ctx);
                act();
              },
            ),
          const SizedBox(height: 8),
        ]),
      ),
    );
  }

  Widget _bubble(SMsg m) {
    final fg = m.mine ? Colors.white : const Color(0xFF111015);
    Widget body;
    switch (m.kind) {
      case 'image':
        body = m.path == null
            ? Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.image_outlined, color: fg, size: 20), const SizedBox(width: 8), Text('Photo', style: _st(12.5, c: fg, w: FontWeight.w600))])
            : FutureBuilder<String?>(
                future: _url(m.path!),
                builder: (_, s) => s.data == null
                    ? SizedBox(width: 200, height: 120, child: Center(child: Text(s.connectionState == ConnectionState.done ? 'Photo indisponible' : 'Chargement…', style: _st(11.5, c: fg))))
                    : GestureDetector(onTap: () => openUrl(context, s.data!), child: ClipRRect(borderRadius: BorderRadius.circular(14), child: gNetImage(s.data!, width: 200, fit: BoxFit.cover, errorBuilder: (_, _, _) => SizedBox(width: 200, height: 80, child: Center(child: Text('Photo indisponible', style: _st(11.5, c: fg))))))),
              );
      case 'file':
        body = GestureDetector(
          onTap: m.path == null ? null : () async {
            final u = await _url(m.path!);
            if (u != null && mounted) openUrl(context, u);
          },
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.insert_drive_file_outlined, color: fg, size: 20),
            const SizedBox(width: 8),
            Flexible(child: Text(m.name ?? m.body, style: _st(12.5, c: fg, w: FontWeight.w600), overflow: TextOverflow.ellipsis)),
          ]),
        );
      case 'voice':
        body = m.path == null ? Text('Message vocal', style: _st(12.5, c: fg)) : _VoiceTile(url: _url(m.path!), fg: fg, label: m.name ?? 'Message vocal');
      default:
        body = Text(m.body, style: _st(12.5, c: fg).copyWith(height: 1.45));
    }
    final sending = m.status == 'sending';
    final failed = m.status == 'failed';
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Opacity(
        opacity: sending ? 0.55 : 1,
        child: Column(crossAxisAlignment: m.mine ? CrossAxisAlignment.end : CrossAxisAlignment.start, children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 250),
            child: Container(
              padding: m.kind == 'image' && m.path != null ? const EdgeInsets.all(4) : const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: failed ? const Color(0xFFFDE6E7) : (m.mine ? const Color(0xFF111015) : Colors.white),
                borderRadius: BorderRadius.circular(18),
                boxShadow: m.mine ? null : const [BoxShadow(color: Color(0x12403366), offset: Offset(0, 6), blurRadius: 18)],
              ),
              child: failed ? DefaultTextStyle.merge(style: const TextStyle(color: Color(0xFF111015)), child: body) : body,
            ),
          ),
          if (translatableMessageId(id: m.id, kind: m.kind, mine: m.mine, status: m.status) case final tid?) TranslateMessageButton(key: ValueKey('translate-${m.id}'), messageId: tid),
          const SizedBox(height: 3),
          if (failed)
            GestureDetector(onTap: m.retry, child: Text('Échec de l’envoi · Réessayer', style: _st(10.5, c: const Color(0xFFD64545), w: FontWeight.w600)))
          else
            Text(sending ? 'Envoi…' : (m.mine && m.at != null ? '${m.time}  ${_otherRead != null && !_otherRead!.isBefore(m.at!) ? '✓✓ Lu' : '✓ Envoyé'}' : m.time), style: _st(10, c: (m.mine && m.at != null && _otherRead != null && !_otherRead!.isBefore(m.at!)) ? const Color(0xFF1F9D6B) : const Color(0xFF8793A5))),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cid = ref.watch(selectedConversationProvider);
    if (cid.isEmpty) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(40, 240, 40, 0),
        child: Align(alignment: Alignment.topCenter, child: Text('Choisissez une conversation dans « Messages », ou touchez « Contacter le vendeur » depuis une commande.', textAlign: TextAlign.center, style: _st(13, w: FontWeight.w500, c: const Color(0xFF57545F)).copyWith(height: 1.5))),
      );
    }
    final all = [...msgs, ...pending];
    final hasText = c.text.trim().isNotEmpty;
    final menu = PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert, size: 22),
          iconSize: 24,
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          tooltip: 'Plus',
          onSelected: (v) => _menu(v, cid),
          itemBuilder: (_) => [
            PopupMenuItem(value: 'block', child: Text(_blocked ? 'Débloquer cette personne' : 'Bloquer cette personne')),
            const PopupMenuItem(value: 'report', child: Text('Signaler la conversation')),
            PopupMenuItem(value: 'archive', child: Text((ref.read(archivedConversationsProvider).asData?.value.contains(cid) ?? false) ? 'Désarchiver la conversation' : 'Archiver la conversation')),
          ],
        );
    final bloque = Text('Vous avez bloqué cette personne : elle ne peut plus vous écrire et vous ne pouvez plus lui écrire.', style: _st(11.5, c: const Color(0xFFD64545), w: FontWeight.w600));
    final perdue = GestureDetector(behavior: HitTestBehavior.opaque, onTap: _load, child: Text('Connexion perdue : les derniers messages peuvent manquer. Touchez pour réessayer.', maxLines: 2, overflow: TextOverflow.ellipsis, style: _st(11.5, c: const Color(0xFFB42318), w: FontWeight.w600)));
    final enregistre = Text('● Enregistrement… touchez le micro pour envoyer', style: _st(12, c: const Color(0xFFD64545), w: FontWeight.w600));
    final messages = loading && all.isEmpty
            ? Center(child: Text('Chargement…', style: _st(13, w: FontWeight.w500, c: const Color(0xFF57545F))))
            : all.isEmpty && loadFailed
                ? RetryNote(message: 'Les messages ne peuvent pas être chargés pour le moment. Vérifiez votre connexion.', onRetry: _load)
            : all.isEmpty
                ? Center(child: Text('Aucun message pour le moment.', style: _st(13, w: FontWeight.w500, c: const Color(0xFF57545F))))
                : ListView.builder(controller: scroll, padding: const EdgeInsets.fromLTRB(24, 6, 24, 20), itemCount: all.length + (_hasMore ? 1 : 0), itemBuilder: (_, i) {
                    if (_hasMore && i == 0) {
                      return Padding(padding: const EdgeInsets.only(bottom: 12), child: Center(child: TextButton(onPressed: _loadOlder, child: Text('Charger les messages précédents', style: _st(12, w: FontWeight.w600, c: const Color(0xFF6D4AFF))))));
                    }
                    return _bubble(all[_hasMore ? i - 1 : i]);
                  });
    final saisie = Row(children: [
          Semantics(
            button: true,
            label: 'Joindre un fichier',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _attachMenu,
              child: SizedBox(width: 48, height: 48, child: Center(child: Container(width: 38, height: 38, alignment: Alignment.center, decoration: const BoxDecoration(color: Color(0xFFF1EEFB), shape: BoxShape.circle), child: const Icon(Icons.add_rounded, size: 22, color: Color(0xFF111015))))),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: c,
              style: _st(13),
              minLines: 1,
              maxLines: 3,
              textInputAction: TextInputAction.send,
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => _sendText(),
              cursorColor: const Color(0xFF6A4DFF),
              decoration: InputDecoration(isCollapsed: true, filled: false, border: InputBorder.none, enabledBorder: InputBorder.none, focusedBorder: InputBorder.none, hintText: 'Écrire un message…', hintStyle: _st(13, c: const Color(0xFF57545F))),
            ),
          ),
          const SizedBox(width: 6),
          Semantics(
            button: true,
            label: hasText ? 'Envoyer le message' : (recording ? 'Arrêter et envoyer le vocal' : 'Enregistrer un vocal'),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: hasText ? _sendText : _toggleVoice,
              child: SizedBox(
                width: 48,
                height: 48,
                child: Center(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: recording ? const Color(0xFFD64545) : const Color(0xFF111015), shape: BoxShape.circle),
                    child: Icon(hasText ? Icons.arrow_upward_rounded : (recording ? Icons.stop_rounded : Icons.mic_none_rounded), size: 20, color: Colors.white),
                  ),
                ),
              ),
            ),
          ),
        ]);
    if (widget.wide) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Align(alignment: Alignment.centerRight, child: menu),
        if (_blocked) Padding(padding: const EdgeInsets.symmetric(horizontal: 24), child: bloque),
        if (loadFailed && all.isNotEmpty) Padding(padding: const EdgeInsets.symmetric(horizontal: 24), child: perdue),
        Expanded(child: messages),
        if (recording) Padding(padding: const EdgeInsets.symmetric(horizontal: 24), child: enregistre),
        Container(margin: const EdgeInsets.fromLTRB(16, 8, 16, 12), padding: const EdgeInsets.symmetric(horizontal: 8), constraints: const BoxConstraints(minHeight: 56), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(28), border: Border.all(color: const Color(0xFFE3DFEC))), child: saisie),
      ]);
    }
    return Stack(children: [
      Positioned(left: 330, top: 60, child: menu),
      if (_blocked) Positioned(left: 24, top: 150, width: 342, child: bloque),
      if (loadFailed && all.isNotEmpty) Positioned(left: 24, top: 160, width: 342, height: 30, child: perdue),
      Positioned(left: 0, top: 190, width: 390, height: 540, child: messages),
      if (recording) Positioned(left: 24, top: 716, width: 342, child: enregistre),
      Positioned(left: 24, top: 748, width: 342, height: 56, child: saisie),
    ]);
  }
}

class _VoiceTile extends StatefulWidget {
  const _VoiceTile({required this.url, required this.fg, required this.label});
  final Future<String?> url;
  final Color fg;
  final String label;
  @override
  State<_VoiceTile> createState() => _VoiceTileState();
}

class _VoiceTileState extends State<_VoiceTile> {
  AudioPlayer? _p;
  bool playing = false;

  @override
  void dispose() {
    _p?.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    final p = _p ??= AudioPlayer()..onPlayerComplete.listen((_) => mounted ? setState(() => playing = false) : null);
    if (playing) {
      await p.pause();
      setState(() => playing = false);
      return;
    }
    final u = await widget.url;
    if (u == null) {
      if (mounted) gToast(context, 'Message vocal indisponible.');
      return;
    }
    await p.play(UrlSource(u));
    if (mounted) setState(() => playing = true);
  }

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: playing ? 'Mettre le vocal en pause' : 'Écouter le vocal',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _toggle,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(playing ? Icons.pause_circle_filled_rounded : Icons.play_circle_fill_rounded, color: widget.fg, size: 28),
              const SizedBox(width: 8),
              Text('Message vocal', style: _st(12.5, c: widget.fg, w: FontWeight.w600)),
            ]),
          ),
        ),
      );
}
