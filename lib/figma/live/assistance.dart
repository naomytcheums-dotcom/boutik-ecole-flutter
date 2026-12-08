import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../gen.dart' show gToast;
import '../i18n.dart' show Text;
import 'auth.dart';
import 'backend.dart';
import 'marche/marche_data.dart';
import 'marche/marche_widgets.dart';
import 'share.dart' show openUrl;

/// Lot 6 : conversation d'assistance « Boutik-École » (épinglée en tête des messages), boîte de l'équipe, badges vérifiables
/// (migration 20261209050000). Tant que le serveur ne connaît pas ces fonctions, rien de tout cela ne s'affiche.

const _supportMimes = {
  'jpg': 'image/jpeg',
  'jpeg': 'image/jpeg',
  'png': 'image/png',
  'webp': 'image/webp',
  'pdf': 'application/pdf',
  'doc': 'application/msword',
  'docx': 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
  'txt': 'text/plain',
};

/// Choix du fichier à joindre (remplacé dans les tests).
Future<PlatformFile?> Function() supportPickFile = () async {
  final r = await FilePicker.pickFiles();
  return r.isEmpty ? null : r.first;
};

String assistanceError(Object? e) => e == 'missing' ? 'L’assistance n’est pas encore installée sur le serveur.' : Backend.userMessage('$e');

Future<Object?> _read(String fn, [Map<String, dynamic> params = const {}]) async {
  final r = await marcheCall(fn, params);
  if (r.error != null) throw Exception(assistanceError(r.error));
  return r.data;
}

List<Map<String, dynamic>> _maps(Object? d) => [for (final x in (d is List ? d : const [])) Map<String, dynamic>.from(x as Map)];

final supportSummaryProvider = FutureProvider.autoDispose<Map<String, dynamic>?>((ref) async {
  final me = ref.watch(authProvider.select((a) => a.current?.serverId));
  if (me == null || me.isEmpty || !Backend.ready) return null;
  final r = await marcheCall('support_chat_summary', const {});
  return r.error == null && r.data is Map ? Map<String, dynamic>.from(r.data as Map) : null;
}, retry: (_, _) => null);

/// Fil d'assistance : `null` pour le sien, l'identifiant d'une personne pour l'équipe.
final supportChatProvider = FutureProvider.autoDispose.family<Map<String, dynamic>, String?>((ref, user) async {
  final d = await _read('support_chat_get', {'p_user': user});
  return Map<String, dynamic>.from(d as Map);
}, retry: (_, _) => null);

final supportInboxProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async => _maps(await _read('support_chat_inbox')), retry: (_, _) => null);

final profileBadgesProvider = FutureProvider.autoDispose.family<List<Map<String, dynamic>>, String>((ref, id) async {
  final r = await marcheCall('profile_badges', {'p_user': id});
  return r.error == null ? _maps(r.data) : const [];
}, retry: (_, _) => null);

String _date(Object? iso) {
  final d = DateTime.tryParse('${iso ?? ''}')?.toLocal();
  if (d == null) return '';
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.day)}/${two(d.month)}/${d.year}';
}

/// Ligne épinglée en tête de la liste des conversations.
class SupportPinnedTile extends ConsumerWidget {
  const SupportPinnedTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(supportSummaryProvider).asData?.value;
    if (s == null) return const SizedBox.shrink();
    final unread = mInt(s['unread']);
    return Material(
      color: const Color(0xFFF4F1FB),
      borderRadius: BorderRadius.circular(14),
      child: ListTile(
        key: const Key('support-pinned'),
        leading: const CircleAvatar(backgroundColor: Color(0xFF111015), child: Icon(Icons.support_agent, color: Colors.white)),
        title: Text('Assistance Boutik-École', style: mst(13.5, w: FontWeight.w700)),
        subtitle: Text('${s['last_body'] ?? 'Une question, un problème ? Écrivez-nous.'}', maxLines: 1, overflow: TextOverflow.ellipsis, style: mst(11.5, c: kGrey)),
        trailing: unread > 0 ? Badge(label: Text('$unread')) : const Icon(Icons.push_pin_outlined, size: 16, color: kGrey),
        onTap: () async {
          await context.push(s['agent'] == true ? '/assistance/equipe' : '/assistance');
          ref.invalidate(supportSummaryProvider);
        },
      ),
    );
  }
}

class SupportChatScreen extends ConsumerStatefulWidget {
  const SupportChatScreen({super.key, this.userId});
  final String? userId;

  @override
  ConsumerState<SupportChatScreen> createState() => _SupportChatState();
}

class _SupportChatState extends ConsumerState<SupportChatScreen> {
  final _c = TextEditingController();
  bool _busy = false;
  PlatformFile? _file;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  String _ext(String name) => name.contains('.') ? name.split('.').last.toLowerCase() : '';

  Future<void> _attach() async {
    try {
      final f = await supportPickFile();
      if (f == null || !mounted) return;
      if (_supportMimes[_ext(f.name)] == null) return gToast(context, 'Fichier non pris en charge : image, PDF, Word ou texte.');
      if ((await f.length() ?? 0) > 10 * 1024 * 1024) {
        if (mounted) gToast(context, 'Fichier trop lourd : 10 Mo au plus.');
        return;
      }
      if (mounted) setState(() => _file = f);
    } catch (_) {
      if (mounted) gToast(context, 'Impossible d’ouvrir les fichiers.');
    }
  }

  Future<void> _send() async {
    final v = _c.text.trim();
    final file = _file;
    if ((v.isEmpty && file == null) || _busy) return;
    setState(() => _busy = true);
    String? path;
    String? error;
    if (file != null) {
      // Le fichier est rangé dans le dossier de la personne concernée : elle seule et l'équipe peuvent le lire.
      path = '${widget.userId ?? Backend.userId}/${DateTime.now().microsecondsSinceEpoch}.${_ext(file.name)}';
      try {
        error = await Backend.uploadFile('support-files', path, await file.readAsBytes(), _supportMimes[_ext(file.name)]!);
      } catch (_) {
        error = 'Fichier illisible.';
      }
    }
    if (error == null) {
      final r = await marcheCall('support_chat_send', {'p_body': v, 'p_user': widget.userId, if (path != null) 'p_path': path, if (path != null) 'p_name': file!.name});
      if (r.error != null) error = assistanceError(r.error);
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (error != null) return gToast(context, error);
    _c.clear();
    setState(() => _file = null);
    ref.invalidate(supportChatProvider(widget.userId));
  }

  Future<void> _open(String path) async {
    final url = await Backend.signedFileUrl('support-files', path);
    if (!mounted) return;
    if (url == null) return gToast(context, 'Fichier momentanément inaccessible.');
    await openUrl(context, url);
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(supportChatProvider(widget.userId));
    return MarchePage(
      title: widget.userId == null ? 'Assistance Boutik-École' : '${async.asData?.value['name'] ?? 'Conversation'}',
      maxWidth: 760,
      child: Column(children: [
        Expanded(
          child: async.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Column(mainAxisSize: MainAxisSize.min, children: [mNote('$e'.replaceFirst('Exception: ', '')), mButton('Réessayer', () => ref.invalidate(supportChatProvider(widget.userId)), dark: false)]),
            data: (d) {
              final messages = _maps(d['messages']);
              if (messages.isEmpty) return mNote('Écrivez-nous : l’équipe vous répond ici, et vous êtes prévenu.');
              return ListView(reverse: true, padding: const EdgeInsets.all(16), children: [
                for (final m in messages.reversed)
                  Align(
                    alignment: m['mine'] == true ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 520),
                      margin: const EdgeInsets.only(top: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: m['mine'] == true ? const Color(0xFF111015) : Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: kLine)),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('${m['body']}', style: mst(13.5, c: m['mine'] == true ? Colors.white : kInk).copyWith(height: 1.4)),
                        if (m['file_path'] != null)
                          TextButton.icon(
                            key: Key('support-file-${m['id']}'),
                            style: TextButton.styleFrom(padding: EdgeInsets.zero, foregroundColor: m['mine'] == true ? Colors.white : kViolet),
                            onPressed: () => _open('${m['file_path']}'),
                            icon: const Icon(Icons.attach_file, size: 16),
                            label: Text('Ouvrir ${m['file_name'] ?? 'la pièce jointe'}', style: mst(12.5, w: FontWeight.w700, c: m['mine'] == true ? Colors.white : kViolet)),
                          ),
                        Text(_date(m['created_at']), style: mst(10.5, c: m['mine'] == true ? Colors.white70 : kGrey)),
                      ]),
                    ),
                  ),
              ]);
            },
          ),
        ),
        if (_file != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: Align(alignment: Alignment.centerLeft, child: InputChip(key: const Key('support-attached'), label: Text(_file!.name, overflow: TextOverflow.ellipsis), onDeleted: _busy ? null : () => setState(() => _file = null))),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Row(children: [
            IconButton(key: const Key('support-attach'), tooltip: 'Joindre un fichier', icon: const Icon(Icons.attach_file), onPressed: _busy ? null : _attach),
            Expanded(child: TextField(key: const Key('support-input'), controller: _c, minLines: 1, maxLines: 4, maxLength: 2000, decoration: const InputDecoration(hintText: 'Votre message', border: OutlineInputBorder(), isDense: true, counterText: ''))),
            IconButton(key: const Key('support-send'), tooltip: 'Envoyer', icon: const Icon(Icons.send_rounded), onPressed: _busy ? null : _send),
          ]),
        ),
      ]),
    );
  }
}

/// Boîte de l'équipe d'assistance : les personnes en attente d'abord.
class SupportChatInboxScreen extends ConsumerWidget {
  const SupportChatInboxScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => MarchePage(
        title: 'Assistance : conversations',
        maxWidth: 760,
        child: ref.watch(supportInboxProvider).when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Column(mainAxisSize: MainAxisSize.min, children: [mNote('$e'.replaceFirst('Exception: ', '')), mButton('Réessayer', () => ref.invalidate(supportInboxProvider), dark: false)]),
              data: (rows) => rows.isEmpty
                  ? mNote('Aucun message pour le moment.')
                  : ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 40), children: [
                      for (final x in rows)
                        ListTile(
                          key: Key('support-${x['user_id']}'),
                          title: Text('${x['name']}', style: mst(14, w: FontWeight.w700)),
                          subtitle: Text('${x['last_body']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: mst(12, c: kGrey)),
                          trailing: Text(x['waiting'] == true ? 'À répondre' : _date(x['last_at']), style: mst(12, w: FontWeight.w700, c: x['waiting'] == true ? kRed : kGrey)),
                          onTap: () async {
                            await context.push('/assistance/equipe/${x['user_id']}');
                            ref.invalidate(supportInboxProvider);
                          },
                        ),
                    ]),
            ),
      );
}

/// Un symbole par famille de badge (le chapeau de diplômé désigne un étudiant).
const _badgeIcons = {
  'etudiant': Icons.school_outlined,
  'enseignant': Icons.cast_for_education_outlined,
  'entreprise': Icons.business_outlined,
  'investisseur': Icons.trending_up,
  'expert': Icons.psychology_outlined,
  'partenaire': Icons.handshake_outlined,
  'participation': Icons.emoji_events_outlined,
};

/// Badges d'un profil : chacun dit sur quel fait il repose. Rien ne s'affiche s'il n'y en a aucun.
class BadgesBlock extends ConsumerWidget {
  const BadgesBlock({super.key, required this.userId});
  final String userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final badges = ref.watch(profileBadgesProvider(userId)).asData?.value ?? const [];
    if (badges.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      mSectionTitle('Badges', h: 0),
      for (final b in badges)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(_badgeIcons[b['family']] ?? Icons.workspace_premium_outlined, size: 20, color: kViolet),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(mInt(b['count']) > 1 ? '${b['label']} · ${b['count']}' : '${b['label']}', style: mst(13.5, w: FontWeight.w700)),
                Text([('${b['criterion']}'), if (_date(b['since']).isNotEmpty) 'depuis le ${_date(b['since'])}'].join(' · '), style: mst(12, c: kGrey)),
              ]),
            ),
          ]),
        ),
    ]);
  }
}
