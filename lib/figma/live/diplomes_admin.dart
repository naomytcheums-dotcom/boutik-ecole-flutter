import 'dart:typed_data';

import 'package:flutter/material.dart' hide Text;
import 'package:go_router/go_router.dart';

import '../gen.dart' show gToast;
import '../i18n.dart' show Text;
import 'backend.dart';
import 'diplomes_api.dart';
import 'tp_ui.dart';

/// File de contrôle des diplômes (administrateur Boutik-École).
class AdminDiplomasPage extends StatefulWidget {
  const AdminDiplomasPage({super.key});
  @override
  State<AdminDiplomasPage> createState() => _AdminDiplomasPageState();
}

class _AdminDiplomasPageState extends State<AdminDiplomasPage> {
  static const _filters = {'open': 'À traiter', 'waiting': 'Compléments', 'verified': 'Validés', 'closed': 'Refusés et révoqués'};
  String _filter = 'open';
  // tri complémentaire de la file chargée : type, niveau, filière (vide : tous)
  String _type = '', _niveau = '', _filiere = '';
  List<Map<String, dynamic>>? _rows;
  Map<String, dynamic>? _anchor;
  String? _error;
  bool _anchoring = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final f = _filter;
    final r = await DiplomaApi.list('diploma_admin_queue', {'p_filter': f});
    final a = await DiplomaApi.map('diploma_anchor_status', const {});
    if (!mounted || f != _filter) return;
    setState(() {
      _rows = r.rows;
      _error = r.error;
      _anchor = a.data;
    });
  }

  Widget _tri(String label, String valeur, String tous, Set<String> presentes, void Function(String) poser) => TpSelect(
        label, valeur.isEmpty ? tous : valeur, [tous, ...presentes.where((s) => s.isNotEmpty).toList()..sort()], (v) => setState(() => poser(v == tous ? '' : v)), allowCustom: false);

  Future<void> _runAnchor() async {
    setState(() => _anchoring = true);
    final r = await Backend.invokeFunction('diploma-anchor', const {});
    if (!mounted) return;
    setState(() => _anchoring = false);
    gToast(context, r.error ?? 'Lots envoyés : ${r.data?['submitted'] ?? 0} · confirmés : ${r.data?['confirmed'] ?? 0} · en attente : ${r.data?['waiting'] ?? 0} · échecs : ${r.data?['failed'] ?? 0}');
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final batches = [for (final x in _anchor?['batches'] as List? ?? const []) Map<String, dynamic>.from(x as Map)];
    return TpPage(title: 'Contrôle des diplômes', menu: false, children: [
      TpChoice('Dossiers', _filters, _filter, (v) {
        setState(() {
          _filter = v;
          _rows = null;
        });
        _load();
      }, oneLine: true),
      if (_rows != null && _rows!.isNotEmpty) ...[
        _tri('Type', _type, 'Tous les types', {for (final d in _rows!) diplomaKinds[d['kind']] ?? ''}, (v) => _type = v),
        _tri('Niveau', _niveau, 'Tous les niveaux', {for (final d in _rows!) '${d['level'] ?? ''}'}, (v) => _niveau = v),
        _tri('Filière', _filiere, 'Toutes les filières', {for (final d in _rows!) '${d['field'] ?? ''}'}, (v) => _filiere = v),
      ],
      if (_error != null)
        TpEmpty(title: 'Lecture impossible', text: _error!, icon: Icons.cloud_off_rounded, action: 'Réessayer', onAction: _load)
      else if (_rows == null)
        const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()))
      else if (_rows!.isEmpty)
        const TpEmpty(title: 'Aucun dossier', text: 'Aucun dossier dans cette catégorie.', icon: Icons.inbox_outlined)
      else
        for (final d in _rows!.where((d) => (_type.isEmpty || diplomaKinds[d['kind']] == _type) && (_niveau.isEmpty || d['level'] == _niveau) && (_filiere.isEmpty || d['field'] == _filiere)))
          TpCard(
            onTap: () async {
              await context.push('/admin/diplomes/${d['id']}');
              if (mounted) _load();
            },
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${d['title']}', style: tpSt(14.5, w: FontWeight.w700)),
              Text('${d['holder_name']} · compte ${d['account_name']}', style: tpSt(12, c: tpGrey)),
              Text([diplomaKinds[d['kind']] ?? '', '${d['level'] ?? ''}', '${d['field'] ?? ''}', diplomaAuthStatuses[d['authentication_status']] ?? ''].where((s) => s.isNotEmpty).join(' · '), style: tpSt(12, c: tpGrey)),
              if (d['submitted_at'] != null) Text('Envoyé le ${tpDate(d['submitted_at'])}', style: tpSt(12, c: tpGrey)),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 6, children: [DiplomaChip('${d['status']}'), if (d['contest_status'] == 'open') const DiplomaChip('needs_info', label: 'Contestation ouverte')]),
            ]),
          ),
      if (_anchor != null) ...[
        tpSection('Inscription des preuves sur la blockchain', hint: 'Seule une racine d’empreintes, sans aucune donnée personnelle, est envoyée aux calendriers OpenTimestamps (Bitcoin).'),
        TpCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Preuves en attente d’envoi : ${_anchor!['waiting']}', style: tpSt(13, w: FontWeight.w600)),
            for (final b in batches.take(5))
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  '${tpDate(b['created_at'])} · ${b['leaves']} preuve(s) · ${switch ('${b['status']}') { 'confirmed' => 'inscrit au bloc ${b['bitcoin_height']}', 'submitted' => 'envoyé, confirmation en attente', _ => 'à envoyer' }}'
                  '${b['last_error'] != null ? ' · dernier échec : ${b['last_error']}' : ''}',
                  style: tpSt(12, c: tpGrey, h: 1.4),
                ),
              ),
            const SizedBox(height: 10),
            TpButton('Envoyer et vérifier maintenant', _runAnchor, busy: _anchoring, dark: false),
          ]),
        ),
      ],
    ]);
  }
}

/// Examen d'un dossier : documents côte à côte sur grand écran, intégrité recalculée sur le fichier réellement consulté, liste de contrôle et décision.
class AdminDiplomaPage extends StatefulWidget {
  const AdminDiplomaPage({super.key, required this.id});
  final String id;
  @override
  State<AdminDiplomaPage> createState() => _AdminDiplomaPageState();
}

class _AdminDiplomaPageState extends State<AdminDiplomaPage> {
  static const _checkLabels = {
    'readable': 'Les documents sont lisibles et complets',
    'identity': 'L’identité concorde (nom du document et compte)',
    'references': 'Numéro, dates et organismes concordent entre les pièces',
    'authentication': 'Les éléments d’authentification officielle ont été vérifiés',
  };
  final _reason = TextEditingController(), _note = TextEditingController();
  final Map<String, bool> _checks = {};
  final Map<String, String> _hashes = {}; // document → empreinte recalculée
  final Map<String, Uint8List> _bytes = {};
  Map<String, dynamic>? _d;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _reason.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final r = await DiplomaApi.map('diploma_admin_get', {'p_id': widget.id});
    if (!mounted) return;
    setState(() {
      _d = r.data;
      _error = r.error;
    });
  }

  List<Map<String, dynamic>> _list(String k) => [for (final x in _d?[k] as List? ?? const []) Map<String, dynamic>.from(x as Map)];

  Future<void> _call(String fn, Map<String, dynamic> params, String done) async {
    if (_busy) return;
    setState(() => _busy = true);
    final r = await Backend.rpc(fn, params);
    if (!mounted) return;
    if (r.error == null) {
      _reason.clear();
      _note.clear();
      _checks.clear();
      await _load();
    }
    if (!mounted) return;
    setState(() => _busy = false);
    gToast(context, r.error ?? done);
  }

  Future<void> _decide(String decision, String done) => _call('diploma_decide',
      {'p_id': widget.id, 'p_decision': decision, 'p_reason': _reason.text.trim(), 'p_internal_note': _note.text.trim(), 'p_checks': _checks, 'p_file_hashes': _hashes}, done);

  /// Télécharge le fichier privé, recalcule son empreinte et l'affiche (image) ou l'ouvre (PDF).
  Future<void> _consult(Map<String, dynamic> doc) async {
    final id = '${doc['id']}', path = '${doc['path']}';
    final bytes = await Backend.downloadFile(diplomaBucket, path);
    if (!mounted) return;
    if (bytes == null) return gToast(context, 'Ce fichier ne peut pas être lu pour le moment.');
    setState(() {
      _hashes[id] = fileSha256(bytes);
      _bytes[id] = bytes;
    });
    if ('${doc['mime']}' == 'application/pdf') {
      final url = await Backend.signedFileUrl(diplomaBucket, path);
      if (!mounted) return;
      if (url == null) return gToast(context, 'Ce fichier ne peut pas être ouvert pour le moment.');
      await tpOpenUrl(context, url);
    }
  }

  Widget _document(Map<String, dynamic> doc) {
    final id = '${doc['id']}';
    final computed = _hashes[id];
    return TpCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(diplomaRoles[doc['role']] ?? '', style: tpSt(12, c: tpGrey)),
        Text('${doc['file_name']}', style: tpSt(13.5, w: FontWeight.w700)),
        const SizedBox(height: 8),
        if (_bytes[id] != null && '${doc['mime']}'.startsWith('image/'))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: ConstrainedBox(constraints: const BoxConstraints(maxHeight: 420), child: InteractiveViewer(maxScale: 6, child: Image.memory(_bytes[id]!, fit: BoxFit.contain, errorBuilder: (_, _, _) => tpNote('Image illisible.', c: tpRed)))),
          ),
        if (computed != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(computed == doc['sha256'] ? 'Intégrité confirmée : fichier identique au dépôt.' : 'ALERTE : le fichier diffère de l’empreinte déclarée au dépôt.',
                style: tpSt(12, w: FontWeight.w600, c: computed == doc['sha256'] ? const Color(0xFF1F7A4D) : tpRed)),
          ),
        TpButton(computed == null ? 'Consulter et contrôler' : 'Consulter à nouveau', () => _consult(doc), dark: false, compact: true),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final d = _d;
    return TpPage(title: 'Examen du dossier', menu: false, children: [
      if (_error != null)
        TpEmpty(title: 'Lecture impossible', text: _error!, icon: Icons.cloud_off_rounded, action: 'Réessayer', onAction: _load)
      else if (d == null)
        const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()))
      else
        ..._content(d),
    ]);
  }

  List<Widget> _content(Map<String, dynamic> d) {
    final status = '${d['status']}';
    final docs = _list('documents');
    final duplicates = _list('duplicates');
    final proof = d['proof'] is Map ? Map<String, dynamic>.from(d['proof'] as Map) : null;
    final own = d['own_file'] == true;
    final pending = const {'submitted', 'in_review', 'on_hold'}.contains(status);
    return [
      TpCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          DiplomaChip(status),
          const SizedBox(height: 10),
          Text('${d['title']}', style: tpSt(16, w: FontWeight.w800)),
          const SizedBox(height: 10),
          diplomaLine('Compte', d['account_name']),
          diplomaLine('Nom inscrit sur le document', d['holder_name']),
          diplomaLine('Type', diplomaKinds[d['kind']]),
          diplomaLine('Niveau', d['level']),
          diplomaLine('Filière', d['field']),
          diplomaLine('Spécialité', d['specialty']),
          diplomaLine('Établissement', d['establishment']),
          diplomaLine('Année académique', d['academic_year']),
          diplomaLine('Authentification officielle', diplomaAuthStatuses[d['authentication_status']]),
          diplomaLine('Délivré par', d['awarding_body']),
          diplomaLine('Date d’obtention', tpDate(d['award_date'])),
          diplomaLine('Numéro', d['diploma_number']),
          diplomaLine('Authentifié par', d['authenticating_body']),
          diplomaLine('Référence d’authentification', d['authentication_reference']),
          diplomaLine('Date d’authentification', tpDate(d['authentication_date'])),
          diplomaLine('Précisions de la personne', d['student_note']),
          diplomaLine('Motif de la dernière décision', d['decision_reason']),
        ]),
      ),
      if (duplicates.isNotEmpty)
        TpCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Signaux de copie', style: tpSt(14, w: FontWeight.w800, c: tpRed)),
            for (final x in duplicates) Padding(padding: const EdgeInsets.only(top: 4), child: Text('${x['reason']} · compte ${x['account_name']} · ${diplomaStatuses[x['status']] ?? x['status']}', style: tpSt(12.5))),
          ]),
        ),
      tpSection('Documents', hint: d['authentication_status'] == 'authenticated' ? 'Comparez le document et la preuve d’authentification.' : 'Aucune authentification officielle annoncée : contrôlez le document lui-même.'),
      LayoutBuilder(builder: (ctx, c) {
        if (c.maxWidth < 600 || docs.length < 2) return Column(children: [for (final x in docs) SizedBox(width: double.infinity, child: _document(x))]);
        final w = (c.maxWidth - 12) / 2;
        return Wrap(spacing: 12, children: [for (final x in docs) SizedBox(width: w, child: _document(x))]);
      }),
      if (own) tpNote('Ce dossier est le vôtre : un autre administrateur doit le contrôler.', c: tpRed),
      if (pending && !own) ...[
        tpSection('Contrôle', hint: 'La validation exige tous les points affichés, la méthode utilisée et la consultation des documents.'),
        if (status == 'submitted') Padding(padding: const EdgeInsets.only(bottom: 10), child: TpButton('Prendre en charge', () => _decide('start', 'Dossier pris en charge.'), dark: false, busy: _busy)),
        TpCard(
          child: Column(children: [
            for (final e in {for (final c in _checkLabels.entries) if (c.key != 'authentication' || d['authentication_status'] == 'authenticated') c.key: c.value, if (duplicates.isNotEmpty) 'duplicates': 'Les signaux de copie ont été examinés et écartés'}.entries)
              tpCheck(
                e.value,
                _checks[e.key] ?? false,
                (v) => setState(() => _checks[e.key] = v == true),
              ),
          ]),
        ),
        TpField('Observations internes : comment l’authenticité a été vérifiée', _note, lines: 3, maxLength: 1000),
        TpField('Motif communiqué à la personne (refus, complément, attente)', _reason, lines: 2, maxLength: 500),
        TpButton('Valider', () => _decide('verify', 'Diplôme validé.'), busy: _busy, icon: Icons.verified_rounded),
        const SizedBox(height: 8),
        TpButton('Demander un complément', () => _decide('needs_info', 'Complément demandé.'), dark: false, busy: _busy),
        const SizedBox(height: 8),
        TpButton('Mettre en attente', () => _decide('hold', 'Dossier mis en attente.'), dark: false, busy: _busy),
        const SizedBox(height: 8),
        TpButton('Refuser', () => _decide('reject', 'Dossier refusé.'), danger: true, busy: _busy),
      ],
      if (status == 'verified') ...[
        tpSection('Révocation'),
        TpField('Motif de la révocation', _reason, lines: 2, maxLength: 500),
        TpButton('Révoquer la validation', () async {
          if (await tpConfirm(context, 'Révoquer cette validation ?', 'La page publique indiquera « révoqué » et la personne sera prévenue.', yes: 'Révoquer')) {
            await _call('diploma_revoke', {'p_id': widget.id, 'p_reason': _reason.text.trim()}, 'Validation révoquée.');
          }
        }, danger: true, busy: _busy),
      ],
      if (d['contest_status'] == 'open') ...[
        tpSection('Contestation'),
        TpCard(child: Text('${d['contest_message']}', style: tpSt(13, h: 1.45))),
        if (!own) ...[
          TpField('Réponse à la contestation', _note, lines: 3, maxLength: 1000),
          TpButton('Accepter et réexaminer', () => _call('diploma_contest_resolve', {'p_id': widget.id, 'p_accept': true, 'p_response': _note.text.trim()}, 'Dossier rouvert.'), busy: _busy),
          const SizedBox(height: 8),
          TpButton('Écarter la contestation', () => _call('diploma_contest_resolve', {'p_id': widget.id, 'p_accept': false, 'p_response': _note.text.trim()}, 'Réponse envoyée.'), dark: false, busy: _busy),
        ],
      ],
      if (proof != null) ...[
        tpSection('Preuve cryptographique'),
        TpCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (proof['invalidated_at'] != null) Text('Preuve invalidée le ${tpDate(proof['invalidated_at'])}.', style: tpSt(12.5, c: tpRed)),
            for (final l in diplomaProofLines(proof)) Padding(padding: const EdgeInsets.only(bottom: 4), child: Text(l, style: tpSt(12.5, c: l.contains('ALERTE') ? tpRed : tpInk, h: 1.4))),
            SelectableText('${proof['content_hash']}', style: tpSt(11, c: tpGrey)),
          ]),
        ),
      ],
      tpSection('Historique'),
      if (d['history_intact'] == false) tpNote('ALERTE : l’historique de ce dossier a été altéré.', c: tpRed),
      TpCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final h in _list('history').reversed)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${diplomaActions[h['action']] ?? h['action']} · ${tpDate(h['at'])}', style: tpSt(13, w: FontWeight.w600)),
                if ('${h['note'] ?? ''}'.isNotEmpty) Text(diplomaRoles[h['note']] ?? '${h['note']}', style: tpSt(12, c: tpGrey)),
              ]),
            ),
        ]),
      ),
    ];
  }
}
