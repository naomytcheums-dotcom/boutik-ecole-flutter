import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../gen.dart';
import 'tp_ui.dart' show tpSt, tpGrey, tpViolet;

final _linkPattern = RegExp(r'https?://\S+');

/// Adresses des services de partage proposés dans la fenêtre.
Map<String, String> shareTargets(String text, String subject) {
  final link = _linkPattern.firstMatch(text)?.group(0) ?? siteUrl;
  final t = Uri.encodeComponent(text), l = Uri.encodeComponent(link);
  return {
    'whatsapp': 'https://wa.me/?text=$t',
    'sms': 'sms:?body=$t',
    'email': 'mailto:?subject=${Uri.encodeComponent(subject)}&body=$t',
    'telegram': 'https://t.me/share/url?url=$l&text=$t',
    'facebook': 'https://www.facebook.com/sharer/sharer.php?u=$l',
  };
}

/// Fenêtre de partage : copier le lien, WhatsApp, SMS, e-mail, Telegram, Facebook, ou les autres applications de l'appareil.
Future<void> shareText(BuildContext context, String text, {String? subject}) async {
  final title = (subject ?? '').trim().isEmpty ? 'Boutik-École' : subject!.trim();
  final link = _linkPattern.firstMatch(text)?.group(0) ?? siteUrl;
  final urls = shareTargets(text, title);
  const options = [
    ('copy', 'Copier le lien', Icons.link_rounded),
    ('whatsapp', 'WhatsApp', Icons.chat_rounded),
    ('sms', 'SMS', Icons.sms_outlined),
    ('email', 'E-mail', Icons.mail_outline_rounded),
    ('telegram', 'Telegram', Icons.send_rounded),
    ('facebook', 'Facebook', Icons.facebook_rounded),
    ('more', 'Autres applications (Drive…)', Icons.more_horiz_rounded),
  ];
  final choice = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    constraints: const BoxConstraints(maxWidth: 480),
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * .85),
        child: ListView(shrinkWrap: true, children: [
          Padding(padding: const EdgeInsets.fromLTRB(20, 18, 20, 2), child: Text('Partager', style: tpSt(18, w: FontWeight.w700))),
          Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 8), child: Text(link, maxLines: 2, overflow: TextOverflow.ellipsis, style: tpSt(12, c: tpGrey))),
          for (final (key, label, icon) in options) ListTile(leading: Icon(icon, color: tpViolet), title: Text(label, style: tpSt(14.5, w: FontWeight.w600)), onTap: () => Navigator.of(ctx).pop(key)),
        ]),
      ),
    ),
  );
  if (choice == null || !context.mounted) return;
  Future<void> copy() async {
    await Clipboard.setData(ClipboardData(text: link));
    if (context.mounted) gToast(context, 'Lien copié');
  }

  if (choice == 'copy') return copy();
  if (choice != 'more') return openUrl(context, urls[choice]!);
  try {
    await SharePlus.instance.share(ShareParams(text: text, subject: subject, mailToFallbackEnabled: false));
  } catch (_) {
    await copy(); // cet appareil n'a pas de menu de partage : le lien est copié
  }
}

/// Ouvre un lien externe (réseaux sociaux, portfolio…).
Future<void> openUrl(BuildContext context, String url) async {
  try {
    if (await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication)) return;
  } catch (_) {}
  if (context.mounted) gToast(context, 'Impossible d’ouvrir ce lien');
}

const siteUrl = 'https://boutik-ecole.vercel.app';

/// Partage d'un lien par WhatsApp, e-mail ou SMS : ouvre l'application correspondante avec le message prêt à envoyer.
Future<void> shareLinkVia(BuildContext context, String channel, String title, String link) {
  final subject = title.trim().isEmpty ? 'Boutik-École' : title.trim();
  final text = title.trim().isEmpty ? 'Découvrez ceci sur Boutik-École : $link' : 'Découvrez « $subject » sur Boutik-École : $link';
  final url = switch (channel) {
    'whatsapp' => 'https://wa.me/?text=${Uri.encodeComponent(text)}',
    'email' => 'mailto:?subject=${Uri.encodeComponent(subject)}&body=${Uri.encodeComponent(text)}',
    _ => 'sms:?body=${Uri.encodeComponent(text)}',
  };
  return openUrl(context, url);
}
