import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../gen.dart' show gSaved, gToast;
import '../i18n.dart' show Text;
import 'auth.dart' show authProvider;
import 'backend.dart';
import 'diplomes_api.dart';
import 'lists.dart' show iutFiliereSearch;
import 'lots.dart' show copyText;
import 'profile_data.dart' show sizeLabel;
import 'qr.dart' show QrView;
import 'share.dart';
import 'tp_ui.dart';
import 'verification.dart' show levels;

/// « Mes diplômes » : dossiers de la personne connectée.
class DiplomasPage extends ConsumerStatefulWidget {
  const DiplomasPage({super.key});
  @override
  ConsumerState<DiplomasPage> createState() => _DiplomasPageState();
}

class _DiplomasPageState extends ConsumerState<DiplomasPage> {
  List<Map<String, dynamic>>? _rows;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final r = await DiplomaApi.list('diploma_mine');
    if (!mounted) return;
    setState(() {
      _rows = r.rows;
      _error = r.error;
    });
  }

  Future<void> _open(String id) async {
    await context.push('/diplomes/$id');
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final signed = ref.watch(authProvider.select((a) => a.current != null));
    return TpPage(title: 'Mes diplômes', subtitle: 'Passeport numérique', children: [
      TpCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Comment ça marche', style: tpSt(14.5, w: FontWeight.w800)),
          const SizedBox(height: 6),
          for (final (i, t) in const [
            'Obtenez votre diplôme auprès de l’organisme compétent (office d’examen, ministère, établissement…).',
            'Si vous le pouvez, faites-le authentifier par un service officiel : ce n’est pas obligatoire.',
            'Déposez ici le scan du document original et, si vous l’avez, la preuve d’authentification.',
            'L’administrateur Boutik-École contrôle les pièces. Rien n’est validé automatiquement.',
          ].indexed)
            Padding(padding: const EdgeInsets.only(bottom: 4), child: Text('${i + 1}. $t', style: tpSt(12.5, c: tpGrey, h: 1.45))),
          const SizedBox(height: 4),
          Text(diplomaDisclaimer, style: tpSt(12, c: tpGrey, h: 1.45)),
        ]),
      ),
      if (!signed)
        const TpEmpty(title: 'Connexion requise', text: 'Connectez-vous pour gérer vos diplômes.', icon: Icons.lock_outline)
      else ...[
        TpButton('Ajouter un diplôme', () => _open('nouveau'), icon: Icons.add_rounded),
        tpSection('Mes dossiers'),
        if (_error != null)
          TpEmpty(title: 'Lecture impossible', text: _error!, icon: Icons.cloud_off_rounded, action: 'Réessayer', onAction: _load)
        else if (_rows == null)
          const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()))
        else if (_rows!.isEmpty)
          const TpEmpty(title: 'Aucun diplôme déposé', text: 'Vos dossiers et leur suivi apparaîtront ici.', icon: Icons.school_outlined)
        else
          for (final d in _rows!)
            TpCard(
              onTap: () => _open('${d['id']}'),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${d['title']}', style: tpSt(14.5, w: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text([diplomaKinds[d['kind']] ?? '', '${d['awarding_body'] ?? ''}'].where((s) => s.isNotEmpty).join(' · '), style: tpSt(12, c: tpGrey)),
                    const SizedBox(height: 8),
                    DiplomaChip('${d['status']}'),
                  ]),
                ),
                const Icon(Icons.chevron_right_rounded, color: tpGrey),
              ]),
            ),
      ],
    ]);
  }
}

/// Un dossier : saisie et dépôt tant qu'il est modifiable ; ensuite suivi, historique, preuve, partage par QR, contestation.
class DiplomaPage extends ConsumerStatefulWidget {
  const DiplomaPage({super.key, required this.id});
  final String id; // « nouveau » pour un dossier à créer
  @override
  ConsumerState<DiplomaPage> createState() => _DiplomaPageState();
}

class _DiplomaPageState extends ConsumerState<DiplomaPage> {
  static const _keys = ['title', 'field', 'holder_name', 'awarding_body', 'award_date', 'diploma_number', 'authenticating_body', 'authentication_reference', 'authentication_date', 'student_note', 'level', 'specialty', 'establishment', 'academic_year'];
  final _c = {for (final k in _keys) k: TextEditingController()};
  final _contest = TextEditingController();
  Map<String, dynamic>? _d;
  String _kind = 'diploma', _auth = 'not_authenticated';
  String? _id, _error;
  bool _loading = true, _busy = false;
  Set<String> _fields = {};

  @override
  void initState() {
    super.initState();
    _id = widget.id == 'nouveau' ? null : widget.id;
    _load();
  }

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    _contest.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (_id == null) return setState(() => _loading = false);
    final r = await DiplomaApi.list('diploma_mine');
    if (!mounted) return;
    final found = r.rows?.where((x) => '${x['id']}' == _id).firstOrNull;
    setState(() {
      _loading = false;
      _error = r.error ?? (found == null ? 'Dossier introuvable.' : null);
      _d = found;
      if (found != null) {
        _kind = '${found['kind']}';
        _auth = '${found['authentication_status'] ?? 'not_authenticated'}';
        for (final k in _keys) {
          _c[k]!.text = '${found[k] ?? ''}';
        }
        _fields = {for (final f in found['share_fields'] as List? ?? const []) '$f'};
      }
    });
  }

  String get _status => '${_d?['status'] ?? 'draft'}';
  bool get _editable => _status == 'draft' || _status == 'needs_info';
  List<Map<String, dynamic>> _list(String k) => [for (final x in _d?[k] as List? ?? const []) Map<String, dynamic>.from(x as Map)];

  Future<bool> _run(Future<String?> Function() action, {String? done}) async {
    if (_busy) return false;
    setState(() => _busy = true);
    final err = await action();
    if (!mounted) return false;
    if (err == null) await _load();
    if (!mounted) return false;
    setState(() => _busy = false);
    if (err != null) {
      gToast(context, err);
    } else if (done == 'Brouillon enregistré.' || done == 'Dossier envoyé.') {
      await gSaved(context, done!);
    } else if (done != null) {
      gToast(context, done);
    }
    return err == null;
  }

  Future<String?> _saveCall() async {
    final r = await Backend.rpc('diploma_save', {'p_id': _id, 'p': {'kind': _kind, 'authentication_status': _auth, for (final k in _keys) k: _c[k]!.text.trim()}});
    if (r.error == null) _id ??= '${r.data}';
    return r.error;
  }

  Future<void> _addDocument(String role) async {
    final file = await tpPickFile(context, images: true, pdf: true, maxMb: 15);
    if (file == null || !mounted) return;
    final ok = await showDialog<bool>(context: context, builder: (c) => _PreviewDialog(role: role, file: file));
    if (ok != true || !mounted) return;
    await _run(() async {
      // le dossier doit exister avant le dépôt (le serveur contrôle l'emplacement)
      final saved = await _saveCall();
      if (saved != null) return saved;
      final uid = Backend.userId;
      if (uid == null) return 'Connexion requise.';
      final path = '$uid/$_id/${DateTime.now().microsecondsSinceEpoch}-${file.safeName}';
      final up = await Backend.uploadFile(diplomaBucket, path, file.bytes, file.mime);
      if (up != null) return up;
      final r = await Backend.rpc('diploma_document_add', {'p_dossier': _id, 'p_role': role, 'p_path': path, 'p_file_name': file.name, 'p_sha256': fileSha256(file.bytes)});
      if (r.error != null) await Backend.removeFile(diplomaBucket, path);
      return r.error;
    }, done: 'Fichier enregistré.');
  }

  Future<void> _openDocument(Map<String, dynamic> doc) async {
    final url = await Backend.signedFileUrl(diplomaBucket, '${doc['path']}');
    if (!mounted) return;
    if (url == null) return gToast(context, 'Ce fichier ne peut pas être ouvert pour le moment.');
    await tpOpenUrl(context, url);
  }

  Future<void> _submit() async {
    if (!await _run(_saveCall)) return;
    if (!mounted) return;
    final yes = await tpConfirm(context, 'Envoyer le dossier ?', 'Après l’envoi, le dossier n’est plus modifiable, sauf si l’administrateur demande un complément. Les fichiers envoyés sont conservés pour le contrôle.', yes: 'Envoyer');
    if (!yes || !mounted) return;
    await _run(() async => (await Backend.rpc('diploma_submit', {'p_id': _id})).error, done: 'Dossier envoyé.');
  }

  Future<void> _deleteDraft() async {
    final yes = await tpConfirm(context, 'Supprimer ce brouillon ?', 'Le dossier jamais envoyé sera supprimé définitivement.');
    if (!yes || !mounted) return;
    final r = await Backend.rpc('diploma_delete_draft', {'p_id': _id});
    if (!mounted) return;
    if (r.error != null) return gToast(context, r.error!);
    context.canPop() ? context.pop() : context.go('/diplomes');
  }

  Future<void> _share(bool enabled) => _run(() async => (await Backend.rpc('diploma_share_set', {'p_id': _id, 'p_enabled': enabled, 'p_fields': _fields.toList()..sort()})).error,
      done: enabled ? 'Partage activé.' : 'Partage coupé.');

  @override
  Widget build(BuildContext context) {
    final signed = ref.watch(authProvider.select((a) => a.current != null));
    return TpPage(title: _id == null ? 'Ajouter un diplôme' : 'Dossier de diplôme', children: [
      if (!signed)
        const TpEmpty(title: 'Connexion requise', text: 'Connectez-vous pour gérer vos diplômes.', icon: Icons.lock_outline)
      else if (_loading)
        const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()))
      else if (_error != null)
        TpEmpty(title: 'Lecture impossible', text: _error!, icon: Icons.cloud_off_rounded, action: 'Réessayer', onAction: _load)
      else ...[
        if (_d != null) _statusCard(),
        if (_editable) ..._form() else ..._summary(),
        ..._documents(),
        if (_editable) ...[
          const SizedBox(height: 14),
          TpButton(_status == 'needs_info' ? 'Renvoyer le dossier' : 'Envoyer pour contrôle', _submit, busy: _busy, icon: Icons.send_rounded),
          const SizedBox(height: 8),
          TpButton('Enregistrer le brouillon', () => _run(_saveCall, done: 'Brouillon enregistré.'), dark: false, busy: _busy),
          if (_d != null && _d!['submitted_at'] == null) ...[const SizedBox(height: 8), TpButton('Supprimer le brouillon', _deleteDraft, danger: true)],
        ],
        if (_status == 'verified') ..._proof(),
        if (_status == 'verified' || _status == 'revoked') ..._sharing(),
        if (_status == 'rejected' || _status == 'revoked') ..._contestation(),
        if (_d != null) ..._history(),
      ],
    ]);
  }

  Widget _statusCard() => TpCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          DiplomaChip(_status),
          if ('${_d!['decision_reason'] ?? ''}'.isNotEmpty && _d!['decision_reason'] != null) ...[const SizedBox(height: 8), Text('Motif : ${_d!['decision_reason']}', style: tpSt(13, h: 1.45))],
          if (_status == 'verified') ...[const SizedBox(height: 8), Text('Validé le ${tpDate(_d!['verified_at'])}.', style: tpSt(13)), const SizedBox(height: 4), Text(diplomaDisclaimer, style: tpSt(12, c: tpGrey, h: 1.45))],
          if (_status == 'revoked') ...[const SizedBox(height: 8), Text('Révoqué le ${tpDate(_d!['revoked_at'])}.', style: tpSt(13, c: tpRed))],
        ]),
      );

  Widget _choix(String label, String cle, List<String> options, String vide, {bool obligatoire = false}) =>
      TpSelect(label, _c[cle]!.text.isEmpty ? vide : _c[cle]!.text, options, (v) => setState(() => _c[cle]!.text = v), required: obligatoire);

  List<Widget> _form() {
    final carte = _kind == 'student_card';
    return [
      TpChoice('Type de pièce', diplomaKinds, _kind, (v) => setState(() => _kind = v), required: true),
      TpField('Intitulé', _c['title']!, required: true, maxLength: 160),
      _choix('Niveau', 'level', levels, 'Choisir le niveau', obligatoire: carte || _kind == 'diploma'),
      _choix('Filière', 'field', iutFiliereSearch.values.toList(), 'Choisir ou saisir la filière'),
      TpField('Spécialité', _c['specialty']!, maxLength: 120),
      TpField('Établissement', _c['establishment']!, maxLength: 160),
      if (carte) TpField('Année académique (ex. 2025-2026)', _c['academic_year']!, required: true, maxLength: 20),
      tpSection('Ce qui est inscrit sur le document', hint: 'Recopiez-le tel quel.'),
      TpField('Nom inscrit sur le document', _c['holder_name']!, required: true, maxLength: 120),
      TpField('Organisme qui a délivré', _c['awarding_body']!, required: true, maxLength: 160),
      TpDateField('Date d’obtention', _c['award_date']!, required: !carte),
      TpField('Numéro du document', _c['diploma_number']!, maxLength: 80),
      tpSection('Authentification officielle (facultative)', hint: 'La démarche faite auprès de l’organisme compétent. Boutik-École ne délivre ni n’authentifie aucun document.'),
      TpChoice('Statut d’authentification', diplomaAuthStatuses, _auth, (v) => setState(() => _auth = v)),
      if (_auth != 'not_authenticated') ...[
        TpField('Organisme qui a authentifié', _c['authenticating_body']!, required: _auth == 'authenticated', maxLength: 160),
        TpField('Référence de l’authentification', _c['authentication_reference']!, maxLength: 80),
        TpDateField('Date de l’authentification', _c['authentication_date']!),
      ],
      TpField('Précisions pour le contrôle', _c['student_note']!, lines: 3, maxLength: 500),
    ];
  }

  List<Widget> _summary() => [
        TpCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${_d!['title']}', style: tpSt(15.5, w: FontWeight.w800)),
            const SizedBox(height: 10),
            diplomaLine('Type', diplomaKinds[_d!['kind']]),
            diplomaLine('Niveau', _d!['level']),
            diplomaLine('Filière', _d!['field']),
            diplomaLine('Spécialité', _d!['specialty']),
            diplomaLine('Établissement', _d!['establishment']),
            diplomaLine('Année académique', _d!['academic_year']),
            diplomaLine('Nom inscrit', _d!['holder_name']),
            diplomaLine('Délivré par', _d!['awarding_body']),
            diplomaLine('Date d’obtention', tpDate(_d!['award_date'])),
            diplomaLine('Numéro', _d!['diploma_number']),
            diplomaLine('Authentification officielle', diplomaAuthStatuses[_d!['authentication_status']]),
            diplomaLine('Authentifié par', _d!['authenticating_body']),
            diplomaLine('Référence d’authentification', _d!['authentication_reference']),
            diplomaLine('Date d’authentification', tpDate(_d!['authentication_date'])),
          ]),
        ),
      ];

  List<Widget> _documents() {
    final docs = _list('documents');
    return [
      tpSection('Documents', hint: 'PDF, JPG, PNG ou WebP, 15 Mo au maximum. Stockage privé : seuls vous et l’administrateur y avez accès.'),
      for (final role in diplomaRoles.keys) ...[
        for (final doc in docs.where((x) => x['role'] == role))
          TpCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(diplomaRoles[role]!, style: tpSt(12, c: tpGrey)),
              Text('${doc['file_name']}', style: tpSt(13.5, w: FontWeight.w700)),
              Text('Déposé le ${tpDate(doc['added_at'])}', style: tpSt(11.5, c: tpGrey)),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(child: TpButton('Consulter', () => _openDocument(doc), dark: false, compact: true)),
                if (_editable) ...[const SizedBox(width: 8), Expanded(child: TpButton('Retirer', () => _run(() async => (await Backend.rpc('diploma_document_remove', {'p_id': doc['id']})).error), danger: true, compact: true))],
              ]),
            ]),
          ),
        if (_editable && (role != 'authentication' || _auth != 'not_authenticated') && (role == 'complement' || !docs.any((x) => x['role'] == role)))
          Padding(padding: const EdgeInsets.only(bottom: 10), child: TpButton('Ajouter : ${diplomaRoles[role]!.toLowerCase()}', () => _addDocument(role), dark: false, busy: _busy, icon: Icons.upload_file_rounded)),
      ],
      if (!_editable && docs.isEmpty) tpNote('Aucun document.'),
    ];
  }

  List<Widget> _proof() {
    final p = _d!['proof'] is Map ? Map<String, dynamic>.from(_d!['proof'] as Map) : null;
    if (p == null) return const [];
    return [
      tpSection('Preuve cryptographique', hint: 'Une empreinte prouve que le contenu n’a pas changé ; elle ne prouve pas à elle seule l’authenticité.'),
      TpCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final l in diplomaProofLines(p)) Padding(padding: const EdgeInsets.only(bottom: 6), child: Text(l, style: tpSt(12.5, h: 1.45, c: l.contains('ALERTE') ? tpRed : tpInk))),
          SelectableText('${p['content_hash']}', style: tpSt(11, c: tpGrey)),
        ]),
      ),
    ];
  }

  List<Widget> _sharing() {
    final ref = '${_d!['public_ref'] ?? ''}';
    final on = _d!['share_enabled'] == true;
    return [
      tpSection('Partage et QR code', hint: 'Vous décidez ce qu’une entreprise voit. Les documents et le numéro ne sont jamais publiés.'),
      TpCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final e in diplomaShareFields.entries)
            tpCheck(
              e.value,
              _fields.contains(e.key),
              (v) => setState(() => v == true ? _fields.add(e.key) : _fields.remove(e.key)),
            ),
          tpNote('Sans le nom complet, seules vos initiales apparaissent. L’état (validé ou révoqué) et la preuve sont toujours affichés. Une information déjà vue peut avoir été copiée.'),
          TpButton(on ? 'Mettre à jour le partage' : 'Activer le partage', () => _share(true), busy: _busy),
          if (on) ...[const SizedBox(height: 8), TpButton('Couper le partage', () => _share(false), danger: true)],
        ]),
      ),
      if (on && ref.isNotEmpty)
        TpCard(
          child: Column(children: [
            QrView(data: diplomaPublicUrl(ref), size: 200),
            const SizedBox(height: 10),
            SelectableText(diplomaPublicUrl(ref), textAlign: TextAlign.center, style: tpSt(11.5, c: tpGrey)),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: TpButton('Copier le lien', () async {
                final ok = await copyText(diplomaPublicUrl(ref));
                if (mounted) gToast(context, ok ? 'Lien copié' : diplomaPublicUrl(ref));
              }, dark: false, compact: true)),
              const SizedBox(width: 8),
              Expanded(child: TpButton('Partager', () => shareText(context, 'Vérification Boutik-École : ${diplomaPublicUrl(ref)}'), compact: true)),
            ]),
            const SizedBox(height: 8),
            TpButton('Voir la page publique', () => context.push('/verifier/diplome/$ref'), dark: false, compact: true),
          ]),
        ),
    ];
  }

  List<Widget> _contestation() {
    final s = _d!['contest_status'];
    return [
      tpSection('Contestation'),
      if (s != null)
        TpCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(switch ('$s') { 'open' => 'Contestation en cours d’examen', 'accepted' => 'Contestation acceptée', _ => 'Contestation écartée' }, style: tpSt(13.5, w: FontWeight.w700)),
            const SizedBox(height: 6),
            diplomaLine('Votre message', _d!['contest_message']),
            diplomaLine('Réponse', _d!['contest_response']),
          ]),
        ),
      if (s != 'open') ...[
        TpField('Expliquez pourquoi vous contestez (20 caractères au moins)', _contest, lines: 3, maxLength: 1000),
        TpButton('Envoyer la contestation', () => _run(() async => (await Backend.rpc('diploma_contest', {'p_id': _id, 'p_message': _contest.text.trim()})).error, done: 'Contestation envoyée.'), dark: false, busy: _busy),
      ],
    ];
  }

  List<Widget> _history() => [
        tpSection('Historique'),
        if (_d!['history_intact'] == false) tpNote('ALERTE : l’historique de ce dossier a été altéré. Signalez-le au support.', c: tpRed),
        TpCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (final h in _list('history').reversed)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${diplomaActions[h['action']] ?? h['action']} · ${tpDate(h['at'])}', style: tpSt(13, w: FontWeight.w600)),
                  if ('${h['note'] ?? ''}'.isNotEmpty) Text(diplomaRoles[h['note']] ?? '${h['note']}'.split(', ').map((k) => diplomaShareFields[k] ?? k).join(', '), style: tpSt(12, c: tpGrey)),
                ]),
              ),
          ]),
        ),
      ];
}

/// Aperçu avant dépôt : image affichée, PDF décrit (nom et taille).
class _PreviewDialog extends StatelessWidget {
  const _PreviewDialog({required this.role, required this.file});
  final String role;
  final PickedFile file;
  @override
  Widget build(BuildContext context) => AlertDialog(
        backgroundColor: Colors.white,
        title: Text(diplomaRoles[role]!, style: tpSt(16, w: FontWeight.w700)),
        content: SizedBox(
          width: 320,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            if (file.mime.startsWith('image/'))
              ConstrainedBox(constraints: const BoxConstraints(maxHeight: 260), child: Image.memory(file.bytes, fit: BoxFit.contain, errorBuilder: (_, _, _) => const Icon(Icons.broken_image_outlined, size: 56, color: tpGrey)))
            else
              const Icon(Icons.picture_as_pdf_rounded, size: 56, color: tpViolet),
            const SizedBox(height: 10),
            Text(file.name, textAlign: TextAlign.center, style: tpSt(13, w: FontWeight.w600)),
            Text(sizeLabel(file.bytes.length), style: tpSt(12, c: tpGrey)),
            const SizedBox(height: 8),
            Text('Vérifiez que le document est complet et lisible.', textAlign: TextAlign.center, style: tpSt(12, c: tpGrey)),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text('Annuler', style: tpSt(14, w: FontWeight.w600, c: tpGrey))),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text('Déposer', style: tpSt(14, w: FontWeight.w700, c: tpViolet))),
        ],
      );
}
