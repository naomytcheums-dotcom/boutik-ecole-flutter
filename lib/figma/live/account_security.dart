import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../gen.dart' show gDialog, gToast;
import '../i18n.dart' show Text;
import 'auth.dart' show sendPasswordResetLink, validPassword;
import 'backend.dart';

/// Sécurité du compte : changement du mot de passe (mot de passe actuel vérifié par le serveur, puis auth.updateUser) et fermeture de toutes les sessions.

enum PasswordChangeKind { done, wrongCurrent, sameAsOld, weak, needsCode, wrongCode, rateLimited, signedOut, offline, failed }

class PasswordChangeResult {
  const PasswordChangeResult(this.kind, [this.detail = '']);
  final PasswordChangeKind kind;

  /// Texte du serveur (cas « failed » uniquement), pour que l'erreur soit lisible plutôt que générique.
  final String detail;
  bool get ok => kind == PasswordChangeKind.done;
}

/// Messages affichés à l'utilisateur pour chaque issue.
String passwordChangeMessage(PasswordChangeResult r) => switch (r.kind) {
      PasswordChangeKind.done => 'Mot de passe modifié.',
      PasswordChangeKind.wrongCurrent => 'Le mot de passe actuel est incorrect.',
      PasswordChangeKind.sameAsOld => 'Choisissez un mot de passe différent de l’actuel.',
      PasswordChangeKind.weak => 'Mot de passe trop faible : ajoutez des caractères variés (au moins 8, une majuscule, un chiffre).',
      PasswordChangeKind.needsCode => 'Votre compte est protégé par la vérification en 2 étapes : saisissez le code à 6 chiffres de votre application d’authentification.',
      PasswordChangeKind.wrongCode => 'Code de vérification incorrect ou expiré.',
      PasswordChangeKind.rateLimited => 'Trop de tentatives rapprochées : réessayez dans quelques minutes.',
      PasswordChangeKind.signedOut => 'Votre session a expiré : reconnectez-vous puis réessayez.',
      PasswordChangeKind.offline => 'Connexion au serveur impossible. Vérifiez votre connexion puis réessayez.',
      PasswordChangeKind.failed => r.detail.isEmpty ? 'Le mot de passe n’a pas pu être modifié. Réessayez.' : 'Le mot de passe n’a pas pu être modifié : ${r.detail}',
    };

SupabaseClient? get _client {
  if (!Backend.ready) return null;
  try {
    return Supabase.instance.client;
  } catch (_) {
    return null;
  }
}

Uri _authUri(SupabaseClient c, String path, [Map<String, String>? query]) {
  final rest = Uri.parse(c.rest.url);
  return rest.replace(path: '/auth/v1/$path', queryParameters: query);
}

/// Contrôle le mot de passe actuel auprès du serveur SANS toucher à la session ouverte : une connexion séparée, aussitôt refermée.
/// Renvoie le jeton de la connexion de contrôle (réutilisé si le serveur exige une connexion récente), ou le résultat d'échec.
Future<({String? refresh, PasswordChangeResult? failure})> _verifyCurrentPassword(SupabaseClient c, String login, String password) async {
  try {
    final r = await http
        .post(
          _authUri(c, 'token', {'grant_type': 'password'}),
          headers: {'apikey': Backend.key, 'Content-Type': 'application/json'},
          body: jsonEncode({'email': login, 'password': password}),
        )
        .timeout(const Duration(seconds: 15));
    if (r.statusCode == 429) return (refresh: null, failure: const PasswordChangeResult(PasswordChangeKind.rateLimited));
    if (r.statusCode == 400 || r.statusCode == 401) return (refresh: null, failure: const PasswordChangeResult(PasswordChangeKind.wrongCurrent));
    if (r.statusCode != 200) return (refresh: null, failure: PasswordChangeResult(PasswordChangeKind.failed, 'le serveur a répondu ${r.statusCode}'));
    final d = jsonDecode(r.body);
    final refresh = d is Map ? d['refresh_token'] : null;
    final access = d is Map ? d['access_token'] : null;
    if (access is String) unawaited(_closeProbeSession(c, access));
    return (refresh: refresh is String ? refresh : null, failure: null);
  } on TimeoutException {
    return (refresh: null, failure: const PasswordChangeResult(PasswordChangeKind.offline));
  } catch (_) {
    return (refresh: null, failure: const PasswordChangeResult(PasswordChangeKind.offline));
  }
}

Future<void> _closeProbeSession(SupabaseClient c, String accessToken) async {
  try {
    await http
        .post(_authUri(c, 'logout', {'scope': 'local'}), headers: {'apikey': Backend.key, 'Authorization': 'Bearer $accessToken'})
        .timeout(const Duration(seconds: 8));
  } catch (_) {
    // la session de contrôle expire seule : rien à signaler à la personne
  }
}

PasswordChangeResult? _fromAuthError(AuthException e) {
  final code = (e.code ?? '').toLowerCase();
  final m = e.message.toLowerCase();
  if (code == 'same_password' || m.contains('different from the old')) return const PasswordChangeResult(PasswordChangeKind.sameAsOld);
  if (code == 'weak_password' || m.contains('weak')) return const PasswordChangeResult(PasswordChangeKind.weak);
  if (e.statusCode == '429' || m.contains('rate limit')) return const PasswordChangeResult(PasswordChangeKind.rateLimited);
  if (code == 'session_not_found' || code == 'session_expired' || (m.contains('session') && m.contains('not'))) return const PasswordChangeResult(PasswordChangeKind.signedOut);
  return null;
}

bool _needsRecentLogin(AuthException e) => (e.code ?? '').toLowerCase() == 'reauthentication_needed' || e.message.toLowerCase().contains('reauthentication');

bool _needsSecondFactor(AuthException e) => (e.code ?? '').toLowerCase() == 'insufficient_aal' || e.message.toLowerCase().contains('aal2');

/// Change le mot de passe du compte connecté : contrôle du mot de passe actuel, puis `auth.updateUser`.
/// Le serveur peut exiger une connexion récente (réglage « Secure password change ») : la connexion de contrôle, que la personne vient de
/// prouver par son mot de passe, remplace alors la session pour le nouvel essai. Un compte protégé par la vérification en 2 étapes
/// exige le code ([totpCode]) : sans lui, [PasswordChangeKind.needsCode] est renvoyé et rien n'est modifié.
Future<PasswordChangeResult> changePasswordRequest({required String current, required String next, String? totpCode}) async {
  final c = _client;
  final user = c?.auth.currentUser;
  if (c == null) return const PasswordChangeResult(PasswordChangeKind.offline);
  if (user == null) return const PasswordChangeResult(PasswordChangeKind.signedOut);
  final login = (user.email ?? '').trim();
  if (login.isEmpty) return const PasswordChangeResult(PasswordChangeKind.failed, 'ce compte n’a pas d’identifiant de connexion');
  if (current == next) return const PasswordChangeResult(PasswordChangeKind.sameAsOld);
  final probe = await _verifyCurrentPassword(c, login, current);
  if (probe.failure != null) return probe.failure!;

  Future<PasswordChangeResult?> attempt() async {
    try {
      await c.auth.updateUser(UserAttributes(password: next));
      return null;
    } on AuthException catch (e) {
      if (_needsRecentLogin(e) || _needsSecondFactor(e)) rethrow;
      return _fromAuthError(e) ?? PasswordChangeResult(PasswordChangeKind.failed, e.message);
    } catch (_) {
      return const PasswordChangeResult(PasswordChangeKind.offline);
    }
  }

  var swapped = false;
  var codeChecked = false;
  for (var round = 0; round < 3; round++) {
    try {
      final r = await attempt();
      return r ?? const PasswordChangeResult(PasswordChangeKind.done);
    } on AuthException catch (e) {
      if (_needsRecentLogin(e) && !swapped && probe.refresh != null) {
        swapped = true;
        try {
          await c.auth.setSession(probe.refresh!);
        } catch (_) {
          return const PasswordChangeResult(PasswordChangeKind.signedOut);
        }
        continue;
      }
      if (_needsSecondFactor(e) && !codeChecked) {
        final code = (totpCode ?? '').replaceAll(' ', '');
        if (!RegExp(r'^\d{6}$').hasMatch(code)) return const PasswordChangeResult(PasswordChangeKind.needsCode);
        final factors = await Backend.totpFactors();
        final verified = factors.where((f) => f.status == FactorStatus.verified).toList();
        if (verified.isEmpty) return PasswordChangeResult(PasswordChangeKind.failed, e.message);
        final err = await Backend.verifyTotp(verified.first.id, code);
        if (err != null) return const PasswordChangeResult(PasswordChangeKind.wrongCode);
        codeChecked = true;
        continue;
      }
      return PasswordChangeResult(PasswordChangeKind.failed, e.message);
    }
  }
  return const PasswordChangeResult(PasswordChangeKind.failed, 'le serveur redemande une confirmation');
}

const _ink = Color(0xFF111015);
const _grey = Color(0xFF4A4854);

TextStyle _st(double size, {FontWeight w = FontWeight.w400, Color c = _grey}) =>
    TextStyle(inherit: false, fontFamily: 'PlusJakartaSans', fontSize: size, fontWeight: w, color: c, height: 1.45, textBaseline: TextBaseline.alphabetic);

/// « Changer le mot de passe » (Centre de sécurité) : fenêtre à trois champs, erreurs lisibles, aucun faux succès.
Future<void> changePasswordFlow(WidgetRef ref, BuildContext context) async {
  if (!Backend.ready || _client?.auth.currentUser == null) {
    gToast(context, 'Connectez-vous pour changer votre mot de passe.');
    return;
  }
  final done = await gDialog<bool>(context: context, builder: (ctx) => _PasswordDialog(onForgot: () => sendPasswordResetLink(ref, context)));
  if (done == true && context.mounted) gToast(context, 'Mot de passe modifié.');
}

class _PasswordDialog extends StatefulWidget {
  const _PasswordDialog({required this.onForgot});
  final VoidCallback onForgot;
  @override
  State<_PasswordDialog> createState() => _PasswordDialogState();
}

class _PasswordDialogState extends State<_PasswordDialog> {
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _again = TextEditingController();
  final _code = TextEditingController();
  bool _busy = false, _show = false, _askCode = false;
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _again.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final err = _current.text.isEmpty
        ? 'Saisissez votre mot de passe actuel.'
        : validPassword(_next.text) ?? (_next.text != _again.text ? 'La confirmation ne correspond pas au nouveau mot de passe.' : null);
    if (err != null) return setState(() => _error = err);
    setState(() {
      _busy = true;
      _error = null;
    });
    final r = await changePasswordRequest(current: _current.text, next: _next.text, totpCode: _askCode ? _code.text : null);
    if (!mounted) return;
    if (r.ok) return Navigator.of(context).pop(true);
    setState(() {
      _busy = false;
      if (r.kind == PasswordChangeKind.needsCode || r.kind == PasswordChangeKind.wrongCode) _askCode = true;
      _error = passwordChangeMessage(r);
    });
  }

  Widget _field(TextEditingController c, String label, {TextInputType? type, int? max}) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TextField(
          controller: c,
          obscureText: !_show && max == null,
          enabled: !_busy,
          keyboardType: type,
          maxLength: max,
          decoration: InputDecoration(border: const OutlineInputBorder(), isDense: true, labelText: label, counterText: ''),
        ),
      );

  @override
  Widget build(BuildContext context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text('Changer le mot de passe', style: _st(17, w: FontWeight.w700, c: _ink)),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Saisissez votre mot de passe actuel, puis le nouveau (8 caractères minimum, une majuscule, un chiffre).', style: _st(13)),
            const SizedBox(height: 12),
            _field(_current, 'Mot de passe actuel'),
            _field(_next, 'Nouveau mot de passe'),
            _field(_again, 'Confirmer le nouveau mot de passe'),
            if (_askCode) _field(_code, 'Code à 6 chiffres (application d’authentification)', type: TextInputType.number, max: 6),
            Align(
              alignment: Alignment.centerLeft,
              child: GestureDetector(
                onTap: _busy ? null : () => setState(() => _show = !_show),
                child: Text(_show ? 'Masquer les mots de passe' : 'Afficher les mots de passe', style: _st(12.5, w: FontWeight.w600, c: const Color(0xFF5A3FE0))),
              ),
            ),
            if (_error != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(_error!, style: _st(12.5, w: FontWeight.w600, c: const Color(0xFFC0261B)))),
            const SizedBox(height: 6),
            TextButton(
              onPressed: _busy
                  ? null
                  : () {
                      Navigator.of(context).pop(false);
                      widget.onForgot();
                    },
              child: Text('Mot de passe oublié ? Recevoir un lien par e-mail', style: _st(12.5, w: FontWeight.w600, c: _grey)),
            ),
          ]),
        ),
        actions: [
          TextButton(onPressed: _busy ? null : () => Navigator.of(context).pop(false), child: Text('Annuler', style: _st(14))),
          TextButton(
            onPressed: _busy ? null : _submit,
            child: _busy
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.2, color: _ink))
                : Text('Modifier', style: _st(14, w: FontWeight.w700, c: _ink)),
          ),
        ],
      );
}

/// Message à afficher une fois l'application remise à zéro (après « Se déconnecter de tous les appareils ») : l'écran qui l'a lancé n'existe plus.
String? postLogoutNotice;

String? takePostLogoutNotice() {
  final n = postLogoutNotice;
  postLogoutNotice = null;
  return n;
}

/// Issue de « Se déconnecter de tous les appareils ».
typedef SessionsClosed = ({bool devicesCleared, bool revoked});

/// Retire les appareils de notification puis ferme toutes les sessions du compte (GoTrue, portée globale). Chaque appel a une limite de temps :
/// aucune panne réseau ne peut bloquer l'écran. L'ordre compte : l'appel de base de données se fait tant que la session existe encore
/// (la garde de session refuse ensuite toute requête de cette session).
Future<SessionsClosed> closeAllSessions() async {
  if (!Backend.ready) return (devicesCleared: true, revoked: true);
  final devices = await Backend.rpc('unregister_all_devices', const {}, timeout: const Duration(seconds: 8));
  final revoked = await Backend.signOutAll();
  return (devicesCleared: devices.error == null, revoked: revoked);
}

/// Fenêtre d'attente sans bouton (« Fermeture des sessions… ») : renvoie la fonction qui la ferme.
VoidCallback showBusyDialog(BuildContext context, String message) {
  final nav = Navigator.of(context, rootNavigator: true);
  var open = true;
  unawaited(showDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierColor: const Color(0x40111015),
    builder: (ctx) => PopScope(
      canPop: false,
      child: Center(
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: _ink)),
              const SizedBox(width: 16),
              Text(message, style: _st(14, w: FontWeight.w600, c: _ink)),
            ]),
          ),
        ),
      ),
    ),
  ));
  return () {
    if (!open) return;
    open = false;
    if (nav.mounted) nav.pop();
  };
}
