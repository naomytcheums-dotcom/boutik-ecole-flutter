import 'package:flutter/material.dart' hide Text;
import '../i18n.dart' show Text;
import 'contacts_stub.dart' if (dart.library.js_interop) 'contacts_web.dart';
import 'referral.dart' show copyInvitation, invitationMessage, referralCodeProvider, shareInvitation;
import 'share.dart' show openUrl;
import 'tp_ui.dart' show TpButton;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../gen.dart' show gToast;
import '../nav.dart' show gOpenProfile;
import 'access.dart' show roleKey;
import 'auth.dart';
import 'backend.dart';
import 'console.dart';
import 'entreprise.dart';
import 'store.dart' show fcfa;
import 'impact.dart' show RpcMap;
import 'l10_ateliers.dart' show LiveNowList;

/// Modules ajoutés par la migration 20261105001000 : réglages de la plateforme, contenus éditoriaux, duels de talents, lives et casiers de
/// retrait, radar des compétences, code de parrainage. Chargement, état vide et erreur explicites ; rien n'est inventé.

const _ink = Color(0xFF111015);
const _grey = Color(0xFF57545F);
TextStyle _st(double size, {FontWeight w = FontWeight.w500, Color c = _ink}) => TextStyle(fontFamily: 'PlusJakartaSans', fontSize: size, fontWeight: w, color: c);

Widget _note(double w, String t, {double h = 140}) => Container(width: w, height: h, alignment: Alignment.center, padding: const EdgeInsets.symmetric(horizontal: 24), child: Text(t, textAlign: TextAlign.center, style: _st(13, c: _grey).copyWith(height: 1.5)));
bool _signedOut(WidgetRef ref) => ref.watch(authProvider.select((a) => a.current == null));
Widget _btn(String t, VoidCallback f, {bool dark = true, double? w}) => GestureDetector(onTap: f, child: Container(width: w, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10), alignment: Alignment.center, decoration: BoxDecoration(color: dark ? _ink : Colors.white, borderRadius: BorderRadius.circular(18), border: dark ? null : Border.all(color: const Color(0xFFE6E1EE))), child: Text(t, style: _st(12.5, w: FontWeight.w700, c: dark ? Colors.white : _ink))));

Future<bool> _run(BuildContext context, String fn, Map<String, dynamic> args, String ok) async {
  final r = await Backend.rpc(fn, args);
  if (!context.mounted) return false;
  if (r.error != null) {
    gToast(context, '${r.error}');
    return false;
  }
  gToast(context, ok);
  return true;
}

// ------------------------------------------------------------------ réglages de la plateforme

final settingsProvider = NotifierProvider<RpcMap, Map<String, dynamic>?>(() => RpcMap('settings_all', needsLogin: true));

class SettingDef {
  const SettingDef(this.key, this.label, this.sub);
  final String key, label, sub;
}

class SettingsToggles extends ConsumerWidget {
  const SettingsToggles({super.key, required this.defs, this.width = 984});
  final List<SettingDef> defs;
  final double width;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (_signedOut(ref)) return _note(width, 'Connectez-vous avec un compte de gestion pour voir ces réglages.');
    final s = ref.watch(settingsProvider);
    if (s == null) return _note(width, 'Chargement…');
    if (ref.read(settingsProvider.notifier).error) return _note(width, 'Accès réservé à la gestion, ou réglages indisponibles pour le moment.');
    return SizedBox(
      width: width,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (final d in defs)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(d.label, style: _st(14, w: FontWeight.w700)), const SizedBox(height: 2), Text(d.sub, style: _st(12, c: _grey))])),
              Switch(
                value: s[d.key] == true,
                onChanged: (v) async {
                  final ok = await _run(context, 'setting_set', {'p_key': d.key, 'p_value': v}, 'Réglage enregistré.');
                  if (ok) await ref.read(settingsProvider.notifier).refresh();
                },
              ),
            ]),
          ),
        const SizedBox(height: 8),
        Text('Les réglages sont enregistrés et journalisés ; seul un administrateur peut les modifier.', style: _st(11.5, c: _grey)),
      ]),
    );
  }
}

const settings136 = [SettingDef('security.2fa_required', 'Double authentification obligatoire', 'Pour les rôles sensibles'), SettingDef('security.ip_restriction', 'Restriction par adresse IP', 'Espaces administrateurs'), SettingDef('security.lock_on_failures', 'Blocage temporaire de connexion', 'Après plusieurs échecs')];
const settings138 = [SettingDef('modules.crowdfunding', 'Financement participatif', 'Module de campagnes'), SettingDef('modules.messaging', 'Messagerie interne', 'Conversations entre comptes'), SettingDef('modules.b2b', 'Espace B2B', 'Besoins et devis des organisations'), SettingDef('modules.mobile_money', 'Paiement Mobile Money', 'Déclaration de paiement')];
const settings144 = [SettingDef('payments.orange_money', 'Orange Money', 'Paiement marchand'), SettingDef('payments.mtn_momo', 'MTN Mobile Money', 'Paiement marchand'), SettingDef('payments.cash_kiosk', 'Espèces au kiosque', 'Pour les retraits sur place')];
const settings280 = [SettingDef('integrations.api_public', 'API publique', 'Lecture du catalogue'), SettingDef('integrations.webhooks', 'Webhooks', 'Notifications vers des services externes'), SettingDef('integrations.sms', 'Envoi de SMS', 'Alertes par SMS')];
const settings122 = [SettingDef('validation.listings_required', 'Validation des annonces', 'Contrôle avant publication'), SettingDef('validation.double_over_limit', 'Double validation des gros montants', 'Département puis institution')];

// ------------------------------------------------------------------ contenus éditoriaux

final cmsItemsProvider = NotifierProvider<RpcRows, List<Map<String, dynamic>>?>(() => TableRows('cms_items', 'id,kind,title,body,active,updated_at', order: 'updated_at'));

class CmsPanel extends ConsumerWidget {
  const CmsPanel({super.key, required this.kinds, this.width = 984, this.height = 600});
  final List<String> kinds;
  final double width, height;

  static const labels = {'page': 'Page', 'banner': 'Bannière', 'faq': 'Question', 'template': 'Modèle'};

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (_signedOut(ref)) return _note(width, 'Connectez-vous avec un compte de gestion pour voir ces contenus.');
    final all = ref.watch(cmsItemsProvider);
    if (all == null) return _note(width, 'Chargement…');
    if (ref.read(cmsItemsProvider.notifier).error) return _note(width, 'Contenus indisponibles pour le moment.');
    final rows = [for (final r in all) if (kinds.contains('${r['kind']}')) r];
    return SizedBox(
      width: width,
      height: height,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text('${rows.length} contenu${rows.length > 1 ? 's' : ''}', style: _st(15, w: FontWeight.w700))),
          _btn('Ajouter', () => cmsDialog(context, ref, kinds.first)),
        ]),
        const SizedBox(height: 12),
        if (rows.isEmpty)
          Expanded(child: _note(width, 'Aucun contenu pour le moment.\nUtilisez « Ajouter » pour en créer un (réservé aux administrateurs).'))
        else
          Expanded(
            child: ListView.separated(
              padding: EdgeInsets.zero,
              itemCount: rows.length,
              separatorBuilder: (_, _) => const Divider(height: 18, color: Color(0xFFF2EFF6)),
              itemBuilder: (_, i) {
                final r = rows[i];
                return Row(children: [
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => cmsDialog(context, ref, '${r['kind']}', existing: r),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('${r['title']}', style: _st(13.5, w: FontWeight.w700)), const SizedBox(height: 2), Text('${labels['${r['kind']}']} · ${r['active'] == true ? 'actif' : 'masqué'} · ${dateCourte(r['updated_at'])}', style: _st(11.5, c: _grey))]),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, size: 20),
                    onPressed: () async {
                      if (await _run(context, 'cms_delete', {'p_id': '${r['id']}'}, 'Contenu supprimé.')) await ref.read(cmsItemsProvider.notifier).refresh();
                    },
                  ),
                ]);
              },
            ),
          ),
      ]),
    );
  }
}

Future<void> cmsDialog(BuildContext context, WidgetRef ref, String kind, {Map<String, dynamic>? existing}) async {
  final title = TextEditingController(text: '${existing?['title'] ?? ''}'), body = TextEditingController(text: '${existing?['body'] ?? ''}');
  var active = existing?['active'] != false;
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => StatefulBuilder(
      builder: (c, set) => AlertDialog(
        title: Text(existing == null ? 'Nouveau contenu' : 'Modifier le contenu'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: title, decoration: const InputDecoration(labelText: 'Titre')),
          TextField(controller: body, maxLines: 4, decoration: const InputDecoration(labelText: 'Texte')),
          SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Actif'), value: active, onChanged: (v) => set(() => active = v)),
        ]),
        actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Annuler')), TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Enregistrer'))],
      ),
    ),
  );
  if (ok != true || !context.mounted) return;
  if (await _run(context, 'cms_save', {'p_id': existing?['id'], 'p_kind': kind, 'p_title': title.text, 'p_body': body.text, 'p_active': active}, 'Contenu enregistré.')) {
    await ref.read(cmsItemsProvider.notifier).refresh();
  }
}

// ------------------------------------------------------------------ journal d'audit

final auditRowsProvider = NotifierProvider<RpcRows, List<Map<String, dynamic>>?>(() => TableRows('audit_log', 'actor,action,target,category,level,created_at', order: 'created_at'));

Widget auditListing({double width = 984, double height = 640}) => MobileList(
      provider: auditRowsProvider,
      title: (r) => '${r['action']}',
      subtitle: (r) => '${r['target'] ?? ''} · ${r['category'] ?? ''} · ${dateCourte(r['created_at'])}',
      trailing: (r) => '${r['level']}',
      emptyText: 'Aucune entrée dans le journal pour le moment.\nLa lecture est réservée à l’administration.',
      width: width,
      height: height,
    );

// ------------------------------------------------------------------ radar des compétences

final radarProvider = NotifierProvider<RpcMap, Map<String, dynamic>?>(() => RpcMap('skills_radar', needsLogin: true));

class RadarPanel extends ConsumerWidget {
  const RadarPanel({super.key, this.width = 984});
  final double width;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (_signedOut(ref)) return _note(width, 'Connectez-vous avec un compte de gestion pour voir le radar.');
    final d = ref.watch(radarProvider);
    if (d == null) return _note(width, 'Chargement…');
    if (ref.read(radarProvider.notifier).error) return _note(width, 'Accès réservé à la gestion, ou radar indisponible pour le moment.');
    final skills = [for (final x in (d['skills'] as List? ?? const [])) Map<String, dynamic>.from(x as Map)];
    final maxC = skills.fold<int>(1, (a, s) => ((s['count'] as num).toInt()) > a ? (s['count'] as num).toInt() : a);
    return SizedBox(
      width: width,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${d['students']} étudiants · ${d['open_needs']} besoin${(d['open_needs'] as num?) == 1 ? '' : 's'} ouvert${(d['open_needs'] as num?) == 1 ? '' : 's'}', style: _st(14, w: FontWeight.w700)),
        const SizedBox(height: 14),
        Text('Compétences déclarées', style: _st(15, w: FontWeight.w700)),
        const SizedBox(height: 10),
        if (skills.isEmpty)
          Text('Aucune compétence déclarée pour le moment.', style: _st(13, c: _grey))
        else
          for (final s in skills)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(children: [
                SizedBox(width: 180, child: Text('${s['skill']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: _st(12.5))),
                Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(minHeight: 8, value: (s['count'] as num) / maxC, backgroundColor: const Color(0xFFF2EFF6), color: const Color(0xFF5A3FE0)))),
                SizedBox(width: 36, child: Text('${s['count']}', textAlign: TextAlign.right, style: _st(12, c: _grey))),
              ]),
            ),
      ]),
    );
  }
}

// ------------------------------------------------------------------ parrainage

class ReferralKit extends ConsumerWidget {
  const ReferralKit({super.key, this.width = 342});
  final double width;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (_signedOut(ref)) {
      return SizedBox(
        width: width,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          _note(width, 'Connectez-vous pour obtenir votre code.', h: 90),
          TpButton('Se connecter', () => requireLogin(context, ref, 'obtenir votre code de parrainage'), icon: Icons.login),
        ]),
      );
    }
    final c = ref.watch(referralCodeProvider);
    if (c == null) return _note(width, 'Chargement…');
    if (c.isEmpty) return _note(width, 'Code indisponible pour le moment.');
    final msg = invitationMessage(c);
    return SizedBox(
      width: width,
      child: Column(crossAxisAlignment: CrossAxisAlignment.center, children: [
        Text('Votre code de parrainage', textAlign: TextAlign.center, style: _st(15, w: FontWeight.w700)),
        const SizedBox(height: 10),
        Container(width: width, padding: const EdgeInsets.all(18), alignment: Alignment.center, decoration: BoxDecoration(color: const Color(0xFFEEE9FF), borderRadius: BorderRadius.circular(18)), child: SelectableText(c, style: _st(26, w: FontWeight.w800, c: const Color(0xFF5A3FE0)))),
        const SizedBox(height: 16),
        Text('Message à partager', textAlign: TextAlign.center, style: _st(13, w: FontWeight.w700)),
        const SizedBox(height: 6),
        Text('« $msg »', textAlign: TextAlign.center, style: _st(12.5, c: _grey).copyWith(height: 1.5)),
        const SizedBox(height: 18),
        TpButton(contactPickerSupported ? 'Choisir dans mes contacts' : 'Inviter par message ou réseau social', () => inviteFromContacts(context, ref, msg), icon: contactPickerSupported ? Icons.contacts_outlined : Icons.send_outlined),
        const SizedBox(height: 10),
        TpButton('Partager avec une application', () => shareInvitation(context, ref, 'system'), dark: false, icon: Icons.ios_share),
        const SizedBox(height: 10),
        TpButton('Copier le message', () => copyInvitation(context, ref), dark: false, compact: true),
      ]),
    );
  }
}

/// Ouvre le répertoire du téléphone (là où le navigateur le permet), puis prépare le SMS d'invitation pour les contacts choisis.
/// Ailleurs (iPhone, ordinateur), la feuille de partage du système propose les contacts et les applications.
Future<void> inviteFromContacts(BuildContext context, WidgetRef ref, String msg) async {
  if (!contactPickerSupported) return shareInvitation(context, ref, 'system');
  final numbers = await pickContactNumbers();
  if (!context.mounted) return;
  if (numbers == null) return gToast(context, 'Le répertoire n\'a pas pu être ouvert. Utilisez « Partager avec une application ».');
  if (numbers.isEmpty) return;
  await openUrl(context, 'sms:${numbers.join(',')}?&body=${Uri.encodeComponent(msg)}');
}

// ------------------------------------------------------------------ duels de talents

final duelsProvider = NotifierProvider<RpcRows, List<Map<String, dynamic>>?>(() => RpcRows('duels_list', const {'p_limit': 100}, true));

class _DuelsBase extends ConsumerWidget {
  const _DuelsBase({super.key, required this.open, required this.width, required this.height});
  final bool open;
  final double width, height;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final all = ref.watch(duelsProvider);
    if (!Backend.ready || all == null) return _note(width, 'Chargement…');
    if (ref.read(duelsProvider.notifier).error) return _note(width, 'Les duels ne peuvent pas être chargés pour le moment.');
    final rows = [for (final d in all) if ((d['open'] == true) == open) d];
    if (rows.isEmpty) return _note(width, open ? 'Aucun duel en cours.' : 'Aucun duel terminé pour le moment.');
    return SizedBox(
      width: width,
      height: height,
      child: ListView.separated(
        padding: EdgeInsets.zero,
        itemCount: rows.length,
        separatorBuilder: (_, _) => const SizedBox(height: 16),
        itemBuilder: (_, i) {
          final d = rows[i];
          final entries = [for (final e in (d['entries'] as List? ?? const [])) Map<String, dynamic>.from(e as Map)];
          final winnerEntry = '${d['winner_entry'] ?? ''}';
          final winnerId = '${d['winner_id'] ?? ''}';
          final myVote = entries.any((e) => e['my_vote'] == true);
          final iAmCreator = d['mine'] == true;
          final iEntered = d['my_entry'] == true || entries.any((e) => e['mine'] == true);
          final me = Backend.userId;
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), border: Border.all(color: const Color(0xFFECE8F2))),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${d['need']}', style: _st(15, w: FontWeight.w700)),
              const SizedBox(height: 2),
              Text([if ('${d['prize']}'.isNotEmpty) 'Prix : ${d['prize']}', if (open) 'fin le ${dateCourte(d['ends_at'])}' else 'terminé le ${dateCourte(d['ends_at'])}'].join(' · '), style: _st(11.5, c: _grey)),
              if ('${d['prize']}'.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 2), child: Text('Prix convenu avec le créateur du duel : la plateforme ne le garde pas en séquestre.', style: _st(10.5, c: _grey))),
              const SizedBox(height: 10),
              if (entries.isEmpty) Text('Aucune participation pour le moment.', style: _st(12.5, c: _grey)),
              for (final e in entries)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('${e['author']}${e['mine'] == true ? ' (vous)' : ''} · ${e['title']}${!open && winnerEntry.isNotEmpty && '${e['id']}' == winnerEntry ? '  · Gagnant' : ''}', style: _st(13, w: FontWeight.w600)),
                        if ('${e['link'] ?? ''}'.isNotEmpty)
                          GestureDetector(
                            onTap: () => openUrl(context, '${e['link']}'),
                            child: Padding(padding: const EdgeInsets.only(top: 2), child: Text('Voir le visuel ou le dossier joint', style: _st(11.5, w: FontWeight.w700, c: const Color(0xFF5A3FE0)))),
                          ),
                      ]),
                    ),
                    if (e['votes'] != null) Text('${e['votes']} vote${(e['votes'] as num) == 1 ? '' : 's'}', style: _st(11.5, c: _grey)),
                    if (open && e['my_vote'] == true) ...[const SizedBox(width: 8), Text('Voté ✓', style: _st(11.5, w: FontWeight.w700, c: const Color(0xFF0F7A52)))]
                    else if (open && !myVote && !iAmCreator && !iEntered && (me == null || '${e['author_id']}' != me)) ...[const SizedBox(width: 8), _btn('Voter', () async { if (!await requireLogin(context, ref, 'voter') || !context.mounted) return; if (await _run(context, 'duel_vote', {'p_entry': '${e['id']}'}, 'Vote enregistré.')) await ref.read(duelsProvider.notifier).refresh(); })],
                  ]),
                ),
              if (open && entries.isNotEmpty) Text('Les votes sont affichés à la fin du duel. Les participants ne votent pas.', style: _st(10.5, c: _grey)),
              if (!open && entries.isNotEmpty && winnerEntry.isEmpty) Text('Aucun gagnant : aucun vote n’a été enregistré.', style: _st(12.5, c: _grey)),
              if (!open && winnerEntry.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: _btn('Voir le dossier du gagnant', () async {
                    if (winnerId.isEmpty) {
                      if (!await requireLogin(context, ref, 'ouvrir le dossier du gagnant') || !context.mounted) return;
                      return gToast(context, 'Rechargez la liste pour afficher le dossier du gagnant.');
                    }
                    gOpenProfile(context, winnerId);
                  }, dark: false),
                ),
              if (open && !iAmCreator && !iEntered) Padding(padding: const EdgeInsets.only(top: 8), child: _btn('Participer', () async {
                if (!await requireLogin(context, ref, 'participer à un duel') || !context.mounted) return;
                if (roleKey(ref.read(authProvider).current) != 'student') return gToast(context, 'Seuls les étudiants peuvent participer à un duel.');
                await enterDuelDialog(context, ref, '${d['id']}');
              }, dark: false)),
              if (open && iEntered) Padding(padding: const EdgeInsets.only(top: 8), child: _btn('Retirer ma proposition', () async {
                if (await _run(context, 'duel_withdraw', {'p_duel': '${d['id']}'}, 'Proposition retirée.')) await ref.read(duelsProvider.notifier).refresh();
              }, dark: false)),
              if (open && iAmCreator) Text('C’est votre duel : vous ne votez pas et vous ne participez pas.', style: _st(11.5, c: _grey)),
            ]),
          );
        },
      ),
    );
  }
}

class DuelsOpenPanel extends _DuelsBase {
  const DuelsOpenPanel({super.key, double width = 342, double height = 600}) : super(open: true, width: width, height: height);
}

class DuelResultsPanel extends _DuelsBase {
  const DuelResultsPanel({super.key, double width = 342, double height = 600}) : super(open: false, width: width, height: height);
}

Future<void> enterDuelDialog(BuildContext context, WidgetRef ref, String duel) async {
  final t = TextEditingController();
  final link = TextEditingController();
  final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
            title: const Text('Ma proposition'),
            content: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: t, decoration: const InputDecoration(labelText: 'Titre de ma proposition')),
              TextField(controller: link, keyboardType: TextInputType.url, decoration: const InputDecoration(labelText: 'Lien vers mon visuel ou mon dossier (facultatif)', hintText: 'https://…')),
            ]),
            actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Annuler')), TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Envoyer'))],
          ));
  if (ok != true || !context.mounted) return;
  if (t.text.trim().length < 2) return gToast(context, 'Donnez un titre à votre proposition (2 caractères au moins).');
  final l = link.text.trim();
  if (l.isNotEmpty && !RegExp(r'^https?://[^\s]+\.[^\s]+$').hasMatch(l)) return gToast(context, 'Le lien doit commencer par https:// (ou laissez le champ vide).');
  if (await _run(context, 'duel_enter', {'p_duel': duel, 'p_title': t.text.trim(), if (l.isNotEmpty) 'p_link': l}, 'Participation enregistrée.')) await ref.read(duelsProvider.notifier).refresh();
}

class DuelCreateForm extends ConsumerStatefulWidget {
  const DuelCreateForm({super.key, this.width = 342});
  final double width;
  @override
  ConsumerState<DuelCreateForm> createState() => _DuelCreateFormState();
}

class _DuelCreateFormState extends ConsumerState<DuelCreateForm> {
  final _need = TextEditingController(), _prize = TextEditingController(), _hours = TextEditingController(text: '48');

  @override
  Widget build(BuildContext context) {
    if (_signedOut(ref)) return _note(widget.width, 'Connectez-vous avec un compte client ou organisation pour lancer un duel.');
    if (!const {'client', 'company', 'dept', 'direction', 'admin'}.contains(roleKey(ref.watch(authProvider).current))) {
      return _note(widget.width, 'Seuls les clients, les organisations et le département peuvent lancer un duel. Les étudiants y participent depuis « Duels de talents ».');
    }
    return SizedBox(
      width: widget.width,
      child: ListView(padding: const EdgeInsets.only(bottom: 24), children: [
        TextField(controller: _need, maxLength: 160, decoration: const InputDecoration(labelText: 'Besoin (ex. logo pour ma marque)')),
        TextField(controller: _prize, maxLength: 120, decoration: const InputDecoration(labelText: 'Prix (facultatif)')),
        TextField(controller: _hours, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Durée en heures (1 à 336)')),
        const SizedBox(height: 12),
        Text('Le duel est publié tout de suite. Le prix est un montant que vous convenez directement avec le gagnant : la plateforme ne le garde pas en séquestre et ne demande aucun paiement à la création. À la fin du duel, la proposition qui a reçu le plus de votes gagne ; vous et les participants êtes prévenus.', style: _st(12, c: _grey).copyWith(height: 1.5)),
        const SizedBox(height: 18),
        _btn('Lancer le duel', () async {
          final h = int.tryParse(_hours.text.trim()) ?? 0;
          if (_need.text.trim().length < 3) return gToast(context, 'Décrivez votre besoin (3 caractères au moins).');
          if (h < 1 || h > 336) return gToast(context, 'La durée va de 1 à 336 heures.');
          if (await _run(context, 'duel_create', {'p_need': _need.text.trim(), 'p_prize': _prize.text.trim(), 'p_hours': h}, 'Duel lancé.')) {
            _need.clear();
            _prize.clear();
            await ref.read(duelsProvider.notifier).refresh();
          }
        }, w: widget.width),
      ]),
    );
  }
}

// ------------------------------------------------------------------ lives

/// Lives réellement en cours (écran 222 sans identifiant, V1) : voir LiveNowList (l10_ateliers.dart).
class LiveRoom extends StatelessWidget {
  const LiveRoom({super.key, this.width = 342, this.height = 600});
  final double width, height;

  @override
  Widget build(BuildContext context) => LiveNowList(width: width, height: height);
}

// ------------------------------------------------------------------ retraits en borne (casiers)

final pickupsProvider = NotifierProvider<RpcRows, List<Map<String, dynamic>>?>(() => RpcRows('pickups_list', const {'p_limit': 100}));

class PickupsPanel extends ConsumerWidget {
  const PickupsPanel({super.key, this.width = 342, this.height = 600});
  final double width, height;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (_signedOut(ref)) return _note(width, 'Connectez-vous avec un compte de gestion pour voir les retraits.');
    final rows = ref.watch(pickupsProvider);
    if (rows == null) return _note(width, 'Chargement…');
    if (ref.read(pickupsProvider.notifier).error) return _note(width, 'Accès réservé à la gestion, ou retraits indisponibles pour le moment.');
    if (rows.isEmpty) return _note(width, 'Aucune commande en casier pour le moment.');
    return SizedBox(
      width: width,
      height: height,
      child: ListView.separated(
        padding: EdgeInsets.zero,
        itemCount: rows.length,
        separatorBuilder: (_, _) => const Divider(height: 22, color: Color(0xFFF2EFF6)),
        itemBuilder: (_, i) {
          final p = rows[i];
          final ready = '${p['status']}' == 'ready';
          return Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('#${p['order']} · ${p['buyer']}', style: _st(13.5, w: FontWeight.w700)), const SizedBox(height: 2), Text('Casier ${p['locker']} · ${p['kiosk']} · ${dateCourte(p['ready_at'])}', style: _st(11.5, c: _grey))])),
            if (ready) _btn('Remettre', () async { if (await _run(context, 'pickup_collect', {'p_id': '${p['id']}'}, 'Remise enregistrée.')) await ref.read(pickupsProvider.notifier).refresh(); }) else Text('Remise', style: _st(11.5, w: FontWeight.w700, c: const Color(0xFF0F7A52))),
          ]);
        },
      ),
    );
  }
}

// ------------------------------------------------------------------ dossiers de mission, jalons, journal de projet, candidatures

final threadsProvider = NotifierProvider<RpcRows, List<Map<String, dynamic>>?>(() => TableRows('mission_messages', 'mission_id,body,created_at,missions(title)', order: 'created_at'));
final milestonesProvider = NotifierProvider<RpcRows, List<Map<String, dynamic>>?>(() => TableRows('mission_milestones', 'mission_id,position,title,amount,status,note,missions(title)', order: 'position', ascending: true));
final projectStepsProvider = NotifierProvider<RpcRows, List<Map<String, dynamic>>?>(() => TableRows('project_steps', 'title,happened_on,projects(title)', order: 'happened_on'));

class ApplicationsRows extends RpcRows {
  ApplicationsRows() : super('applications');
  @override
  Future<void> refresh() async {
    final rows = await Backend.myEngagements(kind: 'application');
    if (!ref.mounted) return;
    error = false;
    state = [for (final r in rows) Map<String, dynamic>.from(r)];
  }
}

final applicationsProvider = NotifierProvider<RpcRows, List<Map<String, dynamic>>?>(ApplicationsRows.new);

String milestoneStatus(Object? s) => switch ('$s') { 'submitted' => 'Livré', 'validated' => 'Validé', 'correction' => 'À corriger', _ => 'À venir' };

Widget threadsListing({double width = 342, double height = 600}) => MobileList(
      provider: threadsProvider,
      title: (r) => '${(r['missions'] as Map?)?['title'] ?? 'Mission'}',
      subtitle: (r) => '${r['body']} · ${dateCourte(r['created_at'])}',
      emptyText: 'Aucun message pour le moment.\nLe dossier de la mission s’ouvre une fois la mission attribuée.',
      width: width,
      height: height,
    );

Widget milestonesListing({double width = 342, double height = 600}) => MobileList(
      provider: milestonesProvider,
      title: (r) => 'Jalon ${r['position']} · ${r['title']}',
      subtitle: (r) => '${(r['missions'] as Map?)?['title'] ?? ''} · ${num.tryParse('${r['amount']}') == null ? '—' : fcfa(num.parse('${r['amount']}'))}',
      trailing: (r) => milestoneStatus(r['status']),
      emptyText: 'Aucun jalon pour le moment.',
      width: width,
      height: height,
    );

Widget projectStepsListing({double width = 342, double height = 600}) => MobileList(
      provider: projectStepsProvider,
      title: (r) => '${r['title']}',
      subtitle: (r) => '${(r['projects'] as Map?)?['title'] ?? ''} · ${dateCourte(r['happened_on'])}',
      emptyText: 'Aucune étape enregistrée pour le moment.',
      width: width,
      height: height,
    );

Widget applicationsListing({double width = 342, double height = 600}) => MobileList(
      provider: applicationsProvider,
      title: (r) => '${r['ref'] ?? 'Candidature'}',
      subtitle: (r) => 'Envoyée le ${dateCourte(r['created_at'])}',
      trailing: (r) => '${r['status'] ?? ''}' == 'active' ? 'Envoyée' : '${r['status'] ?? ''}',
      emptyText: 'Aucune candidature pour le moment.',
      width: width,
      height: height,
    );
