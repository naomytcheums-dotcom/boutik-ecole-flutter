import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import '../i18n.dart' show I18n;
import '../i18n.dart' show Text;
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../gen.dart' show gToast, gDialog;
import '../nav.dart';
import 'auth.dart';
import 'backend.dart';
import 'console.dart';
import 'device_prefs.dart';
import 'dictation_stub.dart' if (dart.library.js_interop) 'dictation_web.dart';
import 'entreprise.dart';
import 'l10_ui.dart' show l10Query;
import 'seller_edit.dart' show selectedListingProvider;
import 'store.dart';

/// Écrans qui demandaient une décision : assistante Kéla (brief par écrit, la voix n'est pas disponible), double authentification par
/// application (TOTP réelle), langue, contrôles d'une fiche calculés sur l'annonce réelle, produit sans 3D, règles de dépôt.

const _ink = Color(0xFF111015);
const _grey = Color(0xFF57545F);
TextStyle _st(double size, {FontWeight w = FontWeight.w500, Color c = _ink}) => TextStyle(fontFamily: 'PlusJakartaSans', fontSize: size, fontWeight: w, color: c);

Widget _note(double w, String t, {double h = 120}) => Container(width: w, height: h, alignment: Alignment.center, padding: const EdgeInsets.symmetric(horizontal: 24), child: Text(t, textAlign: TextAlign.center, style: _st(13, c: _grey).copyWith(height: 1.5)));
Widget _btn(String t, VoidCallback f, {bool dark = true, double? w}) => GestureDetector(onTap: f, child: Container(width: w, padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13), alignment: Alignment.center, decoration: BoxDecoration(color: dark ? _ink : Colors.white, borderRadius: BorderRadius.circular(24), border: dark ? null : Border.all(color: const Color(0xFFE6E1EE))), child: Text(t, style: _st(13.5, w: FontWeight.w700, c: dark ? Colors.white : _ink))));
bool _out(WidgetRef ref) => ref.watch(authProvider.select((a) => a.current == null));

// ------------------------------------------------------------------ Kéla : brief par écrit

class KelaBrief extends ConsumerStatefulWidget {
  const KelaBrief({super.key, this.width = 342, this.height = 620});
  final double width, height;
  @override
  ConsumerState<KelaBrief> createState() => _KelaBriefState();
}

/// Discussion avec Kéla : le texte écrit ou dicté au micro est envoyé tel quel à l'IA (fonction Edge « kela-chat »), qui répond et, s'il y a un
/// besoin à confier à des étudiants, propose un brouillon de besoin à créer. Sans clé d'IA côté serveur, Kéla le dit : aucune réponse inventée.
class _KelaBriefState extends ConsumerState<KelaBrief> {
  final _text = TextEditingController();
  final _scroll = ScrollController();
  final _dict = Dictation();
  final List<({bool mine, String text})> _msgs = [];
  Map<String, dynamic>? _brief;
  bool _busy = false, _listening = false;

  @override
  void dispose() {
    _dict.stop();
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send([String? override]) async {
    final t = (override ?? _text.text).trim();
    if (t.length < 2 || _busy) return;
    setState(() {
      _msgs.add((mine: true, text: t));
      _text.clear();
      _busy = true;
      _brief = null;
    });
    _toEnd();
    String reply;
    try {
      final history = [for (final m in _msgs.take(_msgs.length - 1)) {'role': m.mine ? 'user' : 'assistant', 'content': m.text}];
      final r = await Supabase.instance.client.functions.invoke('kela-chat', body: {'message': t, 'history': history});
      final d = r.data;
      reply = d is Map && d['reply'] is String ? d['reply'] as String : 'Kéla n’a pas pu répondre pour le moment.';
      if (d is Map && d['brief'] is Map) _brief = Map<String, dynamic>.from(d['brief'] as Map);
    } on FunctionException catch (e) {
      final d = e.details;
      reply = d is Map && d['message'] is String ? d['message'] as String : 'Kéla est momentanément indisponible.';
    } catch (_) {
      reply = 'Kéla est momentanément indisponible. Vérifiez votre connexion.';
    }
    if (!mounted) return;
    setState(() {
      _msgs.add((mine: false, text: reply));
      _busy = false;
    });
    _toEnd();
  }

  void _toEnd() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) _scroll.animateTo(_scroll.position.maxScrollExtent + 120, duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
      });

  void _mic() {
    if (_listening) {
      _dict.stop();
      return;
    }
    if (!_dict.supported) {
      gToast(context, 'La dictée vocale n’est pas disponible sur ce navigateur. Écrivez votre message.');
      return;
    }
    setState(() => _listening = true);
    _dict.start(
      onText: (t, fin) {
        if (!mounted) return;
        setState(() => _text.text = t);
        // le texte dicté est traité directement par l'IA dès que la phrase est terminée
        if (fin && t.isNotEmpty) _send(t);
      },
      onEnd: () {
        if (mounted) setState(() => _listening = false);
      },
      onError: (e) {
        if (!mounted) return;
        setState(() => _listening = false);
        gToast(context, e == 'not-allowed' ? 'Autorisez le micro dans votre navigateur pour dicter.' : e == 'no-speech' ? 'Aucune voix détectée.' : 'La dictée n’a pas fonctionné.');
      },
    );
  }

  Future<void> _createDraft() async {
    final b = _brief;
    if (b == null) return;
    final budget = (b['budget'] as num?)?.toInt();
    final r = await Backend.rpc('save_mission', {'p_id': null, 'p_title': '${b['title'] ?? 'Besoin'}', 'p_description': '${b['description'] ?? ''}', 'p_budget_min': budget, 'p_budget_max': budget, 'p_deadline': null, 'p_publish': false, 'p_kind': 'besoin'});
    if (!mounted) return;
    if (r.error != null) {
      gToast(context, Backend.userMessage(r.error!));
      return;
    }
    setState(() => _brief = null);
    gToast(context, 'Brouillon de besoin créé. Retrouvez-le dans vos briefs pour le publier.');
    await ref.read(myMissionDraftsProvider.notifier).refresh();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.width;
    if (_out(ref)) return _note(w, 'Connectez-vous pour parler à Kéla.');
    return SizedBox(
      width: w,
      height: widget.height,
      child: Column(children: [
        Expanded(
          child: _msgs.isEmpty
              ? Center(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: Text('Parlez ou écrivez à Kéla : décrivez votre besoin (logo, affiche, vidéo…), posez une question sur une commande ou une mission.', textAlign: TextAlign.center, style: _st(13, c: _grey).copyWith(height: 1.5))))
              : ListView.builder(
                  controller: _scroll,
                  itemCount: _msgs.length + (_busy ? 1 : 0) + (_brief != null ? 1 : 0),
                  itemBuilder: (_, i) {
                    if (i < _msgs.length) {
                      final m = _msgs[i];
                      return Align(alignment: m.mine ? Alignment.centerRight : Alignment.centerLeft, child: Container(constraints: BoxConstraints(maxWidth: w * 0.82), margin: const EdgeInsets.symmetric(vertical: 4), padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10), decoration: BoxDecoration(color: m.mine ? _ink : Colors.white, borderRadius: BorderRadius.circular(18), border: m.mine ? null : Border.all(color: const Color(0xFFECE8F2))), child: Text(m.text, style: _st(13.5, c: m.mine ? Colors.white : _ink).copyWith(height: 1.45))));
                    }
                    if (_busy && i == _msgs.length) return Align(alignment: Alignment.centerLeft, child: Padding(padding: const EdgeInsets.all(8), child: Text('Kéla réfléchit…', style: _st(12, c: _grey))));
                    final b = _brief!;
                    return Container(margin: const EdgeInsets.symmetric(vertical: 8), padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: const Color(0xFFEEE9FF), borderRadius: BorderRadius.circular(18)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Brief proposé', style: _st(12, w: FontWeight.w800, c: const Color(0xFF5A3FE0))), const SizedBox(height: 4), Text('${b['title']}', style: _st(14, w: FontWeight.w700)), Text('${b['description']}${b['budget'] == null || num.tryParse('${b['budget']}') == null ? '' : '\nBudget : ${fcfa(num.parse('${b['budget']}'))}'}', style: _st(12.5, c: _grey)), const SizedBox(height: 10), _btn('Créer le brouillon de besoin', _createDraft)]));
                  },
                ),
        ),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: TextField(controller: _text, minLines: 1, maxLines: 3, onSubmitted: (_) => _send(), decoration: InputDecoration(hintText: _listening ? 'Je vous écoute…' : 'Écrivez ou parlez à Kéla', filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: BorderSide.none), contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12)))),
          const SizedBox(width: 6),
          GestureDetector(onTap: _mic, child: Container(width: 44, height: 44, decoration: BoxDecoration(shape: BoxShape.circle, color: _listening ? const Color(0xFFE5484D) : Colors.white, border: Border.all(color: const Color(0xFFE6E1EE))), child: Icon(_listening ? Icons.stop_rounded : Icons.mic_none_rounded, color: _listening ? Colors.white : _ink))),
          const SizedBox(width: 6),
          GestureDetector(onTap: () => _send(), child: Container(width: 44, height: 44, decoration: const BoxDecoration(shape: BoxShape.circle, color: _ink), child: const Icon(Icons.arrow_upward_rounded, color: Colors.white))),
        ]),
      ]),
    );
  }
}

final myMissionDraftsProvider = NotifierProvider<RpcRows, List<Map<String, dynamic>>?>(() => TableRows('missions', 'title,status,created_at,client_id', order: 'created_at', ownerColumn: 'client_id', limit: 100));

class KelaRecent extends ConsumerWidget {
  const KelaRecent({super.key, this.width = 342, this.height = 560});
  final double width, height;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (_out(ref)) return _note(width, 'Connectez-vous pour voir vos briefs.');
    final all = ref.watch(myMissionDraftsProvider);
    if (all == null) return _note(width, 'Chargement…');
    final uid = Backend.userId;
    final mine = [for (final r in all) if (uid != null && '${r['client_id']}' == uid) r];
    return SizedBox(
      width: width,
      height: height,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Vos briefs', style: _st(17, w: FontWeight.w800)),
        const SizedBox(height: 10),
        if (mine.isEmpty)
          Expanded(child: _note(width, 'Aucun brief pour le moment.\nÉcrivez votre besoin à Kéla pour créer le premier.'))
        else
          Expanded(
            child: ListView.separated(
              padding: EdgeInsets.zero,
              itemCount: mine.length,
              separatorBuilder: (_, _) => const Divider(height: 20, color: Color(0xFFF2EFF6)),
              itemBuilder: (_, i) => Row(children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('${mine[i]['title']}', maxLines: 2, overflow: TextOverflow.ellipsis, style: _st(13.5, w: FontWeight.w700)), const SizedBox(height: 2), Text('Créé le ${dateCourte(mine[i]['created_at'])}', style: _st(11.5, c: _grey))])),
                Text(missionStatus(mine[i]['status']), style: _st(11.5, w: FontWeight.w700, c: const Color(0xFF5A3FE0))),
              ]),
            ),
          ),
      ]),
    );
  }
}

class KelaMenu extends ConsumerWidget {
  const KelaMenu({super.key, this.width = 342});
  final double width;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.watch(authProvider.select((s) => s.current));
    return SizedBox(
      width: width,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(a == null ? 'Bonjour' : 'Bonjour ${a.name.split(' ').first}', style: _st(22, w: FontWeight.w800)),
        const SizedBox(height: 4),
        Text('Que fait-on aujourd’hui ?', style: _st(13.5, c: _grey)),
        const SizedBox(height: 20),
        _btn('Écrire mon besoin à Kéla', () => gOpen(context, '230'), w: width),
        const SizedBox(height: 12),
        _btn('Voir mes briefs', () => gOpen(context, '232'), dark: false, w: width),
        const SizedBox(height: 12),
        _btn('Publier un besoin', () => gOpen(context, '90'), dark: false, w: width),
        const SizedBox(height: 12),
        _btn('Découvrir les talents', () => gOpen(context, '70'), dark: false, w: width),
      ]),
    );
  }
}

// ------------------------------------------------------------------ produit sans 3D

class ProductNoModel extends ConsumerWidget {
  const ProductNoModel({super.key, this.width = 342});
  final double width;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final title = l10Query(context, 'produit');
    final p = title.isEmpty ? null : productByTitle(title);
    return SizedBox(
      width: width,
      child: SingleChildScrollView(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (p != null) ...[
          ClipRRect(borderRadius: BorderRadius.circular(22), child: Image.asset(p.image, width: width, height: 220, fit: BoxFit.cover, errorBuilder: (_, _, _) => Container(width: width, height: 220, color: const Color(0xFFF2EFF6)))),
          const SizedBox(height: 14),
          Text(p.title, style: _st(17, w: FontWeight.w800)),
          const SizedBox(height: 6),
        ],
        Text('Le jumeau 3D et l’aperçu en réalité augmentée ne sont pas encore disponibles dans Boutik-École.${p == null ? '' : ' Seule la photo de l’annonce est affichée.'}', style: _st(13, c: _grey).copyWith(height: 1.5)),
        const SizedBox(height: 14),
        if (p != null) _btn('Voir la fiche du produit', () { ref.read(selectedProductProvider.notifier).select(p.title); gOpen(context, '05'); }, dark: false, w: width) else _btn('Parcourir les produits', () => gTab(context, '04'), dark: false, w: width),
      ])),
    );
  }
}

// ------------------------------------------------------------------ double authentification (application)

/// Vrai si la vérification en 2 étapes (application d'authentification) est active sur le compte connecté.
final mfaActiveProvider = FutureProvider.autoDispose<bool>(
  (ref) async => (await Backend.totpFactors(strict: true)).any((f) => f.status == FactorStatus.verified),
  retry: (_, _) => null,
);

/// Règle réelle de la plateforme : la protection est facultative pour tous les comptes (aucune obligation n'est appliquée par le serveur) ;
/// une fois activée, le code est exigé à l'ouverture de session et pour les opérations sensibles. Le réglage « Double authentification
/// obligatoire » de l'administration n'est pas encore relié au serveur : la décision de l'imposer à l'équipe reste au propriétaire.
String mfaObligationText({required bool staff}) => staff
    ? 'Équipe et administration : cette protection n’est pas encore imposée par la plateforme (elle reste facultative), mais elle est fortement recommandée. Une fois activée, le code est exigé pour les actions d’administration sensibles.'
    : 'Facultative : vous choisissez de l’activer pour mieux protéger votre compte. Une fois activée, le code est demandé à l’ouverture de la session et pour les opérations sensibles (paiements, retraits, suppression du compte).';

class MfaPanel extends ConsumerStatefulWidget {
  const MfaPanel({super.key, this.width = 342});
  final double width;
  @override
  ConsumerState<MfaPanel> createState() => _MfaPanelState();
}

class _MfaPanelState extends ConsumerState<MfaPanel> {
  final _code = TextEditingController();
  bool? _active;
  String? _factorId, _secret, _uri, _error, _qr;
  bool _busy = false;
  int? _remaining;

  /// Crée 8 codes de secours (session aal2) et les montre UNE seule fois.
  Future<void> _codes() async {
    final r = await Backend.backupCodesGenerate();
    if (!mounted) return;
    if (r.error != null) {
      setState(() => _error = r.error);
      return;
    }
    setState(() => _remaining = r.codes.length);
    final text = r.codes.join('\n');
    await gDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        title: Text('Vos codes de secours', style: _st(16, w: FontWeight.w700)),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Notez-les dans un endroit sûr : ils ne seront plus affichés. Chacun ne sert qu’une fois si vous perdez votre téléphone. Les anciens codes ne fonctionnent plus.', style: _st(12.5, c: _grey).copyWith(height: 1.45)),
          const SizedBox(height: 12),
          Container(width: double.infinity, padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: const Color(0xFFF2EFF6), borderRadius: BorderRadius.circular(14)), child: SelectableText(text, style: _st(15, w: FontWeight.w700))),
        ]),
        actions: [
          TextButton(
            onPressed: () async {
              try {
                await Clipboard.setData(ClipboardData(text: text));
                if (ctx.mounted) gToast(ctx, 'Codes copiés');
              } catch (_) {
                if (ctx.mounted) gToast(ctx, 'Copie refusée : recopiez les codes à la main.');
              }
            },
            child: const Text('Copier'),
          ),
          FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('J’ai noté mes codes')),
        ],
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  SupabaseClient? get _c {
    try {
      return Backend.ready ? Supabase.instance.client : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> _load() async {
    final c = _c;
    if (c == null || c.auth.currentUser == null) {
      if (mounted) setState(() => _error = 'La double authentification n’est pas disponible pour le moment.');
      return;
    }
    try {
      final f = await c.auth.mfa.listFactors();
      if (!mounted) return;
      final on = f.totp.any((x) => x.status == FactorStatus.verified);
      setState(() => _active = on);
      if (on) {
        final n = await Backend.backupCodesRemaining();
        if (mounted) setState(() => _remaining = n);
      }
    } catch (_) {
      if (mounted) setState(() => _error = 'La double authentification n’est pas disponible pour le moment.');
    }
  }

  Future<void> _enroll() async {
    final c = _c;
    if (c == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      // un facteur jamais vérifié (activation abandonnée) est retiré avant d'en créer un nouveau
      for (final x in (await c.auth.mfa.listFactors()).all) {
        if (x.status == FactorStatus.unverified) await c.auth.mfa.unenroll(x.id);
      }
      final r = await c.auth.mfa.enroll(factorType: FactorType.totp, issuer: 'Boutik-École', friendlyName: 'Application ${DateTime.now().millisecondsSinceEpoch}');
      if (!mounted) return;
      setState(() {
        _factorId = r.id;
        _secret = r.totp?.secret;
        _uri = r.totp?.uri;
        _qr = r.totp?.qrCode;
      });
    } on AuthException catch (e) {
      final off = (e.code ?? '').contains('not_enabled') || e.message.toLowerCase().contains('disabled') || e.message.toLowerCase().contains('not enabled');
      if (mounted) setState(() => _error = off ? 'La vérification en 2 étapes n’est pas activée sur le serveur : elle doit d’abord être autorisée par l’administrateur technique.' : 'Activation impossible : ${e.message}');
    } catch (_) {
      if (mounted) setState(() => _error = 'Activation impossible pour le moment. Vérifiez votre connexion puis réessayez.');
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _verify() async {
    final c = _c;
    final id = _factorId;
    if (c == null || id == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await c.auth.mfa.challengeAndVerify(factorId: id, code: _code.text.trim());
      if (!mounted) return;
      setState(() {
        _active = true;
        _factorId = null;
        _secret = null;
        _code.clear();
      });
      gToast(context, 'Double authentification activée.');
      await _codes();
    } catch (e) {
      if (mounted) setState(() => _error = 'Code incorrect ou expiré.');
    }
    if (mounted) setState(() => _busy = false);
  }

  /// Désactiver la protection exige la confirmation de la personne ET un code valide : sans cela, une session volée la retirerait.
  Future<void> _disable() async {
    final c = _c;
    if (c == null) return;
    final code = await gDialog<String>(
      context: context,
      builder: (ctx) {
        final ctrl = TextEditingController();
        return AlertDialog(
          backgroundColor: Colors.white,
          title: Text('Désactiver la vérification en 2 étapes ?', style: _st(16, w: FontWeight.w700)),
          content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Votre compte ne sera plus protégé que par le mot de passe. Saisissez le code à 6 chiffres affiché par votre application d’authentification pour confirmer.', style: _st(13, c: _grey).copyWith(height: 1.45)),
            const SizedBox(height: 12),
            TextField(controller: ctrl, autofocus: true, keyboardType: TextInputType.number, maxLength: 6, decoration: const InputDecoration(border: OutlineInputBorder(), counterText: '', labelText: 'Code à 6 chiffres')),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Garder la protection')),
            FilledButton(onPressed: () => Navigator.pop(ctx, ctrl.text.replaceAll(' ', '')), child: const Text('Désactiver')),
          ],
        );
      },
    );
    if (code == null || !mounted) return;
    if (!RegExp(r'^\d{6}$').hasMatch(code)) {
      setState(() => _error = 'Saisissez les 6 chiffres du code : la protection reste active.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final f = await c.auth.mfa.listFactors();
      final verified = f.totp.where((x) => x.status == FactorStatus.verified).toList();
      if (verified.isNotEmpty) {
        final err = await Backend.verifyTotp(verified.first.id, code);
        if (err != null) {
          if (mounted) setState(() => _error = '$err La protection reste active.');
          if (mounted) setState(() => _busy = false);
          return;
        }
      }
      for (final x in f.totp) {
        await c.auth.mfa.unenroll(x.id);
      }
      if (mounted) setState(() => _active = false);
    } catch (_) {
      if (mounted) setState(() => _error = 'Désactivation impossible pour le moment.');
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.width;
    if (_out(ref)) return _note(w, 'Connectez-vous pour gérer la vérification en 2 étapes.');
    if (_error != null && _active == null) return _note(w, _error!);
    if (_active == null) return _note(w, 'Chargement…');
    return SizedBox(
      width: w,
      child: SingleChildScrollView(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(_active! ? 'Vérification en 2 étapes active' : 'Vérification en 2 étapes désactivée', style: _st(17, w: FontWeight.w800, c: _active! ? const Color(0xFF0F7A52) : _ink)),
        const SizedBox(height: 6),
        Text('Un code à 6 chiffres, généré par une application d’authentification (Google Authenticator, Authy…), est demandé en plus du mot de passe.', style: _st(12.5, c: _grey).copyWith(height: 1.5)),
        const SizedBox(height: 8),
        Text(mfaObligationText(staff: ref.watch(authProvider.select((a) => (a.current?.staff ?? '').isNotEmpty))), style: _st(12.5, w: FontWeight.w600, c: _ink).copyWith(height: 1.5)),
        const SizedBox(height: 16),
        if (_factorId != null) ...[
          if (_qr != null && _qr!.isNotEmpty) Center(child: Padding(padding: const EdgeInsets.only(bottom: 12), child: SizedBox(width: 170, height: 170, child: SvgPicture.string(_qr!)))),
          Text('1. Scannez ce code avec votre application, ou ajoutez un compte avec la clé personnelle de votre compte :', style: _st(13, w: FontWeight.w600)),
          const SizedBox(height: 6),
          Container(width: w, padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: const Color(0xFFF2EFF6), borderRadius: BorderRadius.circular(14)), child: SelectableText(_secret ?? _uri ?? '', style: _st(13, w: FontWeight.w700))),
          const SizedBox(height: 12),
          Text('2. Saisissez le code affiché :', style: _st(13, w: FontWeight.w600)),
          const SizedBox(height: 6),
          TextField(controller: _code, keyboardType: TextInputType.number, maxLength: 6, decoration: const InputDecoration(border: OutlineInputBorder(), counterText: '')),
          const SizedBox(height: 10),
          _btn(_busy ? 'Vérification…' : 'Valider le code', _busy ? () {} : _verify, w: w),
        ] else if (_active!) ...[
          Text(_remaining == null ? 'Codes de secours : état indisponible.' : (_remaining == 0 ? 'Aucun code de secours : créez-en pour pouvoir récupérer votre compte si vous perdez votre téléphone.' : 'Codes de secours restants : $_remaining'), style: _st(12.5, c: _grey).copyWith(height: 1.5)),
          const SizedBox(height: 10),
          _btn(_remaining == null || _remaining == 0 ? 'Créer des codes de secours' : 'Recréer des codes de secours', _busy ? () {} : _codes, dark: false, w: w),
          const SizedBox(height: 10),
          _btn('Désactiver', _busy ? () {} : _disable, dark: false, w: w),
        ] else
          _btn(_busy ? 'Préparation…' : 'Activer la vérification en 2 étapes', _busy ? () {} : _enroll, w: w),
        if (_error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_error!, style: _st(12.5, c: const Color(0xFFC0392B)))),
      ])),
    );
  }
}

// ------------------------------------------------------------------ langue

class LanguagePanel extends StatefulWidget {
  const LanguagePanel({super.key, this.width = 342});
  final double width;

  @override
  State<LanguagePanel> createState() => _LanguagePanelState();
}

class _LanguagePanelState extends State<LanguagePanel> {
  bool _enReady = false;

  @override
  void initState() {
    super.initState();
    I18n.notifier.addListener(_on);
    I18n.available().then((v) {
      if (mounted) setState(() => _enReady = v);
    });
  }

  @override
  void dispose() {
    I18n.notifier.removeListener(_on);
    super.dispose();
  }

  void _on() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final width = widget.width;
    final lang = I18n.lang;
    Widget row(String code, String name, String state) {
      final on = lang == code;
      return Semantics(
        button: true,
        selected: on,
        label: name,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () async {
            if (code == 'en' && !_enReady) return gToast(context, 'La traduction anglaise est en cours de finalisation : elle sera disponible très bientôt.');
            await I18n.setLang(code);
            if (context.mounted) gToast(context, code == 'en' ? 'Language changed: English.' : 'Langue modifiée : français.');
          },
          child: Container(
            width: width,
            margin: const EdgeInsets.only(bottom: 8),
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: on ? _ink : const Color(0xFFECE8F2), width: on ? 2 : 1)),
            child: Row(children: [
              Expanded(child: Text(name, style: _st(15, w: FontWeight.w700))),
              Text(on || (code == 'en' && !_enReady) ? state : '', style: _st(12, w: FontWeight.w700, c: on ? const Color(0xFF0F7A52) : _grey)),
            ]),
          ),
        ),
      );
    }

    return SizedBox(
      width: width,
      child: SingleChildScrollView(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        row('fr', 'Français', 'Actif'),
        row('en', 'English', _enReady ? 'Active' : 'Bientôt disponible'),
        const SizedBox(height: 2),
        Text('Le changement s’applique tout de suite à toute l’application. Les textes traduits sont enregistrés dans l’application : aucune connexion n’est nécessaire.', style: _st(11.5, c: _grey).copyWith(height: 1.35)),
      ])),
    );
  }
}

// ------------------------------------------------------------------ contrôles d'une fiche

final checkListingsProvider = NotifierProvider<RpcRows, List<Map<String, dynamic>>?>(() => TableRows('listings', 'id,title,description,price,stock,images,status,seller_id,category', order: 'created_at', ownerColumn: 'seller_id', neq: const {'status': 'removed'}, limit: 200));

class ListingChecks extends ConsumerWidget {
  const ListingChecks({super.key, this.width = 342});
  final double width;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (_out(ref)) return _note(width, 'Connectez-vous pour voir les contrôles de votre fiche.');
    final all = ref.watch(checkListingsProvider);
    if (all == null) return _note(width, 'Chargement…');
    final uid = Backend.userId;
    final mine = [for (final r in all) if (uid != null && '${r['seller_id']}' == uid) r];
    if (mine.isEmpty) return _note(width, 'Vous n’avez pas encore d’annonce à contrôler.');
    // l'annonce ouverte depuis « Mon catalogue » si elle existe, sinon la plus récente
    final chosen = ref.watch(selectedListingProvider);
    final l = mine.firstWhere((r) => '${r['id']}' == chosen, orElse: () => mine.first);
    final images = (l['images'] as List?) ?? const [];
    final price = ((l['price'] as num?) ?? 0).toInt();
    final service = '${l['category']}' == 'Services';
    final checks = <(String, bool)>[
      ('Titre renseigné (3 caractères minimum)', '${l['title']}'.trim().length >= 3),
      ('Description détaillée (20 caractères minimum)', '${l['description'] ?? ''}'.trim().length >= 20),
      (service ? 'Tarif de 500 FCFA minimum, ou « Sur devis »' : 'Prix de 500 FCFA minimum', price >= 500 || (service && price == 0)),
      ('Quantité renseignée', service || l['stock'] != null),
      ('Au moins une photo', images.isNotEmpty),
    ];
    final ok = checks.where((c) => c.$2).length;
    return SizedBox(
      width: width,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${l['title']}', style: _st(17, w: FontWeight.w800)),
        const SizedBox(height: 4),
        Text('$ok / ${checks.length} contrôles réussis', style: _st(13, w: FontWeight.w700, c: ok == checks.length ? const Color(0xFF0F7A52) : const Color(0xFF8F5400))),
        const SizedBox(height: 14),
        for (final c in checks) Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Row(children: [Icon(c.$2 ? Icons.check_circle : Icons.error_outline, size: 22, color: c.$2 ? const Color(0xFF1F9D6B) : const Color(0xFFD98200)), const SizedBox(width: 12), Expanded(child: Text(c.$1, style: _st(13.5, w: FontWeight.w600))), Text(c.$2 ? 'Réussi' : 'À corriger', style: _st(11.5, w: FontWeight.w700, c: c.$2 ? const Color(0xFF0F7A52) : const Color(0xFF8F5400)))])),
      ]),
    );
  }
}

class DepositRules extends StatelessWidget {
  const DepositRules({super.key, this.width = 342});
  final double width;

  @override
  Widget build(BuildContext context) {
    Widget r(String a, String b) => Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [SizedBox(width: 120, child: Text(a, style: _st(12.5, c: _grey))), Expanded(child: Text(b, style: _st(13, w: FontWeight.w600)))]));
    return SizedBox(
      width: width,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Règles de dépôt', style: _st(17, w: FontWeight.w800)),
        const SizedBox(height: 8),
        r('Types autorisés', 'JPG · PNG · WebP · PDF · MP4 · ZIP'),
        r('Taille maximale', '5 Mo image · 200 Mo vidéo'),
        const SizedBox(height: 10),
        Text('Les fichiers se déposent depuis le formulaire de l’annonce ; aucun fichier n’est listé ici tant que vous n’en avez pas déposé.', style: _st(12, c: _grey).copyWith(height: 1.5)),
      ]),
    );
  }
}

class InstitutionLine extends ConsumerWidget {
  const InstitutionLine({super.key, this.width = 342});
  final double width;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.watch(authProvider.select((s) => s.current));
    return SizedBox(width: width, child: Text(a == null || a.institution.isEmpty ? 'Institution non renseignée' : 'Institution : ${a.institution}', style: _st(13.5, w: FontWeight.w600)));
  }
}

/// Réglages d'accessibilité mémorisés sur l'appareil (écran 149) : mêmes interrupteurs que l'écran 186.
final accessProvider149 = accessPrefsProvider;

// ------------------------------------------------------------------ pages de texte modifiables (contenus éditoriaux)

final cmsPagesProvider = NotifierProvider<RpcRows, List<Map<String, dynamic>>?>(() => TableRows('cms_items', 'kind,title,body,active,updated_at', order: 'updated_at'));

/// Page de texte fixe modifiable : si un contenu actif de type « page » porte ce titre (créé depuis la gestion des contenus, écran 264),
/// il remplace le texte de la maquette ; sinon le texte d'origine reste affiché.
class CmsPageOverlay extends ConsumerWidget {
  const CmsPageOverlay({super.key, required this.title, this.width = 390, this.height = 700, this.legacyTitle});
  final String title;

  /// Ancien titre de la page éditoriale (compatibilité des pages déjà créées par l'administrateur après un changement de libellé).
  final String? legacyTitle;
  final double width, height;

  List<dynamic> _trouvees(Iterable<dynamic>? all) {
    final titles = {title.toLowerCase(), if (legacyTitle != null) legacyTitle!.toLowerCase()};
    return all?.where((r) => '${r['kind']}' == 'page' && r['active'] == true && titles.contains('${r['title']}'.trim().toLowerCase())).toList() ?? const [];
  }

  /// L'administrateur a-t-il publié cette page ?
  bool publiee(Iterable<dynamic>? all) => _trouvees(all).isNotEmpty;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hit = _trouvees(ref.watch(cmsPagesProvider));
    if (hit.isEmpty) return const SizedBox.shrink();
    final r = hit.first;
    return Container(
      width: width,
      height: height,
      color: const Color(0xFFF7F6F4),
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      child: SingleChildScrollView(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('${r['title']}', style: _st(20, w: FontWeight.w800)), const SizedBox(height: 4), Text('Mis à jour le ${dateCourte(r['updated_at'])}', style: _st(11.5, c: _grey)), const SizedBox(height: 16), Text('${r['body']}', style: _st(14).copyWith(height: 1.6))])),
    );
  }
}
