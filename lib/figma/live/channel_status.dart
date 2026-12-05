import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../i18n.dart' show Text;
import 'account_phones.dart';
import 'auth.dart' show normPhone;
import 'backend.dart';
import 'notif_client.dart';

/// État réel d'un canal de notification (sous le libellé du canal, écrans 156 et 236) : ce qui sera vraiment envoyé, jamais une promesse.
/// [configured] : le serveur a les accès du service d'envoi (null tant que la réponse n'est pas arrivée). [book] : numéros du compte.
String channelStatusText({
  required String channel,
  required bool on,
  bool? configured,
  PhoneBook? book,
  bool hasDevice = false,
  String whatsappNumber = '',
}) {
  if (!on) return 'Désactivé : rien n’est envoyé par ce canal.';
  if (channel == 'app') {
    return hasDevice ? 'Actif : cet appareil reçoit les notifications.' : 'Actif par défaut, mais cet appareil n’est pas encore abonné.';
  }
  if (configured == false) return 'Service non configuré sur le serveur pour le moment : rien n’est envoyé.';
  if (book == null) return 'Alertes importantes, sur un numéro vérifié.';
  if (book.primary == null) return 'Aucun numéro enregistré : ajoutez-le dans « Informations personnelles ».';
  if (!book.primaryVerified) return 'Numéro à vérifier dans « Informations personnelles » : rien n’est envoyé avant.';
  if (channel == 'whatsapp' && whatsappNumber.trim().isNotEmpty && normPhone(whatsappNumber) != normPhone(book.primary!)) {
    return 'Numéro différent du numéro vérifié : rien n’est envoyé.';
  }
  return 'Actif : alertes importantes sur votre numéro vérifié.';
}

class ChannelStatusLine extends ConsumerWidget {
  const ChannelStatusLine(this.channel, {super.key, required this.on, this.size = 11.5});
  final String channel;
  final bool on;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final live = ref.watch(serverChannelsProvider).value;
    final settings = ref.watch(notifSettingsProvider).value;
    final book = Backend.ready ? ref.watch(phoneBookProvider).value : null;
    final text = channelStatusText(
      channel: channel,
      on: on,
      configured: live == null ? null : live[channel],
      book: book,
      hasDevice: settings?.hasDevice ?? false,
      whatsappNumber: settings?.whatsappNumber ?? '',
    );
    return Text(text, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(inherit: false, fontFamily: 'PlusJakartaSans', fontSize: size, height: 1.2, color: const Color(0xFF57545F), decoration: TextDecoration.none));
  }
}
