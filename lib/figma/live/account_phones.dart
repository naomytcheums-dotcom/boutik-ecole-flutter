import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../gen.dart' show gAlert, gDialog, gToast;
import '../i18n.dart' show Text;
import '../nav.dart' show gOpenProfile;
import 'auth.dart' show Account, authProvider, normPhone, validPhone;
import 'backend.dart';
import 'tp_ui.dart';

/// Numéro avec lequel la personne s'est inscrite ou connectée (9 chiffres), même si la fiche de profil ne le porte pas : numéro du profil, sinon
/// identifiant de connexion `<numéro>@phone.boutik-ecole.cm`, sinon numéro déclaré à l'inscription (métadonnées de la session). Vide si aucun.
String registrationPhone(Account? a, {String? sessionEmail, Object? sessionMetaPhone}) {
  String valid(String raw) => validPhone(raw) == null ? normPhone(raw) : '';
  var n = valid(a?.phone ?? '');
  if (n.isNotEmpty) return n;
  final mail = (sessionEmail ?? '').toLowerCase();
  if (mail.endsWith('@phone.boutik-ecole.cm')) n = valid(mail.split('@').first);
  if (n.isNotEmpty) return n;
  return valid('${sessionMetaPhone ?? ''}');
}

/// [registrationPhone] pour la session ouverte.
String currentRegistrationPhone(Account? a) {
  Object? meta;
  try {
    if (Backend.ready) {
      final data = Supabase.instance.client.auth.currentUser?.userMetadata;
      meta = data == null ? null : data['phone'];
    }
  } catch (_) {
    meta = null;
  }
  return registrationPhone(a, sessionEmail: Backend.sessionEmail, sessionMetaPhone: meta);
}

/// Affichage « +237 6 12 34 56 78 » d'un numéro camerounais (9 chiffres) ; tout autre numéro est montré tel quel.
String formatPhone(String raw) {
  final n = normPhone(raw);
  if (RegExp(r'^6\d{8}$').hasMatch(n)) return '+237 ${n[0]} ${n.substring(1, 3)} ${n.substring(3, 5)} ${n.substring(5, 7)} ${n.substring(7)}';
  return raw.startsWith('+') ? raw : '+$raw';
}

/// Numéro saisi → format international attendu par le serveur ; null si invalide. Un numéro à 9 chiffres est camerounais ; un autre pays se saisit avec « + ».
String? internationalPhone(String raw) {
  final t = raw.trim();
  if (t.startsWith('+') && !t.startsWith('+237')) {
    final d = t.replaceAll(RegExp(r'[^0-9]'), '');
    return d.length >= 8 && d.length <= 15 && !d.startsWith('0') ? '+$d' : null;
  }
  return validPhone(t) == null ? '+237${normPhone(t)}' : null;
}

class PhoneEntry {
  const PhoneEntry({required this.id, required this.phone, required this.label, required this.verified});
  final String id, phone, label;
  final bool verified;
}

class PhoneBook {
  const PhoneBook({this.primary, this.primaryVerified = false, this.extras = const []});
  final String? primary;
  final bool primaryVerified;
  final List<PhoneEntry> extras;
}

/// Numéro principal et numéros supplémentaires du compte, relus sur le serveur (profile_phones_list) ; une panne est une erreur, jamais « aucun numéro ».
final phoneBookProvider = FutureProvider.autoDispose<PhoneBook>((ref) async {
  ref.watch(authProvider.select((a) => a.current?.serverId ?? ''));
  if (!Backend.ready || Backend.currentUserId == null) return const PhoneBook();
  final r = await Backend.rpc('profile_phones_list', const {}, timeout: const Duration(seconds: 12));
  if (r.error != null || r.data is! Map) throw StateError(r.error ?? 'profile_phones_list');
  final d = r.data as Map;
  final p = d['primary'];
  return PhoneBook(
    primary: p is Map ? '${p['phone']}' : null,
    primaryVerified: p is Map && p['verified'] == true,
    extras: [
      for (final e in (d['extras'] is List ? d['extras'] as List : const []))
        if (e is Map) PhoneEntry(id: '${e['id']}', phone: '${e['phone']}', label: '${e['label'] ?? ''}', verified: e['verified'] == true),
    ],
  );
}, retry: (_, _) => null);

/// « Autres numéros » (Informations personnelles) : numéros supplémentaires d'un compte. Un numéro ajouté est seulement déclaré : il ne sert ni à la connexion,
/// ni à la récupération du mot de passe, ni aux SMS et WhatsApp tant qu'il n'a pas été vérifié par code (et l'envoi du code à ces numéros n'est pas encore en service).
class OtherPhonesCard extends ConsumerWidget {
  const OtherPhonesCard({super.key});

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final number = TextEditingController();
    final label = TextEditingController();
    String? error;
    final done = await gDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          title: Text('Ajouter un numéro', style: tpSt(17, w: FontWeight.w700)),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Numéro camerounais à 9 chiffres (6XX XX XX XX), ou numéro international commençant par « + ».', style: tpSt(12.5, c: tpGrey, h: 1.45)),
              const SizedBox(height: 12),
              TextField(
                controller: number,
                autofocus: true,
                keyboardType: TextInputType.phone,
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9 +]')), LengthLimitingTextInputFormatter(18)],
                decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true, labelText: 'Numéro de téléphone'),
              ),
              const SizedBox(height: 10),
              TextField(controller: label, maxLength: 40, decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true, labelText: 'Nom du numéro (facultatif)', counterText: '')),
              if (error != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(error!, style: tpSt(12.5, w: FontWeight.w600, c: tpRed))),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('Annuler', style: tpSt(14, c: tpGrey))),
            TextButton(
              onPressed: () async {
                final intl = internationalPhone(number.text);
                if (intl == null) return setS(() => error = 'Numéro invalide : 9 chiffres commençant par 6, ou « + » suivi du code du pays.');
                final r = await Backend.rpc('profile_phone_add', {'p_phone': intl, 'p_label': label.text.trim()}, timeout: const Duration(seconds: 12));
                if (r.error != null) return setS(() => error = Backend.userMessage(r.error!));
                if (ctx.mounted) Navigator.pop(ctx, true);
              },
              child: Text('Ajouter', style: tpSt(14, w: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
    number.dispose();
    label.dispose();
    if (done != true || !context.mounted) return;
    ref.invalidate(phoneBookProvider);
    gToast(context, 'Numéro ajouté (non vérifié).');
  }

  Future<void> _remove(BuildContext context, WidgetRef ref, PhoneEntry e) async {
    final ok = await gDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        title: Text('Retirer ce numéro ?', style: tpSt(16, w: FontWeight.w700)),
        content: Text('${formatPhone(e.phone)} ne sera plus enregistré sur votre compte.', style: tpSt(13, c: tpGrey, h: 1.45)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Garder')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Retirer')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final r = await Backend.rpc('profile_phone_remove', {'p_id': e.id}, timeout: const Duration(seconds: 12));
    if (!context.mounted) return;
    if (r.error != null) return gAlert(context, 'Numéro non retiré', Backend.userMessage(r.error!));
    ref.invalidate(phoneBookProvider);
    gToast(context, 'Numéro retiré.');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!Backend.ready) return const SizedBox.shrink();
    final book = ref.watch(phoneBookProvider);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SizedBox(height: 10),
      Text('Autres numéros', style: tpSt(12.5, w: FontWeight.w600)),
      const SizedBox(height: 6),
      book.when(
        loading: () => const Padding(padding: EdgeInsets.symmetric(vertical: 10), child: Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.2, color: tpInk)))),
        error: (_, _) => TpCard(
          onTap: () => ref.invalidate(phoneBookProvider),
          child: Text('La liste de vos numéros n’a pas pu être chargée. Touchez pour réessayer.', style: tpSt(13, c: tpRed)),
        ),
        data: (b) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final e in b.extras)
            TpCard(
              margin: const EdgeInsets.only(bottom: 8),
              child: Row(children: [
                const Icon(Icons.phone_outlined, size: 18, color: tpGrey),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(formatPhone(e.phone), style: tpSt(14)),
                    Text('${e.label.isEmpty ? '' : '${e.label} · '}${e.verified ? 'Vérifié' : 'Déclaré, non vérifié'}', style: tpSt(12, c: e.verified ? tpGreen : tpGrey)),
                  ]),
                ),
                IconButton(tooltip: 'Retirer ce numéro', icon: const Icon(Icons.delete_outline, size: 20, color: tpGrey), onPressed: () => _remove(context, ref, e)),
              ]),
            ),
          if (b.extras.isEmpty) tpNote('Aucun autre numéro enregistré.'),
          if (b.extras.length < 4) TpButton('Ajouter un numéro', () => _add(context, ref), dark: false, compact: true, icon: Icons.add),
          tpNote('Un numéro ajouté est seulement déclaré : il ne sert ni à la connexion, ni à la récupération du mot de passe, ni aux SMS et WhatsApp tant qu’il n’est pas vérifié. La vérification par code de ces numéros n’est pas encore disponible. 4 numéros au maximum.'),
        ]),
      ),
    ]);
  }
}

/// Numéro WhatsApp à montrer : celui enregistré, sinon le numéro d'inscription (pré-rempli, modifiable).
String whatsappNumberToShow(WidgetRef ref, String stored) {
  if (stored.trim().isNotEmpty) return stored;
  final reg = currentRegistrationPhone(ref.watch(authProvider).current);
  return reg.isEmpty ? '' : formatPhone(reg);
}

/// Petite icône devant chaque élément manquant du profil (icônes de l'application, pas d'emoji).
IconData _icone(String element) {
  final e = element.toLowerCase();
  for (final (mot, ic) in const [
    ('photo', Icons.photo_camera_outlined), ('ville', Icons.location_on_outlined), ('présentation', Icons.edit_note_rounded), ('bio', Icons.edit_note_rounded),
    ('téléphone', Icons.phone_iphone_rounded), ('compétence', Icons.workspace_premium_outlined), ('filière', Icons.school_outlined), ('niveau', Icons.school_outlined),
    ('mail', Icons.mail_outline_rounded), ('lien', Icons.link_rounded),
  ]) {
    if (e.contains(mot)) return ic;
  }
  return Icons.check_circle_outline_rounded;
}

String _day(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Rappel de profil incomplet, au plus une fois par jour et par compte sur cet appareil : le serveur dépose en plus une notification « Complétez votre profil »
/// (au plus une toutes les 20 h). Aucune fenêtre n'apparaît quand rien ne manque ou que le serveur ne répond pas. Renvoie vrai si une fenêtre a été montrée.
Future<bool> remindIncompleteProfile(BuildContext context, WidgetRef ref, {DateTime? now}) async {
  final id = ref.read(authProvider).current?.serverId ?? '';
  if (!Backend.ready || id.isEmpty) return false;
  final today = _day(now ?? DateTime.now());
  final key = 'boutik_profile_reminder_$id';
  SharedPreferences? prefs;
  try {
    prefs = await SharedPreferences.getInstance();
    if (prefs.getString(key) == today) return false;
  } catch (_) {
    return false;
  }
  final r = await Backend.rpc('profile_completion_reminder', const {}, timeout: const Duration(seconds: 12));
  if (r.error != null || r.data is! Map) return false;
  final missing = [for (final m in ((r.data as Map)['missing'] as List? ?? const [])) '$m'];
  if (missing.isEmpty || !context.mounted || ref.read(authProvider).current?.serverId != id) return false;
  await prefs.setString(key, today);
  if (!context.mounted) return false;
  final go = await gDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      scrollable: true,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 520),
          curve: Curves.easeOutBack,
          builder: (_, v, child) => Transform.scale(scale: 0.5 + 0.5 * v, child: child),
          child: Image.asset('assets/images/icone3d_fleur.png', width: 76, height: 76, filterQuality: FilterQuality.medium),
        ),
        const SizedBox(height: 12),
        Text('Complétez votre profil', textAlign: TextAlign.center, style: tpSt(18, w: FontWeight.w800)),
        const SizedBox(height: 6),
        Text('Un profil complet inspire plus confiance. Il manque :', textAlign: TextAlign.center, style: tpSt(13, c: tpGrey, h: 1.45)),
        const SizedBox(height: 12),
        for (final m in missing)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(color: const Color(0xFFF6F3FA), borderRadius: BorderRadius.circular(14)),
            child: Row(children: [
              Icon(_icone(m), size: 22, color: const Color(0xFF5B3FD0)),
              const SizedBox(width: 10),
              Expanded(child: Text(m, style: tpSt(13.5, w: FontWeight.w600))),
            ]),
          ),
        const SizedBox(height: 2),
        Text('Ce rappel ne s’affiche qu’une fois par jour.', textAlign: TextAlign.center, style: tpSt(12, c: tpGrey)),
      ]),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('Plus tard', style: tpSt(14, c: tpGrey))),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Compléter')),
      ],
    ),
  );
  if (go == true && context.mounted) {
    final phoneOnly = missing.every((m) => m.contains('téléphone'));
    if (phoneOnly) {
      GoRouter.of(context).push('/parametres/informations');
    } else {
      gOpenProfile(context, '');
    }
  }
  return true;
}
