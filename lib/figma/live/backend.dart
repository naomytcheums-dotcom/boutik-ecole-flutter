import 'connectivity_stub.dart' if (dart.library.js_interop) 'connectivity_web.dart' show browserOnline;
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth.dart';
import 'session_revoked.dart' show sessionAwareHttpClient;
import 'media_access.dart' show MediaAccess;
import 'commerce_logic.dart' show cartIssuesMessage;
import 'seller.dart' show Listing;
import '../../data/demo/section_a_demo.dart' show CartLine;

/// Connexion à la base Supabase (projet « boutik-ecole »).
/// La clé « publishable » est publique par conception : la sécurité repose sur les règles RLS de la base.
/// Sans connexion (tests, hors ligne) toutes les méthodes sont sans effet et l'application reste fonctionnelle.
class Backend {
  /// Production par défaut ; un environnement de test isolé se choisit au build :
  /// `flutter build web --dart-define=BE_URL=http://127.0.0.1:54321 --dart-define=BE_KEY=<clé publishable locale>`.
  static const url = String.fromEnvironment('BE_URL', defaultValue: 'https://zxqcnmgwhtbxkdpjqtlr.supabase.co');
  static const key = String.fromEnvironment('BE_KEY', defaultValue: 'sb_publishable_yYEzuivRZlBnVOkuMCiSow_syCjss01');
  static bool ready = false;

  /// Vrai entre l'ouverture du lien de réinitialisation reçu par e-mail (événement passwordRecovery) et le changement
  /// effectif du mot de passe : l'écran 16 n'enregistre un nouveau mot de passe que dans cet état.
  static final recovery = ValueNotifier<bool>(false);

  static Future<void> init() async {
    try {
      await Supabase.initialize(
        url: url,
        publishableKey: key,
        httpClient: sessionAwareHttpClient(), // session révoquée / compte suspendu côté serveur : déconnexion locale propre
      );
      ready = true;
      // gotrue rejoue les événements passés : le passwordRecovery émis pendant l'initialisation est bien reçu ici.
      Supabase.instance.client.auth.onAuthStateChange.listen((s) {
        if (s.event == AuthChangeEvent.passwordRecovery) recovery.value = true;
      });
      await Future<void>.delayed(Duration.zero);
    } catch (_) {
      ready = false;
    }
  }

  /// Envoie le lien de réinitialisation (flux PKCE : le lien doit être ouvert dans ce même navigateur).
  /// Supabase répond de la même façon que le compte existe ou non : aucune information sur l'existence d'un compte ne fuit.
  static Future<String?> resetPassword(String email) async {
    final c = _c;
    if (c == null) return 'Connexion au serveur impossible.';
    try {
      await c.auth.resetPasswordForEmail(email, redirectTo: recoveryRedirect());
      return null;
    } on AuthException catch (e) {
      final m = e.message.toLowerCase();
      if (e.statusCode == '429' || m.contains('rate limit') || m.contains('security purposes')) {
        return 'Trop de demandes rapprochées : réessayez dans quelques minutes.';
      }
      return 'Envoi impossible : ${e.message}';
    } catch (_) {
      return 'Connexion au serveur impossible. Réessayez.';
    }
  }

  /// Adresse de retour du lien de réinitialisation : le site en production, jamais un localhost (le lien serait inutilisable
  /// pour le destinataire). Elle doit figurer dans les « Redirect URLs » de Supabase Auth (https://boutik-ecole.vercel.app/**).
  /// Sur mobile natif : le lien profond de l'application (filtre d'intention Android), à ajouter aussi aux « Redirect URLs ».
  static String recoveryRedirect() {
    const prod = 'https://boutik-ecole.vercel.app/';
    if (!kIsWeb) return defaultTargetPlatform == TargetPlatform.android ? 'cm.iutdouala.boutik_ecole://reset-callback/' : prod;
    final o = Uri.base;
    final local = o.host == 'localhost' || o.host == '127.0.0.1' || o.host == '::1' || o.host.endsWith('.localhost');
    return local || o.scheme != 'https' ? prod : '${o.origin}/';
  }

  /// Canaux réellement disponibles pour « mot de passe oublié » (secrets Twilio présents côté serveur). L'e-mail passe par Supabase Auth.
  static Future<Map<String, bool>> recoveryChannels() async {
    final r = await _recoveryCall({'action': 'channels'});
    if (r.error != null) return {'email': true, 'sms': false, 'whatsapp': false};
    return {
      'email': true,
      'sms': r.data['sms'] == true,
      'whatsapp': r.data['whatsapp'] == true,
    };
  }

  /// Demande l'envoi d'un code à usage unique. La réponse est la même que le compte existe ou non. Retourne un message d'erreur, ou null.
  static Future<String?> requestRecoveryCode(String channel, String phone) async =>
      (await _recoveryCall({'action': 'request', 'channel': channel, 'phone': phone})).error;

  /// Vérifie le code et change le mot de passe côté serveur. Retourne un message d'erreur, ou null si le serveur a confirmé.
  static Future<String?> confirmRecoveryCode(String phone, String code, String password) async =>
      (await _recoveryCall({'action': 'confirm', 'phone': phone, 'code': code, 'password': password})).error;

  /// Connexion par téléphone pour un compte dont l'identifiant d'authentification est une adresse e-mail.
  static Future<bool> sessionFromPhone(String phone, String password) async {
    final r = await _recoveryCall({'action': 'login_phone', 'phone': phone, 'password': password});
    final t = r.data['refresh_token'];
    final c = _c;
    if (r.error != null || t is! String || c == null) return false;
    try {
      await c.auth.setSession(t);
      return c.auth.currentUser != null;
    } catch (_) {
      return false;
    }
  }

  static Future<({Map<String, dynamic> data, String? error})> _recoveryCall(Map<String, dynamic> body) async {
    final c = _c;
    if (c == null) return (data: const <String, dynamic>{}, error: 'Connexion au serveur impossible.');
    try {
      final r = await c.functions.invoke('auth-recovery', body: body);
      final d = r.data;
      return (data: d is Map ? Map<String, dynamic>.from(d) : <String, dynamic>{}, error: null);
    } on FunctionException catch (e) {
      final d = e.details;
      final m = d is Map ? d['message'] : null;
      return (data: const <String, dynamic>{}, error: m is String && m.isNotEmpty ? m : 'Le service a répondu avec une erreur (${e.status}). Réessayez.');
    } catch (_) {
      return (data: const <String, dynamic>{}, error: 'Connexion au serveur impossible. Réessayez.');
    }
  }

  /// Vérification du numéro du compte (code reçu par SMS ou WhatsApp). Un numéro non vérifié ne sert ni à la connexion par téléphone,
  /// ni à la récupération du mot de passe, ni aux notifications SMS/WhatsApp.
  static Future<bool> phoneVerified() async {
    final c = _c;
    final uid = c?.auth.currentUser?.id;
    if (c == null || uid == null) return false;
    try {
      final r = await c.from('profiles').select('phone,phone_verified').eq('id', uid).maybeSingle();
      return r != null && r['phone_verified'] == true;
    } catch (_) {
      return false;
    }
  }

  static Future<String?> phoneVerifyRequest({String channel = 'sms'}) async => (await _recoveryCall({'action': 'phone_verify_request', 'channel': channel})).error;

  static Future<String?> phoneVerifyConfirm(String code) async => (await _recoveryCall({'action': 'phone_verify_confirm', 'code': code})).error;

  /// Renvoie l'e-mail de confirmation d'inscription (Supabase Auth). Retourne null si le serveur a accepté l'envoi.
  static Future<String?> resendSignupConfirmation(String email) async {
    final c = _c;
    if (c == null) return 'Connexion au serveur impossible.';
    try {
      await c.auth.resend(type: OtpType.signup, email: email);
      return null;
    } on AuthException catch (e) {
      final m = e.message.toLowerCase();
      if (e.statusCode == '429' || m.contains('rate limit') || m.contains('security purposes')) {
        return 'Trop de demandes rapprochées : réessayez dans quelques minutes.';
      }
      return 'Envoi impossible : ${e.message}';
    } catch (_) {
      return 'Connexion au serveur impossible. Réessayez.';
    }
  }

  /// Enregistre le nouveau mot de passe pendant une récupération, puis ferme la session de récupération :
  /// l'utilisateur se reconnecte avec le nouveau mot de passe. Retourne null si le serveur a confirmé.
  static Future<String?> updatePassword(String password) async {
    if (!recovery.value) return 'Ouvrez d’abord, dans ce navigateur, le lien de réinitialisation reçu par e-mail.';
    final c = _c;
    if (c == null) return 'Connexion au serveur impossible.';
    if (c.auth.currentUser == null) {
      return 'Ouvrez d’abord, dans ce navigateur, le lien de réinitialisation reçu par e-mail.';
    }
    try {
      await c.auth.updateUser(UserAttributes(password: password));
    } on AuthException catch (e) {
      final m = e.message.toLowerCase();
      if (e.code == 'same_password' || m.contains('different from the old')) return 'Choisissez un mot de passe différent de l’ancien.';
      if (e.code == 'weak_password' || m.contains('weak')) return 'Mot de passe trop faible : choisissez-en un plus long et plus varié.';
      if (m.contains('session') || m.contains('jwt')) return 'Le lien de réinitialisation a expiré : demandez-en un nouveau.';
      return 'Mot de passe non modifié : ${e.message}';
    } catch (_) {
      return 'Connexion au serveur impossible. Réessayez.';
    }
    recovery.value = false;
    await signOut();
    return null;
  }

  static SupabaseClient? get _c {
    if (!ready) return null;
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null; // client non initialisé : chaque appel répond « Connexion requise » au lieu d'échouer
    }
  }

  /// Identifiant de connexion côté serveur : l'e-mail, ou un e-mail dérivé du téléphone.
  static String loginOf(Account a) => a.email.isNotEmpty ? a.email : '${a.phone}@phone.boutik-ecole.cm';

  // Rôles attribuables à l'inscription : client, étudiant, organisation. Le rôle serveur « other » (ancien « Autre rôle ») est fusionné dans Organisation.
  static const _roles = ['client', 'student', 'company'];
  static const _staff = {'dept': 'Resp. département', 'direction': 'Direction', 'finance': 'Finance', 'support': 'Support', 'admin': 'Admin global'};

  /// Compte construit uniquement à partir de la ligne de profil du titulaire (aucune valeur empruntée à un autre compte).
  static Account _fromRow(Map<String, dynamic> r, String email) {
    final role = (r['role'] ?? 'client').toString();
    final idx = role == 'other' ? 2 : _roles.indexOf(role);
    return Account(
      name: (r['name'] ?? '').toString(),
      phone: (r['phone'] ?? '').toString(),
      email: (r['email'] ?? email).toString(),
      password: '',
      role: idx >= 0 ? idx : (_staff.containsKey(role) ? 3 : 0),
      staff: _staff[role] ?? '',
      verified: true,
      city: (r['city'] ?? '').toString(),
      institution: (r['institution'] ?? '').toString(),
      department: (r['department'] ?? '').toString(),
      birth: (r['birth'] ?? '').toString(),
      suspended: r['suspended'] == true,
      bio: (r['bio'] ?? '').toString(),
      skills: (r['skills'] ?? '').toString(),
      avatarUrl: (r['avatar_url'] ?? '').toString(),
      certification: (r['certification'] ?? 'none').toString(),
      serverId: (r['id'] ?? '').toString(),
      matricule: (r['matricule'] ?? '').toString(),
      institutionId: (r['institution_id'] ?? '').toString(),
      departmentId: (r['department_id'] ?? '').toString(),
      studyLevel: (r['study_level'] ?? '').toString(),
    );
  }

  /// Connexion réelle : le profil est chargé exclusivement avec l'identifiant de la session ouverte.
  /// [phone] : si l'identifiant dérivé du téléphone échoue (compte créé avec e-mail ET téléphone), le serveur retrouve le compte par son numéro.
  static Future<({Account? account, String? error})> login(String email, String password, {String? phone}) async {
    final c = _c;
    if (c == null) return (account: null, error: 'Connexion au serveur impossible.');
    try {
      User? user;
      try {
        user = (await c.auth.signInWithPassword(email: email, password: password)).user;
      } on AuthException catch (e) {
        final bad = e.code == 'invalid_credentials' || e.message.toLowerCase().contains('invalid login');
        if (phone == null || !bad || !await sessionFromPhone(phone, password)) rethrow;
        user = c.auth.currentUser;
        email = user?.email ?? email;
      }
      if (user == null) return (account: null, error: 'Identifiant ou mot de passe incorrect.');
      final row = await c.from('profiles').select().eq('id', user.id).maybeSingle();
      if (row == null) {
        // Profil absent (choix du rôle interrompu ou sauté) : AUCUN profil « client » n'est créé en silence. Le compte est rendu sans rôle choisi
        // et l'appelant renvoie la personne à l'écran 13 : le profil est alors créé avec le rôle qu'elle choisit.
        final meta = user.userMetadata ?? const {};
        final name = (meta['name'] ?? '').toString().trim();
        profileMissing = true;
        return (
          account: Account(
            name: name.isEmpty ? email.split('@').first : name,
            phone: (meta['phone'] ?? '').toString(),
            email: email,
            password: '',
            role: 0,
            verified: user.emailConfirmedAt != null || user.phoneConfirmedAt != null,
            institution: '',
            department: '',
            city: '',
            serverId: user.id,
          ),
          error: null,
        );
      }
      profileMissing = false;
      final a = _fromRow(row, email);
      if (a.suspended) {
        signingOut = true;
        await c.auth.signOut();
        return (account: null, error: 'Compte suspendu. Contactez l’administration.');
      }
      return (account: a, error: null);
    } on AuthException catch (e) {
      final m = e.message.toLowerCase();
      if (m.contains('not confirmed')) return (account: null, error: 'Confirmez d’abord votre adresse e-mail (lien reçu par e-mail).');
      if (m.contains('banned')) return (account: null, error: 'Ce compte est désactivé.');
      return (account: null, error: 'Identifiant ou mot de passe incorrect.');
    } catch (_) {
      return (account: null, error: 'Connexion au serveur impossible. Réessayez.');
    }
  }

  static Future<void> _insertProfile(SupabaseClient c, String id, String name, String phone, String email, String role) async {
    final base = {
      'id': id,
      'name': name,
      'email': email.isEmpty ? null : email,
      'role': role,
    };
    try {
      await c.from('profiles').insert({...base, 'phone': phone.isEmpty ? null : phone});
    } on PostgrestException catch (e) {
      if (e.code == '23505') {
        // numéro déjà rattaché à un autre compte : on ne touche pas à ce compte, le profil est créé sans numéro
        await c.from('profiles').insert(base);
      } else {
        rethrow;
      }
    }
  }

  /// Inscription réelle. exists : adresse déjà utilisée · needsConfirm : confirmation d'e-mail requise · error : échec technique.
  static Future<({bool exists, bool needsConfirm, String? error})> register(Account a, String password) async {
    final c = _c;
    if (c == null) return (exists: false, needsConfirm: false, error: 'Connexion au serveur impossible.');
    try {
      final r = await c.auth.signUp(email: loginOf(a), password: password, data: {'name': a.name, 'phone': a.phone, 'terms_version': kTermsVersion, 'terms_accepted_at': DateTime.now().toUtc().toIso8601String()});
      final user = r.user;
      if (user == null) return (exists: false, needsConfirm: false, error: 'Inscription impossible. Réessayez.');
      if (user.identities != null && user.identities!.isEmpty) return (exists: true, needsConfirm: false, error: null);
      if (r.session == null) return (exists: false, needsConfirm: true, error: null);
      // le profil est créé plus tard, au choix du rôle (écran 13) : le rôle est ainsi fixé à la création
      return (exists: false, needsConfirm: false, error: null);
    } on AuthException catch (e) {
      final m = e.message.toLowerCase();
      if (m.contains('already') || e.code == 'user_already_exists') return (exists: true, needsConfirm: false, error: null);
      return (exists: false, needsConfirm: false, error: e.message);
    } catch (_) {
      return (exists: false, needsConfirm: false, error: 'Connexion au serveur impossible. Réessayez.');
    }
  }

  /// Crée le profil du compte connecté avec le rôle choisi (une seule fois : s'il existe déjà, rien n'est modifié).
  static Future<String?> createProfile(Account a) async => (await createProfileChecked(a)).error;

  /// Comme [createProfile], en indiquant si le profil vient d'être créé ([created]) ou existait déjà (rôle alors inchangé).
  /// Le serveur accepte à l'inscription trois profils : client, étudiant-vendeur et organisation (le type d'organisation est enregistré ensuite).
  static Future<({bool created, String? error})> createProfileChecked(Account a) async {
    final c = _c;
    final uid = c?.auth.currentUser?.id;
    if (c == null || uid == null) return (created: false, error: 'Connexion requise.');
    try {
      final exist = await c.from('profiles').select('id').eq('id', uid).maybeSingle();
      if (exist != null) return (created: false, error: null);
      final role = a.role >= 0 && a.role < selfServiceRoles ? a.role : 0;
      await _insertProfile(c, uid, a.name.isEmpty ? (a.email.split('@').first) : a.name, a.phone, a.email, _roles[role]);
      return (created: true, error: null);
    } catch (e) {
      return (created: false, error: _msg(e));
    }
  }

  /// Enregistre les champs que le titulaire a le droit de modifier (jamais le rôle, jamais la certification).
  static Future<bool> saveProfile(Account a) async {
    final c = _c;
    final uid = c?.auth.currentUser?.id;
    if (c == null || uid == null) return false;
    try {
      // select('id') : la RLS peut accepter la requête sans modifier aucune ligne ; on ne l'annonce alors pas comme enregistrée.
      final rows = await c.from('profiles').update({
        'name': a.name,
        'city': a.city,
        if (parseBirth(a.birth) != null) 'birth': parseBirth(a.birth)!.toIso8601String().substring(0, 10),
        'bio': a.bio,
        'skills': a.skills,
      }).eq('id', uid).select('id');
      return rows.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  /// « Informations personnelles » : nom, téléphone (renseigné une seule fois, le serveur refuse de remplacer un numéro existant) et
  /// date de naissance. Renvoie le compte relu depuis la réponse du serveur, ou le message d'erreur.
  static Future<({Account? account, String? error})> updatePersonal(Account a, {String name = '', String phone = '', DateTime? birth, bool clearBirth = false}) async {
    final c = _c;
    final uid = c?.auth.currentUser?.id;
    if (c == null || uid == null) return (account: null, error: 'Connexion requise');
    final birthIso = birth?.toIso8601String().substring(0, 10);
    try {
      final rows = await c.from('profiles').update({
        'name': name,
        if (birthIso != null) 'birth': birthIso else if (clearBirth) 'birth': null,
      }).eq('id', uid).select('id');
      if (rows.isEmpty) return (account: null, error: 'Profil introuvable ou modification refusée.');
    } catch (e) {
      return (account: null, error: _msg(e));
    }
    var savedPhone = a.phone;
    if (phone.isNotEmpty) {
      final r = await rpc('profile_set_phone', {'p_phone': phone});
      if (r.error != null) {
        return (account: a.copyWith(name: name, birth: birthIso ?? (clearBirth ? '' : a.birth)), error: 'Nom et date enregistrés, mais pas le téléphone : ${userMessage(r.error!)}');
      }
      savedPhone = phone;
    }
    return (account: a.copyWith(name: name, phone: savedPhone, birth: birthIso ?? (clearBirth ? '' : a.birth)), error: null);
  }

  /// Favoris de l'utilisateur connecté : titres des annonces (la politique RLS ne renvoie que ses propres lignes).
  static Future<List<String>> loadFavorites() async => await loadFavoritesOrNull() ?? const [];

  /// Comme [loadFavorites], mais null quand la lecture échoue : une panne n'est jamais présentée comme « aucun favori ».
  static Future<List<String>?> loadFavoritesOrNull() async {
    final c = _c;
    final uid = c?.auth.currentUser?.id;
    if (c == null || uid == null) return null;
    try {
      final rows = await c.from('favorites').select('listing_id, listings(title)').eq('user_id', uid);
      return [
        for (final r in rows)
          if (((r['listings'] as Map?)?['title'] ?? '').toString().isNotEmpty) (r['listings'] as Map)['title'].toString(),
      ];
    } catch (_) {
      return null;
    }
  }

  /// Ajoute ou retire un favori ; retourne false si l'écriture a échoué. L'annonce est retrouvée par son titre (unique parmi les annonces
  /// non retirées : listings_titre_unique), qu'elle vienne de la plateforme ou d'une boutique d'étudiant.
  static Future<bool> setFavorite(String title, bool on) async {
    final c = _c;
    final uid = c?.auth.currentUser?.id;
    if (c == null || uid == null) return false;
    try {
      if (on) {
        final l = await c.from('listings').select('id').eq('title', title).eq('status', 'approved').limit(1).maybeSingle();
        if (l == null) return false;
        await c.from('favorites').upsert({'user_id': uid, 'listing_id': l['id']});
      } else {
        // Retrait : toutes les annonces de ce titre (y compris une annonce retirée depuis) pour que le cœur et la liste restent cohérents.
        final ls = await c.from('listings').select('id').eq('title', title);
        final ids = [for (final l in ls) l['id']];
        if (ids.isNotEmpty) await c.from('favorites').delete().eq('user_id', uid).inFilter('listing_id', ids);
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  // ---------------------------------------------------------------- annonces et stock (RLS : chaque vendeur ne voit que les siennes)

  static String _msg(Object e) {
    final m = e is PostgrestException ? e.message : e.toString();
    final code = e is PostgrestException ? e.code : null;
    if (code == 'PGRST202' || code == 'PGRST205' || m.contains('Could not find the function') || m.contains('Could not find the table')) {
      return 'Cette fonction n’est pas disponible pour le moment. Réessayez plus tard ou contactez le support.';
    }
    if (m.contains('listings_titre_unique') || m.contains('duplicate key')) return 'Une annonce porte déjà ce titre. Choisissez un titre plus précis (marque, couleur, taille…).';
    if (m.contains('listings_price_min')) return 'Le prix doit être un nombre entier de FCFA, de 500 à 100 000 000 (un service « Sur devis » peut être à 0).';
    if (m.contains('listings_price_before_check')) return 'Le prix normal (avant promotion) doit être supérieur au prix actuel : corrigez-le ou videz ce champ.';
    if (m.contains('listings_title_len')) return 'Le titre doit comporter de 3 à 80 caractères.';
    if (m.contains('listings_stock_check')) return 'Le stock doit être compris entre 0 et 100 000.';
    if (m.contains('row-level security')) return 'Votre compte n’est pas autorisé à publier des annonces (rôle étudiant-vendeur requis).';
    return userMessage(m);
  }

  /// Annonces du vendeur connecté ; avec [platform] (département, administrateur), aussi les produits de la plateforme.
  /// [strict] : une lecture échouée lève l'erreur au lieu de renvoyer une liste vide (l'écran distingue « aucune annonce » de « lecture impossible »).
  static Future<List<Listing>> myListings({bool platform = false, bool strict = false}) async {
    final c = _c;
    final uid = c?.auth.currentUser?.id;
    if (c == null || uid == null) {
      if (strict) throw StateError('Session absente');
      return const [];
    }
    try {
      final base = c.from('listings').select();
      final rows = await (platform ? base.or('seller_id.eq.$uid,seller_id.is.null') : base.eq('seller_id', uid)).neq('status', 'removed').order('created_at', ascending: false);
      return [for (final r in rows) Listing.fromRow(r)];
    } catch (_) {
      if (strict) rethrow;
      return const [];
    }
  }

  static Future<List<Listing>> publicListings() async => await publicListingsOrNull() ?? const [];

  /// Null quand la lecture échoue : l'appelant garde alors ce qu'il affichait.
  static Future<List<Listing>?> publicListingsOrNull() async {
    final c = _c;
    if (c == null) return const [];
    try {
      final rows = await c.from('listings').select().eq('status', 'approved').not('seller_id', 'is', null).order('created_at', ascending: false).limit(200);
      return [for (final r in rows) Listing.fromRow(r)];
    } catch (_) {
      return null;
    }
  }

  /// Services approuvés des vendeurs : lus séparément pour ne pas dépendre des 200 dernières annonces tous types confondus.
  static Future<List<Listing>> serviceListings() async {
    final c = _c;
    if (c == null) return const [];
    try {
      final rows = await c.from('listings').select().eq('status', 'approved').eq('category', 'Services').not('seller_id', 'is', null).order('created_at', ascending: false).limit(200);
      return [for (final r in rows) Listing.fromRow(r)];
    } catch (_) {
      return const [];
    }
  }

  /// Produits de la plateforme (annonces sans vendeur) publiés : prix, stock et description font foi côté serveur.
  static Future<List<Listing>?> platformListings() async {
    final c = _c;
    if (c == null) return null;
    try {
      final rows = await c.from('listings').select().eq('status', 'approved').isFilter('seller_id', null).order('title');
      return [for (final r in rows) Listing.fromRow(r)];
    } catch (_) {
      return null;
    }
  }

  static Future<({Listing? listing, String? error})> createListing(Listing l, {required bool submit}) async {
    final c = _c;
    final uid = c?.auth.currentUser?.id;
    if (c == null || uid == null) return (listing: null, error: 'Connexion requise pour enregistrer une annonce.');
    try {
      final dept = (await restore())?.department ?? '';
      final row = await c.from('listings').insert({
        'seller_id': uid,
        'title': l.title.trim(),
        'department': dept.isNotEmpty ? dept : 'IUT de Douala',
        'category': l.category,
        'price': l.price,
        'stock': l.stock,
        'description': l.description.trim().isEmpty ? null : l.description.trim(),
        if (l.supervisor.trim().isNotEmpty) 'supervisor': l.supervisor.trim(),
        'status': submit ? 'pending' : 'draft',
      }).select().single();
      return (listing: Listing.fromRow(row), error: null);
    } catch (e) {
      return (listing: null, error: _msg(e));
    }
  }

  static Future<String?> updateListingStock(String id, int stock) async {
    final c = _c;
    if (c == null) return 'Connexion requise.';
    try {
      final r = await c.from('listings').update({'stock': stock}).eq('id', id).select('id');
      return r.isEmpty ? 'Annonce introuvable ou non autorisée.' : null;
    } catch (e) {
      return _msg(e);
    }
  }

  static Future<String?> setListingStatus(String id, String status) async {
    final c = _c;
    if (c == null) return 'Connexion requise.';
    try {
      final r = await c.from('listings').update({'status': status}).eq('id', id).select('id');
      return r.isEmpty ? 'Annonce introuvable ou non autorisée.' : null;
    } catch (e) {
      return _msg(e);
    }
  }

  static Future<String?> updateListing(String id, Map<String, dynamic> fields) async {
    final c = _c;
    if (c == null) return 'Connexion requise.';
    try {
      final r = await c.from('listings').update(fields).eq('id', id).select('id');
      return r.isEmpty ? 'Annonce introuvable ou non autorisée.' : null;
    } catch (e) {
      return _msg(e);
    }
  }

  /// URL publique d'une photo d'annonce (le stockage `listing-images` est en lecture publique, écriture réservée au propriétaire).
  static String listingImageUrl(String path) {
    if (path.startsWith('http')) return path;
    try {
      return _c?.storage.from('listing-images').getPublicUrl(path) ?? '';
    } catch (_) {
      return '';
    }
  }

  /// Chemin dans le compartiment [bucket] d'une valeur qui est soit déjà un chemin, soit son adresse publique.
  static String storagePathOf(String bucket, String value) {
    final i = value.indexOf('/$bucket/');
    return value.startsWith('http') && i >= 0 ? Uri.decodeComponent(value.substring(i + bucket.length + 2)) : value;
  }

  static Future<({String? error, List<String> images})> addListingImage(String listingId, List<String> current, Uint8List bytes, String name, String mime) async {
    final c = _c;
    final uid = c?.auth.currentUser?.id;
    if (c == null || uid == null) return (error: 'Connexion requise.', images: current);
    if (current.length >= 8) return (error: '8 photos maximum.', images: current);
    final safe = name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final path = '$uid/$listingId/${DateTime.now().microsecondsSinceEpoch}-$safe';
    try {
      await c.storage.from('listing-images').uploadBinary(path, bytes, fileOptions: FileOptions(contentType: mime));
    } catch (e) {
      final m = e.toString();
      if (m.contains('mime') || m.contains('415')) return (error: 'Format accepté : JPEG, PNG ou WebP.', images: current);
      if (m.contains('413') || m.contains('too large')) return (error: 'Photo trop lourde (5 Mo maximum).', images: current);
      return (error: 'Envoi de la photo impossible.', images: current);
    }
    // le serveur n'accepte que des adresses complètes du stockage de l'application
    final next = [for (final p in current) listingImageUrl(p), c.storage.from('listing-images').getPublicUrl(path)];
    final err = await updateListing(listingId, {'images': next});
    if (err != null) {
      try {
        await c.storage.from('listing-images').remove([path]);
      } catch (_) {}
      return (error: err, images: current);
    }
    return (error: null, images: next);
  }

  static Future<({String? error, List<String> images})> removeListingImage(String listingId, List<String> current, String path) async {
    final c = _c;
    if (c == null) return (error: 'Connexion requise.', images: current);
    final next = [for (final p in current) if (p != path) listingImageUrl(p)];
    final err = await updateListing(listingId, {'images': next});
    if (err != null) return (error: err, images: current);
    try {
      await c.storage.from('listing-images').remove([storagePathOf('listing-images', path)]);
    } catch (_) {}
    return (error: null, images: next);
  }

  // ---------------------------------------------------------------- commandes reçues par le vendeur

  static Future<List<Map<String, dynamic>>> sellerOrders() async => await sellerOrdersOrNull() ?? const [];

  /// Comme [sellerOrders], mais null quand la lecture échoue (jamais « aucune commande » à tort).
  static Future<List<Map<String, dynamic>>?> sellerOrdersOrNull() async {
    final c = _c;
    if (c == null || c.auth.currentUser == null) return null;
    try {
      final rows = await c.rpc('seller_orders') as List;
      return [for (final r in rows) Map<String, dynamic>.from(r as Map)];
    } catch (_) {
      return null;
    }
  }

  static Future<String?> requestQuote(String service, String brief, int? budget, String deadline) =>
      _call('request_quote', {'p_service': service, 'p_brief': brief, 'p_budget': budget, 'p_deadline': deadline});

  static Future<String?> answerQuote(String id, int amount, int days, String message) =>
      _call('answer_quote', {'p_id': id, 'p_amount': amount, 'p_delay_days': days, 'p_message': message});

  static Future<String?> decideQuote(String id, bool accept, {int? amount}) => _call('decide_quote', {'p_id': id, 'p_accept': accept, if (accept && amount != null) 'p_amount': amount});

  static Future<String?> cancelQuote(String id) => _call('cancel_quote', {'p_id': id});

  /// Demandes de devis de la personne connectée (envoyées ou reçues), avec noms abrégés et état de la commande née du devis (fonction my_quotes).
  static Future<List<Map<String, dynamic>>> myQuotes() async {
    final c = _c;
    if (c == null || c.auth.currentUser == null) return const [];
    try {
      final r = await c.rpc('my_quotes') as List;
      return [for (final x in r) Map<String, dynamic>.from(x as Map)];
    } catch (_) {
      try {
        final r = await c.from('quote_requests').select('id,requester_id,provider_id,brief,budget,deadline,status,quote_amount,quote_delay_days,quote_message,order_number,created_at,listings(title)').order('created_at', ascending: false);
        return [for (final x in r) Map<String, dynamic>.from(x as Map)];
      } catch (_) {
        return const [];
      }
    }
  }

  /// Enregistre l'acceptation des conditions (fonction serveur accept_terms, sans profil requis). Renvoie null seulement si le serveur a confirmé.
  static Future<String?> acceptTerms(String version) async {
    final r = await rpc('accept_terms', {'p_version': version});
    if (r.error != null) return r.error;
    return r.data == 'recorded' || r.data == 'already' ? null : 'Le serveur n’a pas confirmé l’enregistrement. Réessayez.';
  }

  /// Version des conditions acceptée par le compte connecté, ou null (aucune acceptation enregistrée, ou lecture impossible).
  static Future<String?> acceptedTermsVersion() async {
    final r = await rpc('my_terms', const {});
    final d = r.data;
    return r.error == null && d is String && d.isNotEmpty ? d : null;
  }

  /// Enregistre une action de l'utilisateur sur le serveur (inscription, candidature, vote, alerte, suivi, demande…).
  static Future<String?> engage(String kind, String ref, Map<String, dynamic> data) =>
      _call('engage', {'p_kind': kind, 'p_ref': ref, 'p_data': data});

  static Future<String?> cancelEngagement(String kind, String ref) => _call('cancel_engagement', {'p_kind': kind, 'p_ref': ref});

  /// Engagements de la personne connectée (isolés par le serveur), éventuellement filtrés par type ; les plus récents d'abord.
  static Future<List<Map<String, dynamic>>> myEngagements({String? kind}) async => await myEngagementsOrNull(kind: kind) ?? const [];

  /// Comme [myEngagements], mais null quand la lecture échoue (jamais « aucun » à tort).
  static Future<List<Map<String, dynamic>>?> myEngagementsOrNull({String? kind}) async {
    final c = _c;
    if (c == null || c.auth.currentUser == null) return null;
    try {
      var q = c.from('engagements').select('kind,ref,data,status,created_at,updated_at');
      if (kind != null) q = q.eq('kind', kind);
      final r = await q.order('updated_at', ascending: false);
      return [for (final x in r) Map<String, dynamic>.from(x as Map)];
    } catch (_) {
      return null;
    }
  }

  /// Engagement précis (inscription, candidature…) de la personne connectée, ou null.
  static Future<Map<String, dynamic>?> myEngagement(String kind, String ref) async {
    final c = _c;
    if (c == null || c.auth.currentUser == null) return null;
    try {
      final r = await c.from('engagements').select('kind,ref,data,status,created_at,updated_at').eq('kind', kind).eq('ref', ref).maybeSingle();
      return r == null ? null : Map<String, dynamic>.from(r);
    } catch (_) {
      return null;
    }
  }

  /// Commandes de la personne connectée, avec leurs articles (isolées par le serveur).
  /// Commandes du compte connecté ; null si la lecture a échoué (à ne pas confondre avec « aucune commande »).
  static Future<List<Map<String, dynamic>>?> myOrders() async {
    final c = _c;
    final uid = c?.auth.currentUser?.id;
    if (c == null || uid == null) return null;
    try {
      // Filtre explicite : la RLS laisse aux rôles de gestion (admin, finance, support) la lecture de TOUTES les commandes.
      final rows = await c.from('orders').select('number,subtotal,fee,method,reference,status,paid,cancelled,cancelled_at,created_at,discount,promo_code,home_delivery,delivery_address,cod,order_lines(title,qty,unit_price,fulfillment,variant)').eq('buyer_id', uid).order('created_at', ascending: false);
      return [for (final r in rows) Map<String, dynamic>.from(r as Map)];
    } catch (_) {
      return null;
    }
  }

  /// Fait avancer la préparation d'une commande (1 acceptée · 2 en préparation · 3 prête · 4 livrée) ; l'acheteur est notifié par le serveur.
  /// [shopId] : ne fait avancer que les lignes de cette boutique (commande multi-boutiques d'un même vendeur) ; absent : toutes les lignes du vendeur.
  static Future<String?> setSellerOrderStatus(String orderNumber, int status, {String? shopId}) async {
    final c = _c;
    if (c == null) return 'Connexion requise.';
    try {
      await c.rpc('set_seller_order_status', params: {'p_order': orderNumber, 'p_status': status, if (shopId != null && shopId.isNotEmpty) 'p_shop': shopId});
      return null;
    } catch (e) {
      return _msg(e);
    }
  }

  /// File de validation (département / administrateur) : la fonction serveur refuse les autres rôles.
  static Future<List<Map<String, dynamic>>> reviewQueue() async {
    final c = _c;
    if (c == null || c.auth.currentUser == null) return const [];
    try {
      // File servie par la fonction listing_review_queue : limitée au département du valideur, avec vendeur, description et photos.
      final rows = await c.rpc('listing_review_queue') as List;
      return [for (final r in rows) Map<String, dynamic>.from(r as Map)];
    } catch (_) {
      return const [];
    }
  }

  static Future<String?> decideListing(String id, bool approve, String note) async {
    final c = _c;
    if (c == null) return 'Connexion requise.';
    try {
      final r = await c.from('listings').update({'status': approve ? 'approved' : 'rejected', 'review_note': note.isEmpty ? null : note}).eq('id', id).select('id');
      return r.isEmpty ? 'Décision non autorisée pour votre rôle.' : null;
    } catch (e) {
      return _msg(e);
    }
  }

  // ---------------------------------------------------------------- notifications et messagerie (RLS : chacun ne lit que les siennes)

  static Future<List<Map<String, dynamic>>> notifications() async {
    final c = _c;
    if (c == null || c.auth.currentUser == null) return const [];
    try {
      final rows = await c.from('notifications').select().order('created_at', ascending: false).limit(100);
      return [for (final r in rows) Map<String, dynamic>.from(r)];
    } catch (_) {
      return const [];
    }
  }

  /// Comme [notifications], mais null si la lecture échoue (à ne pas confondre avec « aucune notification »).
  static Future<List<Map<String, dynamic>>?> notificationsOrNull() async {
    final c = _c;
    if (c == null || c.auth.currentUser == null) return null;
    try {
      final rows = await c.from('notifications').select().order('created_at', ascending: false).limit(100);
      return [for (final r in rows) Map<String, dynamic>.from(r)];
    } catch (_) {
      return null;
    }
  }

  static Future<void> markNotificationsRead() async {
    try {
      await _c?.rpc('mark_notifications_read');
    } catch (_) {}
  }

  /// Marque une seule notification comme lue (les autres gardent leur badge).
  static Future<void> markNotificationRead(String id) async {
    final c = _c;
    if (c == null || id.isEmpty) return;
    try {
      await c.rpc('mark_notification_read', params: {'p_id': id});
    } catch (_) {
      try {
        await c.from('notifications').update({'read_at': DateTime.now().toUtc().toIso8601String()}).eq('id', id);
      } catch (_) {}
    }
  }

  /// Lecture de contrôle (écran 150-1) : vrai si la source répond pour le compte connecté, faux si la lecture échoue.
  static Future<bool> probe(String source) async {
    final c = _c;
    if (c == null || c.auth.currentUser == null) return false;
    try {
      switch (source) {
        case 'favorites':
          await c.from('favorites').select('listing_id').limit(1);
        case 'messages':
          await c.rpc('unread_counts');
        default:
          return false;
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Toutes les missions du compte (client et prestataire) avec jalons, preuves et règlements ; null si la fonction serveur est indisponible.
  static Future<List<Map<String, dynamic>>?> myMissionsList() async {
    final r = await rpc('my_missions', const {});
    if (r.error != null || r.data is! List) return null;
    return [for (final x in r.data as List) Map<String, dynamic>.from(x as Map)];
  }

  /// Mission en cours du compte connecté (la plus récente qu'il a commandée, sinon celle qu'il a obtenue comme talent),
  /// avec le montant accepté et les jalons. `mission` null : aucune mission ; résultat null : lecture impossible.
  static Future<({Map<String, dynamic>? mission, int? accepted, List<Map<String, dynamic>> milestones})?> currentMission() async {
    final c = _c;
    final uid = c?.auth.currentUser?.id;
    if (c == null || uid == null) return null;
    const cols = 'id,number,title,kind,description,total,status,assigned_team,deadline,created_at,updated_at,budget_max,client_id';
    try {
      var rows = await c.from('missions').select(cols).eq('client_id', uid).not('status', 'in', '(draft,cancelled)').order('updated_at', ascending: false).limit(1);
      if (rows.isEmpty) {
        final won = await c.from('mission_proposals').select('mission_id').eq('author_id', uid).eq('status', 'accepted').order('decided_at', ascending: false).limit(1);
        if (won.isNotEmpty) rows = await c.from('missions').select(cols).eq('id', won.first['mission_id'] as String).limit(1);
      }
      if (rows.isEmpty) return (mission: null, accepted: null, milestones: const <Map<String, dynamic>>[]);
      final m = Map<String, dynamic>.from(rows.first);
      final acc = await c.from('mission_proposals').select('amount').eq('mission_id', m['id'] as String).eq('status', 'accepted').limit(1);
      final miles = await c.from('mission_milestones').select('position,title,amount,status,updated_at').eq('mission_id', m['id'] as String).order('position');
      return (
        mission: m,
        accepted: acc.isEmpty ? null : (acc.first['amount'] as num?)?.toInt(),
        milestones: [for (final r in miles) Map<String, dynamic>.from(r)],
      );
    } catch (_) {
      return null;
    }
  }

  static Future<({int notifications, int messages})> unreadCounts() async {
    final c = _c;
    if (c == null || c.auth.currentUser == null) return (notifications: 0, messages: 0);
    try {
      final r = await c.rpc('unread_counts') as Map;
      return (notifications: (r['notifications'] as num?)?.toInt() ?? 0, messages: (r['messages'] as num?)?.toInt() ?? 0);
    } catch (_) {
      return (notifications: 0, messages: 0);
    }
  }

  // ---------------------------------------------------------------- conversations (RLS : seuls les participants lisent et écrivent)

  static String? get currentUserId => _c?.auth.currentUser?.id;

  static Future<List<Map<String, dynamic>>> conversations() async {
    final c = _c;
    if (c == null || c.auth.currentUser == null) return const [];
    try {
      final rows = await c.rpc('my_conversations') as List;
      return [for (final r in rows) Map<String, dynamic>.from(r as Map)];
    } catch (_) {
      return const [];
    }
  }

  /// Comme [conversations], mais null si la lecture échoue (à ne pas confondre avec « aucune conversation »).
  static Future<List<Map<String, dynamic>>?> conversationsOrNull() async {
    final c = _c;
    if (c == null || c.auth.currentUser == null) return null;
    try {
      final rows = await c.rpc('my_conversations') as List;
      return [for (final r in rows) Map<String, dynamic>.from(r as Map)];
    } catch (_) {
      return null;
    }
  }

  /// Comme [messages], mais null si la lecture échoue : le fil déjà affiché n'est alors pas vidé.
  static Future<List<Map<String, dynamic>>?> messagesOrNull(String conversationId, {int limit = 100}) async {
    final c = _c;
    if (c == null || c.auth.currentUser == null || conversationId.isEmpty) return null;
    try {
      final rows = await c.from('messages').select('id,sender_id,body,created_at,kind,attachment_path,attachment_name,attachment_size').eq('conversation_id', conversationId).order('id', ascending: false).limit(limit);
      return [for (final r in rows.reversed) Map<String, dynamic>.from(r)];
    } catch (_) {
      return null;
    }
  }

  /// Les [limit] messages les plus récents de la conversation, rangés du plus ancien au plus récent.
  static Future<List<Map<String, dynamic>>> messages(String conversationId, {int limit = 100}) async {
    final c = _c;
    if (c == null || c.auth.currentUser == null || conversationId.isEmpty) return const [];
    try {
      final rows = await c.from('messages').select('id,sender_id,body,created_at,kind,attachment_path,attachment_name,attachment_size').eq('conversation_id', conversationId).order('id', ascending: false).limit(limit);
      return [for (final r in rows.reversed) Map<String, dynamic>.from(r)];
    } catch (_) {
      return const [];
    }
  }

  /// Message d'un envoi refusé : l'autre personne vous a bloqué (refus du serveur), ou le texte dépasse la limite.
  static String _sendError(Object e) {
    final m = e is PostgrestException ? e.message : e.toString();
    if (m.contains('row-level security')) return 'Cette personne ne peut pas recevoir vos messages.';
    if (m.contains('messages_body_check')) return 'Message trop long (4 000 caractères maximum).';
    if (m.contains('Trop de messages')) return 'Vous envoyez trop de messages à la suite : patientez une minute avant de réessayer.';
    if (m.contains('ne peut pas recevoir vos messages')) return 'Cette personne ne peut pas recevoir vos messages.';
    return _msg(e);
  }

  static Future<String?> sendMessage(String conversationId, String body) async {
    final c = _c;
    final uid = c?.auth.currentUser?.id;
    if (c == null || uid == null) return 'Connexion requise.';
    try {
      await c.from('messages').insert({'conversation_id': conversationId, 'sender_id': uid, 'body': body});
      return null;
    } catch (e) {
      return _sendError(e);
    }
  }

  /// Envoie une pièce jointe (photo, fichier, vocal) : dépôt dans le stockage privé de la conversation, puis message.
  static Future<String?> sendAttachment(String conversationId, String kind, Uint8List bytes, String name, String mime, String label) async {
    final c = _c;
    final uid = c?.auth.currentUser?.id;
    if (c == null || uid == null) return 'Connexion requise.';
    final safe = name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final path = '$conversationId/${DateTime.now().microsecondsSinceEpoch}-$safe';
    try {
      await c.storage.from('chat-files').uploadBinary(path, bytes, fileOptions: FileOptions(contentType: mime));
    } catch (e) {
      final m = e.toString();
      if (m.contains('mime') || m.contains('415')) return 'Ce type de fichier n’est pas accepté.';
      if (m.contains('413') || m.contains('too large')) return 'Fichier trop volumineux (10 Mo maximum).';
      return 'Envoi du fichier impossible.';
    }
    try {
      await c.from('messages').insert({
        'conversation_id': conversationId,
        'sender_id': uid,
        'body': label,
        'kind': kind,
        'attachment_path': path,
        'attachment_name': name,
        'attachment_size': bytes.length,
      });
      return null;
    } catch (e) {
      try {
        await c.storage.from('chat-files').remove([path]);
      } catch (_) {}
      return _sendError(e);
    }
  }

  /// Lien temporaire (1 h) vers une pièce jointe : n'est délivré qu'aux participants de la conversation.
  static Future<String?> chatFileUrl(String path) async {
    try {
      return await _c?.storage.from('chat-files').createSignedUrl(path, 3600);
    } catch (_) {
      return null;
    }
  }

  /// Conversation liée à une commande (acheteur → vendeur, ou vendeur → acheteur).
  static Future<({String? id, String? error})> startOrderConversation(String orderNumber, String body) async {
    final c = _c;
    if (c == null || c.auth.currentUser == null) return (id: null, error: 'Connexion requise.');
    try {
      final id = await c.rpc('start_order_conversation', params: {'p_order': orderNumber, 'p_body': body});
      return (id: id.toString(), error: null);
    } catch (e) {
      return (id: null, error: _msg(e));
    }
  }

  static Future<void> markConversationRead(String conversationId) async {
    try {
      await _c?.rpc('mark_conversation_read', params: {'cid': conversationId});
    } catch (_) {}
  }

  /// Message direct à une personne (hors annonce) : retrouve la conversation ou la crée, puis ajoute le message.
  static Future<({String? id, String? error})> startDirectConversation(String userId, String body) async {
    final r = await rpc('start_direct_conversation', {'p_user': userId, 'p_body': body});
    return r.error != null ? (id: null, error: userMessage(r.error!)) : (id: '${r.data}', error: null);
  }

  static Future<({String? id, String? error})> startConversation(String listingId, String body) async {
    final c = _c;
    if (c == null || c.auth.currentUser == null) return (id: null, error: 'Connexion requise.');
    try {
      final id = await c.rpc('start_conversation', params: {'p_listing': listingId, 'p_body': body});
      return (id: id.toString(), error: null);
    } catch (e) {
      return (id: null, error: _msg(e));
    }
  }

  static Future<({String listingId, bool hasSeller})?> listingContact(String title) async {
    final c = _c;
    if (c == null || title.isEmpty) return null;
    try {
      final rows = await c.rpc('listing_contact', params: {'p_title': title}) as List;
      if (rows.isEmpty) return null;
      final r = rows.first as Map;
      return (listingId: r['listing_id'].toString(), hasSeller: r['has_seller'] == true);
    } catch (_) {
      return null;
    }
  }

  /// Annule une commande impayée : le stock réservé est restitué par le serveur.
  static Future<String?> cancelOrder(String number) async {
    final c = _c;
    if (c == null) return 'Connexion requise.';
    try {
      await c.rpc('cancel_order', params: {'p_number': number});
      return null;
    } catch (e) {
      return _msg(e);
    }
  }

  /// Annulation avec motif (écran 47) ; tant que la migration 20261031a n'est pas appliquée, l'annulation simple est utilisée.
  static Future<String?> cancelOrderWithReason(String number, String reason) async {
    final c = _c;
    if (c == null) return 'Connexion requise.';
    try {
      await c.rpc('cancel_order_with_reason', params: {'p_number': number, 'p_reason': reason});
      return null;
    } on PostgrestException catch (e) {
      if (e.code == 'PGRST202') return cancelOrder(number);
      return _msg(e);
    } catch (e) {
      return _msg(e);
    }
  }

  /// Avis vérifié : seul l'acheteur d'une commande payée, une fois l'article prêt, un avis par article.
  static Future<String?> submitReview(String order, String title, int rating, String comment) => _call(
      'submit_review', {'p_order': order, 'p_title': title, 'p_rating': rating, 'p_comment': comment});

  static Future<String?> submitClaim(String order, String reason, String details) =>
      _call('submit_claim', {'p_order': order, 'p_reason': reason, 'p_details': details});

  static Future<String?> reportListing(String title, String reason, String details) =>
      _call('report_listing', {'p_title': title, 'p_reason': reason, 'p_details': details});

  static Future<String?> answerClaim(String claimId, String message) => _call('answer_claim', {'p_claim': claimId, 'p_message': message});

  static Future<String?> _call(String fn, Map<String, dynamic> params) async {
    final c = _c;
    if (c == null) return 'Connexion requise.';
    try {
      await c.rpc(fn, params: params);
      return null;
    } catch (e) {
      return _msg(e);
    }
  }

  /// Fonction serveur qui renvoie une valeur (identifiant, code, objet) : (data, error) ; error null si succès.
  /// [timeout] : délai au-delà duquel l'appel est considéré comme échoué ([timeoutMessage] est alors renvoyé comme erreur).
  /// L'état réel côté serveur reste inconnu : le message doit le dire, jamais annoncer un succès.
  static Future<({Object? data, String? error})> rpc(String fn, Map<String, dynamic> params, {Duration? timeout, String? timeoutMessage}) async {
    final c = _c;
    if (c == null) return (data: null, error: 'Connexion requise.');
    try {
      final Future<dynamic> f = c.rpc(fn, params: params);
      return (data: (timeout == null ? await f : await f.timeout(timeout)) as Object?, error: null);
    } on TimeoutException {
      return (data: null, error: timeoutMessage ?? 'Le serveur n’a pas répondu à temps. Réessayez.');
    } catch (e) {
      return (data: null, error: _msg(e));
    }
  }

  /// Lecture d'une table protégée par RLS (le serveur ne renvoie que ce que le compte peut voir).
  static Future<({List<Map<String, dynamic>> rows, String? error})> rows(String table, String select,
      {Map<String, Object> eq = const {}, String? order, bool ascending = false, int limit = 50}) async {
    final c = _c;
    if (c == null) return (rows: const <Map<String, dynamic>>[], error: 'Connexion requise.');
    try {
      dynamic q = c.from(table).select(select);
      for (final e in eq.entries) {
        q = q.eq(e.key, e.value);
      }
      if (order != null) q = q.order(order, ascending: ascending);
      final r = await q.limit(limit);
      return (rows: [for (final x in r as List) Map<String, dynamic>.from(x as Map)], error: null);
    } catch (e) {
      return (rows: const <Map<String, dynamic>>[], error: _msg(e));
    }
  }

  /// Dépôt d'un fichier dans un compartiment ; renvoie un message d'erreur lisible, ou null si le fichier est enregistré.
  static Future<String?> uploadFile(String bucket, String path, Uint8List bytes, String mime) async {
    final c = _c;
    if (c == null || c.auth.currentUser == null) return 'Connexion requise.';
    try {
      await c.storage.from(bucket).uploadBinary(path, bytes, fileOptions: FileOptions(contentType: mime, upsert: false));
      return null;
    } on StorageException catch (e) {
      final m = e.message.toLowerCase();
      if (m.contains('mime') || m.contains('type')) return 'Type de fichier refusé.';
      if (m.contains('size') || m.contains('large') || m.contains('exceed')) return 'Fichier trop lourd.';
      if (m.contains('bucket') || m.contains('not found')) return 'Le stockage n’est pas encore activé sur ce serveur.';
      if (m.contains('row-level') || m.contains('unauthorized')) return 'Votre compte n’est pas autorisé à déposer ce fichier.';
      return 'Envoi impossible : ${e.message}';
    } catch (_) {
      return 'Envoi interrompu. Vérifiez votre connexion et réessayez.';
    }
  }

  static Future<void> removeFile(String bucket, String path) async {
    try {
      await _c?.storage.from(bucket == MediaAccess.publicBucket ? MediaAccess.bucketOf(path) : bucket).remove([path]);
    } catch (_) {}
  }

  static String publicFileUrl(String bucket, String path) {
    try {
      return _c?.storage.from(bucket).getPublicUrl(path) ?? '';
    } catch (_) {
      return '';
    }
  }

  /// URL d'une photo ou vidéo de publication : publique (`post-media`) ; URL signée de 1 h au plus pour un média non public déjà préparé par [MediaAccess.warm].
  static String postMediaUrl(String path) => MediaAccess.cached(path) ?? publicFileUrl('post-media', path);

  static Future<String?> signedFileUrl(String bucket, String path) async {
    try {
      return await _c?.storage.from(bucket).createSignedUrl(path, 3600);
    } catch (_) {
      return null;
    }
  }

  /// Contenu d'un fichier privé (le serveur ne le sert qu'aux comptes autorisés) ; null si la lecture est refusée ou impossible.
  static Future<Uint8List?> downloadFile(String bucket, String path) async {
    try {
      return await _c?.storage.from(bucket).download(path);
    } catch (_) {
      return null;
    }
  }

  /// Edge Function appelée avec la session courante : (data, error) ; le message d'erreur du serveur est repris quand il existe.
  static Future<({Map<String, dynamic>? data, String? error})> invokeFunction(String name, Map<String, dynamic> body) async {
    final c = _c;
    if (c == null) return (data: null, error: 'Connexion requise.');
    try {
      final r = await c.functions.invoke(name, body: body);
      final d = r.data;
      return (data: d is Map ? Map<String, dynamic>.from(d) : <String, dynamic>{}, error: null);
    } on FunctionException catch (e) {
      final d = e.details;
      if (d is Map && d['message'] is String) return (data: null, error: d['message'] as String);
      return (data: null, error: e.status == 404 ? 'Ce service n’est pas encore installé sur le serveur.' : 'Le service n’a pas répondu (${e.status}).');
    } catch (_) {
      return (data: null, error: 'Connexion impossible. Réessayez.');
    }
  }

  /// Identifiant de la personne connectée (dossier de ses fichiers), ou null.
  static String? get userId => _c?.auth.currentUser?.id;

  /// Dépôt dans le compartiment privé « project-files » (chemin dans le dossier de la personne connectée).
  static Future<({String? path, String? error})> uploadProjectFile(String scope, String name, Uint8List bytes, String mime) async {
    final c = _c;
    final uid = c?.auth.currentUser?.id;
    if (c == null || uid == null) return (path: null, error: 'Connexion requise.');
    final safe = name.replaceAll(RegExp(r'[^A-Za-z0-9._-]+'), '_');
    final path = '$uid/$scope/${DateTime.now().microsecondsSinceEpoch}-$safe';
    try {
      await c.storage.from('project-files').uploadBinary(path, bytes, fileOptions: FileOptions(contentType: mime));
      return (path: path, error: null);
    } on StorageException catch (e) {
      final m = e.message.toLowerCase();
      if (m.contains('mime') || m.contains('type')) return (path: null, error: 'Type de fichier refusé (JPG, PNG, WebP, PDF, MP4, ZIP).');
      if (m.contains('size') || m.contains('large')) return (path: null, error: 'Fichier trop lourd (50 Mo au maximum).');
      if (m.contains('bucket')) return (path: null, error: 'Le stockage des fichiers n’est pas encore activé (migration 20261031b).');
      return (path: null, error: e.message);
    } catch (e) {
      return (path: null, error: _msg(e));
    }
  }

  /// Lien temporaire (1 h) vers un fichier du compartiment privé, si le compte y a droit.
  static Future<String?> projectFileUrl(String path) async {
    try {
      return await _c?.storage.from('project-files').createSignedUrl(path, 3600);
    } catch (_) {
      return null;
    }
  }

  /// Double authentification (TOTP) : facteurs du compte connecté. [strict] : une erreur de lecture est propagée au lieu de devenir « aucun facteur ».
  static Future<List<Factor>> totpFactors({bool strict = false}) async {
    final c = _c;
    if (c == null || c.auth.currentUser == null) return const [];
    try {
      return (await c.auth.mfa.listFactors()).totp;
    } catch (_) {
      if (strict) rethrow;
      return const [];
    }
  }

  static Future<({AuthMFAEnrollResponse? enrolled, String? error})> enrollTotp() async {
    final c = _c;
    if (c == null || c.auth.currentUser == null) return (enrolled: null, error: 'Connexion requise.');
    try {
      // un facteur jamais vérifié (activation abandonnée) est retiré avant d'en créer un nouveau
      for (final f in (await c.auth.mfa.listFactors()).all) {
        if (f.status == FactorStatus.unverified) await c.auth.mfa.unenroll(f.id);
      }
      return (enrolled: await c.auth.mfa.enroll(factorType: FactorType.totp, issuer: 'Boutik-École', friendlyName: 'Application ${DateTime.now().millisecondsSinceEpoch}'), error: null);
    } on AuthException catch (e) {
      return (enrolled: null, error: e.message.toLowerCase().contains('disabled') ? 'La double authentification n’est pas activée sur le serveur.' : e.message);
    }
  }

  static Future<String?> verifyTotp(String factorId, String code) async {
    final c = _c;
    if (c == null) return 'Connexion requise.';
    try {
      await c.auth.mfa.challengeAndVerify(factorId: factorId, code: code);
      return null;
    } on AuthException catch (e) {
      return e.message.toLowerCase().contains('invalid') ? 'Code incorrect ou expiré.' : e.message;
    } catch (_) {
      return 'Vérification impossible pour le moment. Réessayez.';
    }
  }

  /// Facteur TOTP vérifié dont le code reste à saisir pour cette session (niveau d'assurance aal1 alors que le compte exige aal2), sinon null.
  /// Le niveau se lit dans le jeton de la session : sans réseau, la porte reste fermée plutôt que de laisser passer.
  static Future<String?> pendingSecondFactor() async {
    final c = _c;
    final session = c?.auth.currentSession;
    if (c == null || session == null) return null;
    try {
      final aal = c.auth.mfa.getAuthenticatorAssuranceLevel();
      if (aal.currentLevel == AuthenticatorAssuranceLevels.aal2) return null;
      final local = session.user.factors;
      var verified = [for (final f in local ?? const <Factor>[]) if (f.status == FactorStatus.verified && f.factorType == FactorType.totp) f];
      if (verified.isEmpty && local == null) {
        try {
          verified = (await c.auth.mfa.listFactors().timeout(const Duration(seconds: 8))).totp.where((f) => f.status == FactorStatus.verified).toList();
        } catch (_) {}
      }
      return verified.isEmpty ? null : verified.first.id;
    } catch (_) {
      return null;
    }
  }

  /// Réclamations visibles par la personne connectée (les siennes, ou celles qui concernent ses ventes).
  static Future<List<Map<String, dynamic>>> claims() async {
    final c = _c;
    if (c == null) return const [];
    try {
      final r = await c.from('claims').select('id,order_id,reason,details,status,answer,created_at,claimant_id').order('created_at', ascending: false);
      return [for (final x in r) Map<String, dynamic>.from(x as Map)];
    } catch (_) {
      return const [];
    }
  }

  /// Notes de toutes les annonces : titre -> (moyenne, nombre d'avis). Les avis sont publics.
  static Future<Map<String, ({double average, int total})>> allRatings() async {
    final c = _c;
    if (c == null) return const {};
    try {
      final r = await c.from('reviews').select('rating,listings(title)');
      final sum = <String, int>{}, n = <String, int>{};
      for (final x in r) {
        final t = (x['listings'] as Map?)?['title'] as String?;
        if (t == null) continue;
        sum[t] = (sum[t] ?? 0) + (x['rating'] as int);
        n[t] = (n[t] ?? 0) + 1;
      }
      return {for (final t in n.keys) t: (average: (sum[t]! / n[t]!), total: n[t]!)};
    } catch (_) {
      return const {};
    }
  }

  /// Note moyenne publique d'une annonce.
  static Future<({double average, int total})?> listingRating(String title) async {
    final c = _c;
    if (c == null) return null;
    try {
      final r = await c.rpc('listing_rating', params: {'p_title': title}) as List;
      if (r.isEmpty || r.first['total'] == 0) return null;
      return (average: (r.first['average'] as num).toDouble(), total: r.first['total'] as int);
    } catch (_) {
      return null;
    }
  }

  /// Message affichable pour une erreur du serveur : un texte technique (refus de permission, fonction, JWT, SQL) n'est jamais
  /// montré à l'utilisateur ; seuls les messages métier lisibles (français, sans vocabulaire technique) sont conservés.
  /// Message quand le service ne répond pas. Le faux « connexion impossible, vérifiez votre réseau » est supprimé : on ne parle de réseau
  /// que si le navigateur lui-même se dit hors ligne.
  static String serviceDownMessage() => browserOnline() ? 'Le service ne répond pas pour le moment. Réessayez dans un instant.' : 'Vous êtes hors ligne. Reconnectez-vous puis réessayez.';
  static bool isServiceMessage(String m) => m == 'Le service ne répond pas pour le moment. Réessayez dans un instant.' || m == 'Vous êtes hors ligne. Reconnectez-vous puis réessayez.';

  static String userMessage(String raw) {
    raw = raw.replaceAll(RegExp(r'\s*\(variant_[a-z_]+\)'), ''); // codes internes du stock par variante : le texte du serveur suffit
    final low = raw.toLowerCase();
    const reseau = ['socketexception', 'clientexception', 'failed host lookup', 'xmlhttprequest', 'connection closed', 'connection refused', 'network', 'handshake', 'timeoutexception'];
    if (reseau.any(low.contains)) return serviceDownMessage();
    const technique = ['is not a subtype', 'null check operator', 'permission denied', 'function', 'exception', 'stack', 'dart', 'postgrest', 'jwt', 'violates', 'row-level', 'rls', 'syntax', 'relation ', 'column ', 'null value', 'pgrst', 'not authenticated', 'unauthorized'];
    if (low.contains('not authenticated') || low.contains('jwt') || low.contains('unauthorized')) return 'Votre session a expiré. Reconnectez-vous puis réessayez.';
    // Ces deux messages SQL sont levés pour un compte suspendu (aucun rôle n'est vérifié à cet endroit).
    if (low.contains('publication réservée aux étudiants et au département') || low.contains('histoires réservées aux étudiants et au département')) {
      return 'Votre compte est suspendu : publication impossible. Contactez l’administration.';
    }
    if (low.contains('out of range') || low.contains('integer out of')) return 'Ce montant est trop élevé : saisissez une valeur plus petite.';
    if (technique.any(low.contains)) return 'Cette action n’est pas disponible pour votre compte pour le moment. Si le problème continue, contactez le support.';
    return raw;
  }

  /// Dépose une demande de certification (état « en attente ») ; la décision appartient au département.
  static Future<String?> requestCertification({String motive = '', String links = ''}) async {
    final c = _c;
    if (c == null) return 'Connexion au serveur impossible.';
    try {
      await c.rpc('submit_certification_request', params: {'p_motive': motive, 'p_links': links});
      return null;
    } on PostgrestException catch (e) {
      return userMessage(e.message);
    } catch (_) {
      return 'Connexion au serveur impossible.';
    }
  }

  /// Adresse de la session ouverte (le client Supabase conserve la session dans le navigateur).
  static String? get sessionEmail => _c?.auth.currentUser?.email;

  /// Recharge le profil du titulaire de la session ouverte, rien d'autre. [attempts] > 1 : en cas d'erreur réseau (pas de ligne trouvée),
  /// nouvelles tentatives espacées ; si toutes échouent, [restoreFailed] reste vrai (le profil n'est alors pas « vide » : il n'a pas pu être lu).
  static Future<Account?> restore({int attempts = 1}) async {
    final c = _c;
    final u = c?.auth.currentUser;
    if (c == null || u == null) return null;
    for (var i = 0; i < attempts; i++) {
      try {
        final row = await c.from('profiles').select().eq('id', u.id).maybeSingle();
        restoreFailed = false;
        if (row == null) return null;
        final a = _fromRow(row, u.email ?? '');
        return a.suspended ? null : a;
      } catch (_) {
        restoreFailed = true;
        if (i < attempts - 1) await Future<void>.delayed(Duration(milliseconds: 900 * (i + 1)));
      }
    }
    return null;
  }

  /// Vrai quand la session est ouverte mais que la lecture du profil a échoué (réseau, serveur) : l'application affiche alors une erreur honnête, jamais un profil vide.
  static bool restoreFailed = false;

  /// Vrai quand la session a été perdue sans déconnexion demandée (écran 150-2) ; remis à faux à la connexion suivante.
  static bool sessionWasLost = false;

  /// Vrai pendant une déconnexion demandée par l'utilisateur (sinon, une perte de session est une expiration : écran 150-2).
  static bool signingOut = false;

  /// Vrai quand la dernière connexion a ouvert un compte SANS profil (choix du rôle sauté ou interrompu) : l'application renvoie alors vers l'écran 13.
  static bool profileMissing = false;

  /// Codes de secours 2FA : crée 8 nouveaux codes (session aal2 exigée) ; les codes ne sont renvoyés qu'ici.
  static Future<({List<String> codes, String? error})> backupCodesGenerate() async {
    final r = await rpc('mfa_backup_codes_generate', const {});
    if (r.error != null) return (codes: const <String>[], error: userMessage(r.error!));
    return (codes: [for (final x in (r.data as List? ?? const [])) '$x'], error: null);
  }

  /// Nombre de codes de secours restants (null : lecture impossible).
  static Future<int?> backupCodesRemaining() async {
    final r = await rpc('mfa_backup_codes_status', const {});
    if (r.error != null || r.data is! Map) return null;
    return ((r.data as Map)['remaining'] as num?)?.toInt();
  }

  /// Récupération avec un code de secours : 'ok' (la 2FA du compte est désactivée), 'invalid', 'locked' ; sinon error.
  static Future<({String? status, String? error})> useBackupCode(String code) async {
    final r = await rpc('mfa_use_backup_code', {'p_code': code});
    if (r.error != null) return (status: null, error: userMessage(r.error!));
    return (status: '${r.data}', error: null);
  }

  /// Administration (écran 128) : comptes lisibles par l'administrateur (RLS), les plus récents d'abord.
  static Future<List<Account>?> adminAccounts() async {
    final c = _c;
    if (c == null || c.auth.currentUser == null) return null;
    try {
      final rows = await c.from('profiles').select().order('created_at', ascending: false).limit(500);
      return [for (final r in rows) _fromRow(r, (r['email'] ?? '').toString())];
    } catch (_) {
      return null;
    }
  }

  /// Signalements d'annonces visibles par la modération (RLS : support, département, administration), les plus récents d'abord.
  static Future<List<Map<String, dynamic>>?> moderationReports() async {
    final c = _c;
    if (c == null || c.auth.currentUser == null) return null;
    try {
      final rows = await c.from('listing_reports').select('id,listing_id,reason,details,status,created_at,listings(title)').order('created_at', ascending: false).limit(200);
      return [for (final r in rows) Map<String, dynamic>.from(r)];
    } catch (_) {
      return null;
    }
  }

  /// Statut d'un signalement (open, reviewing, closed), appliqué par le serveur. Retourne null si le serveur a confirmé.
  static Future<String?> setReportStatus(String reportId, String status) async {
    final c = _c;
    if (c == null || c.auth.currentUser == null) return 'Connexion requise.';
    try {
      await c.rpc('set_report_status', params: {'p_report': reportId, 'p_status': status});
      return null;
    } on PostgrestException catch (e) {
      if (e.code == 'PGRST202' || e.code == '42883') return 'Fonction serveur non encore installée (migration 20261101000000 à appliquer).';
      return e.message;
    } catch (_) {
      return 'Connexion au serveur impossible. Réessayez.';
    }
  }

  /// Rôle et suspension d'un compte, appliqués par le serveur (admin_set_account). Retourne null si le serveur a confirmé.
  static Future<String?> adminSetAccount(String userId, String role, bool suspended) async {
    final c = _c;
    if (c == null || c.auth.currentUser == null) return 'Connexion requise.';
    if (userId.isEmpty) return 'Compte sans identifiant serveur.';
    try {
      await c.rpc('admin_set_account', params: {'p_user': userId, 'p_role': role, 'p_suspended': suspended});
      return null;
    } on PostgrestException catch (e) {
      if (e.code == 'PGRST202' || e.code == '42883') return 'Fonction serveur non encore installée (migration 20261101000000 à appliquer).';
      return e.message;
    } catch (_) {
      return 'Connexion au serveur impossible. Réessayez.';
    }
  }

  /// Ferme les sessions de ce compte sur TOUS les appareils. Retourne false si la révocation côté serveur a échoué (hors ligne, délai dépassé…) :
  /// la session locale de cet appareil est alors fermée quand même (le client la retire avant d'appeler le serveur). Le motif réel est
  /// gardé dans [signOutAllError] pour être affiché tel quel plutôt que remplacé par un message générique.
  static Future<bool> signOutAll() async {
    final c = _c;
    signOutAllError = null;
    if (c == null) return false;
    signingOut = true;
    try {
      await c.auth.signOut(scope: SignOutScope.global).timeout(const Duration(seconds: 12));
      return true;
    } on TimeoutException {
      signOutAllError = 'le serveur n’a pas répondu à temps';
      return false;
    } on AuthException catch (e) {
      signOutAllError = '${e.message}${e.statusCode == null ? '' : ' (${e.statusCode})'}';
      return false;
    } catch (_) {
      signOutAllError = 'connexion au serveur impossible';
      return false;
    }
  }

  static String? signOutAllError;

  /// [before] s'exécute tant que la session est encore valide (désinscription de l'appareil des notifications) ; une panne ou une attente
  /// trop longue ne bloque jamais la déconnexion.
  static Future<void> signOut({Future<void> Function()? before}) async {
    signingOut = true;
    if (before != null && _c?.auth.currentUser != null) {
      try {
        await before().timeout(const Duration(seconds: 5));
      } catch (_) {}
    }
    try {
      await _c?.auth.signOut();
    } catch (_) {}
  }

  /// Dépôt d'une image de boutique/produit ou d'une vidéo dans un compartiment public, dossier du compte ; renvoie l'URL publique.
  static Future<({String? error, String? url})> uploadPublic(String bucket, String folder, Uint8List bytes, String name, String mime) async {
    final c = _c;
    final uid = c?.auth.currentUser?.id;
    if (c == null || uid == null) return (error: 'Connexion requise.', url: null);
    final safe = name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final path = '$uid/$folder/${DateTime.now().microsecondsSinceEpoch}-$safe';
    try {
      await c.storage.from(bucket).uploadBinary(path, bytes, fileOptions: FileOptions(contentType: mime));
      return (error: null, url: c.storage.from(bucket).getPublicUrl(path));
    } catch (e) {
      final m = e.toString();
      if (m.contains('mime') || m.contains('415')) return (error: bucket == 'listing-videos' ? 'Format accepté : MP4 ou WebM.' : 'Format accepté : JPEG, PNG ou WebP.', url: null);
      if (m.contains('413') || m.contains('too large')) return (error: bucket == 'listing-videos' ? 'Vidéo trop lourde (30 Mo maximum).' : 'Image trop lourde (5 Mo maximum).', url: null);
      return (error: 'Envoi impossible pour le moment.', url: null);
    }
  }

  /// Code promo saisi au panier et packs ajoutés au panier (titre de la ligne -> identifiant du pack) : transmis à la commande.
  static String promoCode = '';
  static final Map<String, String> packLines = {};

  /// URL publique d'un fichier d'un compartiment en lecture publique.
  static String publicUrl(String bucket, String path) {
    try {
      return _c?.storage.from(bucket).getPublicUrl(path) ?? '';
    } catch (_) {
      return '';
    }
  }

  /// Confirme une commande à payer à la livraison (après sa création) : le vendeur la voit et la prépare, l'argent est encaissé à la remise.
  static Future<String?> confirmCodOrder(String number) async {
    final c = _c;
    if (c == null) return 'Connexion requise.';
    try {
      await c.rpc('confirm_cod_order', params: {'p_number': number});
      return null;
    } on PostgrestException catch (e) {
      return userMessage(e.message);
    } catch (_) {
      return serviceDownMessage();
    }
  }

  /// Lignes envoyées au serveur : une ligne « Pack » porte la clé pack (le serveur la décompose), les autres leur titre.
  static List<Map<String, dynamic>> orderItems(List<CartLine> lines) => [
        for (final l in lines)
          (l.packId ?? packLines[l.title]) != null ? {'pack': l.packId ?? packLines[l.title], 'qty': l.qty} : {'title': l.title, 'qty': l.qty, if ((l.listingId ?? '').isNotEmpty) 'id': l.listingId, if ((l.variant ?? '').isNotEmpty) 'variant': l.variant, if ((l.variantId ?? '').isNotEmpty) 'variant_id': l.variantId}
      ];

  /// Création de commande côté serveur : le serveur recalcule les prix (prix figé à la commande, vente flash, code promo), décrémente le
  /// stock sans survente et sépare les lignes par boutique. Le client n'envoie que des titres, des quantités et un code.
  /// Une clé d'idempotence (même panier, même mode, même adresse, même quart d'heure) évite deux commandes si la réponse se perd et que l'on réessaie.
  /// Retourne {number, subtotal, fee, discount} ou {error: message lisible}.
  static Future<Map<String, dynamic>> createOrder(List<CartLine> lines, bool home, String method, {String? address}) async {
    final c = _c;
    if (c == null || c.auth.currentUser == null) return {'error': 'Connexion requise pour passer commande.'};
    final items = orderItems(lines);
    var code = promoCode;
    if (code.isEmpty) {
      // promotion automatique créée par l'administrateur : elle s'applique à chaque commande (le serveur l'ignore si elle ne s'applique pas au panier)
      try {
        final a = await c.rpc('active_auto_promo');
        if (a is Map && a['code'] != null) code = '${a['code']}';
      } catch (_) {}
    }
    final addr = home && address != null && address.isNotEmpty ? address : '';
    final sig = '${c.auth.currentUser!.id}|${items.map((e) => '${e['pack'] ?? e['title']}x${e['qty']}${e['variant_id'] ?? ''}').join(',')}|$home|$method|$addr|$code|${DateTime.now().millisecondsSinceEpoch ~/ 900000}';
    final key = sig.hashCode.toRadixString(16).padLeft(8, '0') + sig.length.toRadixString(16).padLeft(2, '0');
    try {
      // contrôle sans écriture, ligne par ligne : tous les articles refusés sont nommés avec leur boutique (fonction absente : la commande décide seule)
      try {
        final check = await c.rpc('cart_check', params: {'p_items': items});
        final msg = cartIssuesMessage(check);
        if (msg != null) return {'error': msg, 'issues': (check as Map)['lines']};
      } on PostgrestException catch (e) {
        if (e.code != 'PGRST202' && e.code != '42883') return {'error': userMessage(e.message)};
      }
      final r = await c.rpc('marketplace_checkout', params: {
        'p_items': items,
        'p_home': home,
        'p_method': method,
        if (addr.isNotEmpty) 'p_address': addr,
        if (code.isNotEmpty) 'p_code': code,
        'p_key': 'k$key',
      });
      return Map<String, dynamic>.from(r as Map);
    } on PostgrestException catch (e) {
      if (e.code != 'PGRST202' && e.code != '42883') return {'error': userMessage(e.message)};
      return {'error': 'La commande n’est pas disponible pour le moment. Réessayez plus tard ou contactez le support.'};
    } catch (_) {
      return {'error': serviceDownMessage()};
    }
  }

  static Future<void> audit(String actor, String action, String target, String category, String level) async {
    final c = _c;
    if (c == null || c.auth.currentUser == null) return;
    // Finances, comptes, paramètres, modération : journalisés par la fonction serveur qui exécute l'action (le serveur ignore ces catégories côté client).
    if (category != 'Connexions' && category != 'Validations') return;
    try {
      // L'acteur est déterminé par le serveur (jamais fourni par le client).
      await c.rpc('log_audit', params: {'p_action': action, 'p_target': target, 'p_category': category, 'p_level': level});
    } catch (_) {}
  }

  // ---- Lot F1 : recherche de talents et porte de publication de l'entreprise (règles appliquées par le serveur)

  /// Recherche de talents (RPC `talents_search`) : le serveur applique toutes les règles de visibilité (entreprise approuvée,
  /// étudiant proposé aux recruteurs, nom abrégé sauf CV publié). [locked] : l'entreprise n'est pas encore vérifiée ([reason] l'explique).
  /// [skills] : l'étudiant doit avoir TOUTES les compétences listées.
  static Future<({List<Map<String, dynamic>> items, int total, bool locked, String? reason, String? error})> talentsSearch(
      {String query = '', String filiere = '', List<String> skills = const [], int limit = 20, int offset = 0}) async {
    final r = await rpc('talents_search', {'p_query': query, 'p_filiere': filiere, 'p_skills': skills, 'p_limit': limit, 'p_offset': offset});
    final d = r.data;
    if (r.error != null || d is! Map) {
      return (items: const <Map<String, dynamic>>[], total: 0, locked: false, reason: null, error: r.error ?? 'Recherche indisponible.');
    }
    final items = d['items'];
    return (
      items: [for (final x in (items is List ? items : const [])) if (x is Map) Map<String, dynamic>.from(x)],
      total: (d['total'] as num?)?.toInt() ?? 0,
      locked: d['locked'] == true,
      reason: d['reason'] as String?,
      error: null,
    );
  }

  /// Ce que le compte peut publier MAINTENANT (RPC `company_publish_status`) : vérification de la fiche, forfait, quotas restants, plafond quotidien.
  /// Clés : `can` {need, offer, contest, draft}, `reasons` (message de refus ou null), `needs`/`offers`/`contests` {used, max, remaining}, `daily` {used, max, next_at},
  /// `verified`, `plan`, `is_org`, `can_publish`. À appeler AVANT d'ouvrir un formulaire de publication. [owner] : publier au nom d'une entreprise dont on est administrateur.
  static Future<({Map<String, dynamic>? status, String? error})> companyPublishStatus({String? owner}) async {
    final r = await rpc('company_publish_status', {'p_owner': ?owner});
    final d = r.data;
    if (r.error != null || d is! Map) return (status: null, error: r.error ?? 'État de publication indisponible.');
    return (status: Map<String, dynamic>.from(d), error: null);
  }
}
