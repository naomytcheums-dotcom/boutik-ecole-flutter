import 'date_pick.dart';
import 'package:flutter/material.dart' hide Text;
import '../i18n.dart' show Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../gen.dart';
import 'auth.dart';
import 'backend.dart';
import 'hackathons.dart';
import 'talents.dart' show askText;

/// Concours réels (migration 20261101000200) : liste, équipes, dépôt, jury, classement, publication et modération.
/// Toute écriture passe par une fonction serveur ; aucun succès n'est annoncé sans sa réponse.

const _mois = ['janv.', 'févr.', 'mars', 'avr.', 'mai', 'juin', 'juil.', 'août', 'sept.', 'oct.', 'nov.', 'déc.'];

String _jour(DateTime d) => '${d.day} ${_mois[d.month - 1]}';

/// Fiche concours (format de l'écran) à partir d'une ligne serveur ; [teams] = équipes déjà inscrites.
Hackathon contestFromRow(Map<String, dynamic> r, int teams) {
  final s = DateTime.tryParse('${r['starts_on'] ?? ''}');
  final e = DateTime.tryParse('${r['ends_on'] ?? ''}');
  final close = DateTime.tryParse('${r['reg_close_at'] ?? ''}')?.toLocal();
  final dates = s == null ? (close == null ? '' : 'Inscriptions jusqu’au ${_jour(close)}') : (e == null || e == s ? _jour(s) : '${s.day}–${_jour(e)}');
  final st = '${r['status'] ?? ''}';
  final open = st == 'published' && (close == null || close.isAfter(DateTime.now()));
  return Hackathon(
    '${r['id']}',
    '${r['title'] ?? ''}',
    dates,
    '${r['city'] ?? 'En ligne'}',
    (r['prize'] as num?)?.toInt() ?? 0,
    (r['places'] as num?)?.toInt() ?? 0,
    switch (st) { 'judging' => 'Jury', 'results' => 'Résultats', 'cancelled' => 'Annulé', _ => open ? 'Ouvert' : 'Clos' },
    free: ((r['entry_fee'] as num?)?.toInt() ?? 0) == 0,
    fee: (r['entry_fee'] as num?)?.toInt() ?? 0,
    hours: s != null && e != null ? (e.difference(s).inDays + 1) * 24 : 48,
    desc: '${r['description'] ?? ''}',
    theme: '${r['theme'] ?? ''}',
    rules: '${r['rules'] ?? ''}',
    regClose: close,
    submitClose: DateTime.tryParse('${r['submit_close_at'] ?? ''}')?.toLocal(),
    taken: teams,
    serverStatus: st,
  );
}

/// Concours visibles sur le serveur (publiés, en jury, résultats ; tous pour le département) ; null avant la première lecture.
class ServerContests extends Notifier<List<Hackathon>?> {
  @override
  List<Hackathon>? build() {
    if (!Backend.ready) return null;
    ref.watch(authProvider.select((a) => a.current?.serverId ?? ''));
    Future.microtask(refresh);
    return null;
  }

  Future<String?> refresh() async {
    final c = await Backend.rows('contests', 'id,title,description,theme,rules,city,reg_close_at,submit_close_at,starts_on,ends_on,prize,places,status,entry_fee', order: 'reg_close_at', ascending: true, limit: 100);
    if (!ref.mounted) return null;
    final errors = ref.read(contestsErrorProvider.notifier);
    if (c.error != null) {
      errors.set('Les concours ne peuvent pas être chargés pour le moment.');
      return c.error;
    }
    final counts = <String, int>{};
    String? teamsError;
    // la table des équipes n'est lisible que par un compte connecté
    if (Backend.userId != null) {
      final t = await Backend.rows('contest_teams', 'contest_id', limit: 1000);
      if (!ref.mounted) return null;
      teamsError = t.error;
      for (final x in t.rows) {
        counts.update('${x['contest_id']}', (v) => v + 1, ifAbsent: () => 1);
      }
    }
    contestTeamsReadable = teamsError == null;
    errors.set(teamsError == null ? '' : 'Le nombre d’équipes inscrites ne peut pas être lu pour le moment.');
    state = [for (final r in c.rows) if (r['status'] != 'cancelled') contestFromRow(r, counts['${r['id']}'] ?? 0)];
    return teamsError;
  }
}

final serverContestsProvider = NotifierProvider<ServerContests, List<Hackathon>?>(ServerContests.new);

/// Relit les concours ; en cas d'échec, dit pourquoi et propose « Réessayer » au lieu de laisser une liste vide.
Future<void> reloadContests(BuildContext context, WidgetRef ref) async {
  while (true) {
    final err = await ref.read(serverContestsProvider.notifier).refresh();
    if (err == null || !context.mounted) return;
    final again = await gDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Lecture impossible'),
        content: Text(ref.read(contestsErrorProvider)),
        actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Fermer')), FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Réessayer'))],
      ),
    );
    if (again != true || !context.mounted) return;
  }
}

/// Mes équipes : concours → (équipe, capitaine ?). Lues sur le serveur (RLS : mes adhésions).
class MyContestTeams extends Notifier<Map<String, ({String teamId, String name, bool captain})>> {
  bool loadFailed = false;

  @override
  Map<String, ({String teamId, String name, bool captain})> build() {
    if (!Backend.ready) return const {};
    final uid = ref.watch(authProvider.select((a) => a.current?.serverId ?? ''));
    if (uid.isNotEmpty) Future.microtask(refresh);
    return const {};
  }

  Future<void> refresh() async {
    final r = await Backend.rows('contest_members', 'status,team_id,contest_teams(contest_id,name,captain_id)', limit: 200);
    if (!ref.mounted) return;
    loadFailed = r.error != null;
    if (r.error != null) return;
    final me = ref.read(profileAccountProvider).serverId;
    state = {
      for (final m in r.rows)
        if (m['status'] != 'invited' && m['contest_teams'] is Map)
          '${(m['contest_teams'] as Map)['contest_id']}': (
            teamId: '${m['team_id']}',
            name: '${(m['contest_teams'] as Map)['name']}',
            captain: '${(m['contest_teams'] as Map)['captain_id']}' == me,
          ),
    };
  }
}

final myContestTeamsProvider = NotifierProvider<MyContestTeams, Map<String, ({String teamId, String name, bool captain})>>(MyContestTeams.new);

/// Concours de travail d'un étudiant : le concours sélectionné s'il y a une équipe, sinon son unique équipe (arrivée par « Mes rubriques » sans avoir choisi un concours).
Hackathon contestOfMyTeam(Hackathon selected, Map<String, ({String teamId, String name, bool captain})> mine, List<Hackathon> all) {
  if (mine.containsKey(selected.id) || mine.length != 1) return selected;
  final id = mine.keys.first;
  return all.firstWhere((h) => h.id == id, orElse: () => selected);
}

/// Classement réel du concours affiché (vide tant que les résultats ne sont pas publiés, sauf jury et département).
class ServerRanking extends Notifier<List<Ranked>> {
  @override
  List<Ranked> build() {
    if (!Backend.ready) return const [];
    final id = ref.watch(currentEventProvider).id;
    if (id.isNotEmpty) Future.microtask(() => refresh(id));
    return const [];
  }

  Future<void> refresh(String contest) async {
    final r = await Backend.rpc('contest_ranking', {'p_contest': contest});
    if (r.error != null || !ref.mounted || r.data is! List) return;
    state = [
      for (final x in r.data as List)
        Ranked('${(x as Map)['team_name']}', '${x['project']}', (((x['total'] as num?) ?? 0) * 100 / 40).round()),
    ];
  }
}

final serverRankingProvider = NotifierProvider<ServerRanking, List<Ranked>>(ServerRanking.new);

Future<String?> _call(BuildContext context, String fn, Map<String, dynamic> params, String failTitle) async {
  final r = await Backend.rpc(fn, params);
  if (r.error != null && context.mounted) await gAlert(context, failTitle, r.error!);
  return r.error;
}

/// 162 : inscription réelle (le serveur vérifie règlement, places, échéance et rôle étudiant).
Future<bool> registerContestTeam(BuildContext context, WidgetRef ref, Hackathon ev, String name, String theme, {bool solo = false}) async {
  if (!await requireLogin(context, ref, 'vous inscrire') || !context.mounted) return false;
  final err = await _call(context, 'register_contest_team', {'p_contest': ev.id, 'p_name': name, 'p_theme': theme, 'p_solo': solo, 'p_rules': true}, 'Inscription refusée');
  if (err != null) return false;
  await ref.read(myContestTeamsProvider.notifier).refresh();
  if (context.mounted) await reloadContests(context, ref);
  if (context.mounted) gToast(context, 'Inscription enregistrée : ${ev.title}');
  return true;
}

/// 163, 164 : invitation d'un coéquipier par son adresse e-mail (capitaine).
Future<void> inviteContestMate(BuildContext context, WidgetRef ref) async {
  final ev = contestOfMyTeam(ref.read(currentEventProvider), ref.read(myContestTeamsProvider), ref.read(contestsProvider));
  final team = ref.read(myContestTeamsProvider)[ev.id];
  if (team == null && ref.read(myContestTeamsProvider.notifier).loadFailed) return gAlert(context, 'Invitation', 'Vos équipes de concours ne peuvent pas être lues pour le moment : réessayez dans un instant.');
  if (team == null || !team.captain) return gAlert(context, 'Invitation', 'Seul le capitaine d’une équipe inscrite à ce concours peut inviter.');
  final mail = await askText(context, title: 'Inviter un coéquipier', body: 'Adresse e-mail de son compte étudiant (5 membres au plus).', hint: 'prenom.nom@…', ok: 'Inviter', min: 5);
  if (mail == null || !context.mounted) return;
  if (await _call(context, 'invite_contest_member', {'p_team': team.teamId, 'p_email': mail}, 'Invitation refusée') == null && context.mounted) {
    gToast(context, 'Si cette adresse correspond à un compte étudiant, il reçoit votre invitation et doit l’accepter.');
  }
}

/// 165 : dépôt réel par le capitaine, après certification d'originalité. Renvoie vrai seulement si le projet a été déposé.
Future<bool> submitContestProject(BuildContext context, WidgetRef ref, String title, String link, String desc) async {
  final ev = contestOfMyTeam(ref.read(currentEventProvider), ref.read(myContestTeamsProvider), ref.read(contestsProvider));
  final team = ref.read(myContestTeamsProvider)[ev.id];
  if (team == null && ref.read(myContestTeamsProvider.notifier).loadFailed) {
    await gAlert(context, 'Dépôt', 'Vos équipes de concours ne peuvent pas être lues pour le moment : réessayez dans un instant.');
    return false;
  }
  if (team == null) {
    await gAlert(context, 'Dépôt', 'Votre équipe n’est pas inscrite à ce concours.');
    return false;
  }
  if (!team.captain) {
    await gAlert(context, 'Dépôt', 'Seul le capitaine de l’équipe dépose le projet.');
    return false;
  }
  final ok = await gDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: const Text('Dépôt définitif'),
      content: const Text('Je certifie que le projet est original. Après envoi, le dépôt ne peut plus être modifié.'),
      actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Annuler')), FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Je certifie et j’envoie'))],
    ),
  );
  if (ok != true || !context.mounted) return false;
  final err = await _call(context, 'submit_contest_project',
      {'p_team': team.teamId, 'p_title': title, 'p_description': desc, 'p_demo': link, 'p_video': null, 'p_deck': null, 'p_original': true, 'p_final': true}, 'Dépôt refusé');
  if (err != null) return false;
  if (context.mounted) gToast(context, 'Projet déposé : il sera transmis au jury après la clôture.');
  return true;
}

/// 167 : le juré (tout compte désigné par le département) choisit un projet à noter parmi ceux de ses concours en délibération, puis la note
/// (4 critères sur 10) est enregistrée par le serveur. Les projets de sa propre équipe ne sont jamais proposés.
Future<bool> scoreContestProject(BuildContext context, WidgetRef ref, List<int> scores) async {
  final r = await Backend.rpc('my_judging_projects', const {});
  if (!context.mounted) return false;
  if (r.error != null) {
    await gAlert(context, 'Lecture impossible', r.error!);
    return false;
  }
  final mine = [for (final s in (r.data is List ? r.data as List : const [])) if (s is Map) Map<String, dynamic>.from(s)];
  if (mine.isEmpty) {
    await gAlert(context, 'Aucun projet à noter', 'Vous n’êtes pas juré d’un concours en délibération, ou aucun projet n’a encore été soumis.');
    return false;
  }
  final pick = await gDialog<Map<String, dynamic>>(
    context: context,
    builder: (c) => SimpleDialog(title: const Text('Projet à noter'), children: [
      for (final s in mine)
        SimpleDialogOption(
          onPressed: () => Navigator.pop(c, s),
          child: Text('${s['title']} · ${s['team']} (${s['contest']})${s['my_total'] == null ? '' : ' — déjà noté ${s['my_total']} / 40'}'),
        ),
    ]),
  );
  if (pick == null || !context.mounted) return false;
  final err = await _call(context, 'score_contest_submission', {
    'p_submission': pick['submission_id'], 'p_innovation': scores[0], 'p_feasibility': scores[1], 'p_impact': scores[2], 'p_pitch': scores[3], 'p_comment': null,
  }, 'Note refusée');
  if (err != null) return false;
  if (context.mounted) gToast(context, 'Note enregistrée : ${scores.fold(0, (a, b) => a + b)} / 40 pour « ${pick['title']} »');
  return true;
}

/// 168 : publication réelle par le département : titre, description, thématique, règlement, lieu, frais, dates de début/fin (facultatives), clôtures, places et dotation.
Future<void> publishContestDialog(BuildContext context, WidgetRef ref) async {
  if (!Backend.ready) return gAlert(context, 'Hors connexion', 'La publication d’un concours nécessite la connexion au serveur.');
  final ctl = {for (final k in ['titre', 'description', 'theme', 'reglement', 'lieu', 'frais', 'debut', 'fin', 'inscriptions', 'depots', 'places', 'dotation']) k: TextEditingController()};
  ctl['lieu']!.text = 'Douala';
  ctl['places']!.text = '50';
  ctl['dotation']!.text = '0';
  ctl['frais']!.text = '0';
  final go = await gDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: const Text('Publier un concours'),
      content: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: ctl['titre'], decoration: const InputDecoration(labelText: 'Titre')),
          TextField(controller: ctl['description'], maxLines: 3, decoration: const InputDecoration(labelText: 'Présentation, critères, conditions (30 caractères min.)')),
          TextField(controller: ctl['theme'], decoration: const InputDecoration(labelText: 'Thématique (facultatif, 200 caractères)')),
          TextField(controller: ctl['reglement'], maxLines: 4, decoration: const InputDecoration(labelText: 'Règlement que les candidats acceptent (facultatif)')),
          TextField(controller: ctl['lieu'], decoration: const InputDecoration(labelText: 'Lieu ou « En ligne »')),
          TextField(controller: ctl['frais'], keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Frais d’inscription en FCFA (0 = gratuit ; réglés à l’organisateur)')),
          TextField(controller: ctl['debut'], onTap: () => pickDateInto(context, ctl['debut']!), decoration: const InputDecoration(labelText: 'Début du concours (AAAA-MM-JJ, facultatif)')),
          TextField(controller: ctl['fin'], onTap: () => pickDateInto(context, ctl['fin']!), decoration: const InputDecoration(labelText: 'Fin du concours (AAAA-MM-JJ, facultatif)')),
          TextField(controller: ctl['inscriptions'], onTap: () => pickDateInto(context, ctl['inscriptions']!), decoration: const InputDecoration(labelText: 'Clôture des inscriptions (AAAA-MM-JJ)')),
          TextField(controller: ctl['depots'], onTap: () => pickDateInto(context, ctl['depots']!), decoration: const InputDecoration(labelText: 'Clôture des dépôts (AAAA-MM-JJ)')),
          TextField(controller: ctl['places'], keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Places (équipes)')),
          TextField(controller: ctl['dotation'], keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Dotation en FCFA (versée par l’organisateur)')),
        ]),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Annuler')), FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Publier'))],
    ),
  );
  if (go != true || !context.mounted) return;
  final params = contestPublishParams({for (final e in ctl.entries) e.key: e.value.text});
  if (params == null) return gAlert(context, 'Dates invalides', 'Saisissez les dates au format AAAA-MM-JJ (début et fin sont facultatives).');
  final err = await _call(context, 'save_contest', params, 'Publication refusée');
  if (err != null || !context.mounted) return;
  await reloadContests(context, ref);
  if (context.mounted) gToast(context, 'Concours publié');
}

/// Paramètres de save_contest à partir des champs du dialogue de publication ; null si une date saisie est illisible.
Map<String, dynamic>? contestPublishParams(Map<String, String> f) {
  String g(String k) => (f[k] ?? '').trim();
  final reg = DateTime.tryParse(g('inscriptions'));
  final dep = DateTime.tryParse(g('depots'));
  if (reg == null || dep == null) return null;
  final start = g('debut').isEmpty ? null : DateTime.tryParse(g('debut'));
  final end = g('fin').isEmpty ? null : DateTime.tryParse(g('fin'));
  if ((g('debut').isNotEmpty && start == null) || (g('fin').isNotEmpty && end == null)) return null;
  String day(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  return {
    'p_id': null,
    'p_title': g('titre'),
    'p_description': g('description'),
    'p_theme': g('theme'),
    'p_rules': g('reglement'),
    'p_city': g('lieu'),
    'p_reg_close': DateTime(reg.year, reg.month, reg.day, 23, 59).toUtc().toIso8601String(),
    'p_submit_close': DateTime(dep.year, dep.month, dep.day, 23, 59).toUtc().toIso8601String(),
    'p_starts': start == null ? null : day(start),
    'p_ends': end == null ? null : day(end),
    'p_prize': int.tryParse(g('dotation').replaceAll(RegExp(r'\D'), '')) ?? 0,
    'p_places': int.tryParse(g('places')) ?? 0,
    'p_publish': true,
    'p_entry_fee': int.tryParse(g('frais').replaceAll(RegExp(r'\D'), '')) ?? 0,
  };
}

/// 169 : modération du concours affiché (jury, résultats, jurés, équipes écartées) par le département.
Future<void> moderateContestDialog(BuildContext context, WidgetRef ref) async {
  if (!Backend.ready) return gAlert(context, 'Hors connexion', 'La modération nécessite la connexion au serveur.');
  final ev = ref.read(currentEventProvider);
  if (ev.id.isEmpty) return gAlert(context, 'Modération', 'Aucun concours sélectionné.');
  final action = await gDialog<String>(
    context: context,
    builder: (c) => SimpleDialog(title: Text('Modérer : ${ev.title}'), children: [
      SimpleDialogOption(onPressed: () => Navigator.pop(c, 'juror'), child: const Text('Désigner un juré (e-mail)')),
      SimpleDialogOption(onPressed: () => Navigator.pop(c, 'judging'), child: const Text('Ouvrir la délibération du jury')),
      SimpleDialogOption(onPressed: () => Navigator.pop(c, 'results'), child: const Text('Publier les résultats')),
      SimpleDialogOption(onPressed: () => Navigator.pop(c, 'hide'), child: const Text('Écarter une équipe (motif obligatoire)')),
      SimpleDialogOption(onPressed: () => Navigator.pop(c, 'cancelled'), child: const Text('Annuler le concours')),
    ]),
  );
  if (action == null || !context.mounted) return;
  String? err;
  if (action == 'juror') {
    final mail = await askText(context, title: 'Désigner un juré', body: 'Adresse e-mail du compte du juré.', hint: 'prenom.nom@…', ok: 'Désigner', min: 5);
    if (mail == null || !context.mounted) return;
    err = await _call(context, 'assign_contest_juror', {'p_contest': ev.id, 'p_email': mail, 'p_add': true}, 'Désignation refusée');
  } else if (action == 'hide') {
    var t = await Backend.rows('contest_teams', 'id,name,contest_id', eq: {'contest_id': ev.id}, limit: 200);
    while (t.error != null) {
      if (!context.mounted) return;
      final again = await gDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Lecture impossible'),
          content: const Text('La liste des équipes de ce concours ne peut pas être lue pour le moment.'),
          actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Fermer')), FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Réessayer'))],
        ),
      );
      if (again != true) return;
      t = await Backend.rows('contest_teams', 'id,name,contest_id', eq: {'contest_id': ev.id}, limit: 200);
    }
    if (!context.mounted) return;
    if (t.rows.isEmpty) return gAlert(context, 'Aucune équipe', 'Aucune équipe n’est inscrite à ce concours.');
    final pick = await gDialog<Map<String, dynamic>>(
      context: context,
      builder: (c) => SimpleDialog(title: const Text('Équipe à écarter'), children: [for (final x in t.rows) SimpleDialogOption(onPressed: () => Navigator.pop(c, x), child: Text('${x['name']}'))]),
    );
    if (pick == null || !context.mounted) return;
    final why = await askText(context, title: 'Motif', body: 'Le capitaine est notifié du motif.', hint: 'Non-respect du règlement…', ok: 'Écarter', min: 5);
    if (why == null || !context.mounted) return;
    err = await _call(context, 'moderate_contest_team', {'p_team': pick['id'], 'p_hidden': true, 'p_reason': why}, 'Modération refusée');
  } else {
    err = await _call(context, 'set_contest_status', {'p_contest': ev.id, 'p_status': action}, 'Changement refusé');
  }
  if (err != null || !context.mounted) return;
  await reloadContests(context, ref);
  if (context.mounted) await gSaved(context, 'Modification enregistrée');
}
