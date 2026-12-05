import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../gen.dart' show gToast;
import '../i18n.dart' show Text;
import 'auth.dart';
import 'backend.dart';

/// Session ouverte mais profil impossible à lire (réseau, serveur) : l'écran le dit et propose de réessayer, au lieu de montrer un profil vide.
bool profileUnavailable(Account? current) => current == null && Backend.ready && Backend.restoreFailed && Backend.userId != null;

class ProfileUnavailableScreen extends ConsumerStatefulWidget {
  const ProfileUnavailableScreen({super.key});

  @override
  ConsumerState<ProfileUnavailableScreen> createState() => _ProfileUnavailableScreenState();
}

class _ProfileUnavailableScreenState extends ConsumerState<ProfileUnavailableScreen> {
  bool _busy = false;

  Future<void> _retry() async {
    setState(() => _busy = true);
    final a = await Backend.restore(attempts: 2);
    if (!mounted) return;
    if (a != null) {
      ref.read(authProvider.notifier).login(a);
    } else {
      setState(() => _busy = false);
      gToast(context, 'Le profil ne peut toujours pas être chargé. Vérifiez votre connexion.');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFFF7F4FA),
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.cloud_off_outlined, size: 44, color: Color(0xFF57545F)),
                const SizedBox(height: 14),
                const Text('Votre profil n’a pas pu être chargé', textAlign: TextAlign.center, style: TextStyle(fontFamily: 'PlusJakartaSans', fontSize: 17, fontWeight: FontWeight.w700, color: Color(0xFF111015))),
                const SizedBox(height: 8),
                const Text('Votre session est ouverte, mais la connexion au serveur a échoué. Rien n’a été perdu : vos informations et vos couvertures sont conservées sur le serveur.', textAlign: TextAlign.center, style: TextStyle(fontFamily: 'PlusJakartaSans', fontSize: 13, height: 1.45, color: Color(0xFF57545F))),
                const SizedBox(height: 18),
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: const Color(0xFF111015), minimumSize: const Size(160, 46), shape: const StadiumBorder()),
                  onPressed: _busy ? null : _retry,
                  child: _busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Réessayer'),
                ),
              ]),
            ),
          ),
        ),
      );
}
