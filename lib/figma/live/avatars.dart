import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../gdata.dart' show gNetImage;
import 'auth.dart';
import 'backend.dart';
import 'marche/marche_data.dart' show marcheCall;

/// Photos de profil à côté des noms (migration 20261208020000). Le serveur ne renvoie que les photos de personnes déjà visibles à cet endroit ;
/// sans réponse, les initiales restent affichées.
Future<Map<String, String>> _photos(Ref ref, String fn, Map<String, dynamic> params) async {
  ref.watch(authProvider.select((a) => a.current?.serverId));
  if (!Backend.ready) return const {};
  final r = await marcheCall(fn, params);
  if (r.error != null || r.data is! Map) return const {};
  return {for (final e in (r.data as Map).entries) '${e.key}': '${e.value}'};
}

/// Par identifiant de conversation.
final conversationPhotosProvider = FutureProvider.autoDispose<Map<String, String>>((ref) => _photos(ref, 'conversation_avatars', const {}));

/// Par identifiant de candidat, pour une offre.
final applicantPhotosProvider = FutureProvider.autoDispose.family<Map<String, String>, String>((ref, offre) => _photos(ref, 'opp_applicant_avatars', {'p_id': offre}));

/// Par identifiant de membre ; [owner] null : ma propre organisation.
final teamPhotosProvider = FutureProvider.autoDispose.family<Map<String, String>, String?>((ref, owner) => _photos(ref, 'company_team_avatars', {if (owner != null) 'p_owner': owner}));

String initialsOf(String name) {
  final mots = name.trim().split(RegExp(r'\s+')).where((m) => m.isNotEmpty).toList();
  if (mots.isEmpty) return '?';
  return (mots.first.characters.first + (mots.length > 1 ? mots.last.characters.first : '')).toUpperCase();
}

/// Rond photo, avec les initiales tant qu'il n'y a pas de photo (ou si elle ne se charge pas).
class PersonPhoto extends StatelessWidget {
  const PersonPhoto({super.key, required this.name, this.url, this.size = 40});
  final String name;
  final String? url;
  final double size;

  @override
  Widget build(BuildContext context) {
    final initiales = ColoredBox(
      color: const Color(0xFFEDE9F6),
      child: Center(child: Text(initialsOf(name), style: TextStyle(fontFamily: 'PlusJakartaSans', fontSize: size * .34, fontWeight: FontWeight.w700, color: const Color(0xFF4A4854)))),
    );
    return ClipOval(
      child: SizedBox(
        width: size,
        height: size,
        child: (url ?? '').isEmpty ? initiales : gNetImage(url!, fit: BoxFit.cover, errorBuilder: (_, _, _) => initiales),
      ),
    );
  }
}
