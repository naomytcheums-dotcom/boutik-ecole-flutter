import 'package:flutter/material.dart' hide Text;

import '../gen.dart' show gToast;
import '../i18n.dart' show Text;
import 'diplomes_api.dart';
import 'tp_ui.dart';

/// Page PUBLIQUE ouverte par le QR code d'un diplôme (sans compte) : seulement ce que la personne titulaire a choisi de montrer, l'état et la preuve.
class DiplomaVerifyPage extends StatefulWidget {
  const DiplomaVerifyPage({super.key, required this.reference});
  final String reference;
  @override
  State<DiplomaVerifyPage> createState() => _DiplomaVerifyPageState();
}

class _DiplomaVerifyPageState extends State<DiplomaVerifyPage> {
  Map<String, dynamic>? _r;
  String? _error, _fileResult;
  bool _fileOk = false, _checking = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final r = await DiplomaApi.map('diploma_public_verify', {'p_ref': widget.reference});
    if (!mounted) return;
    setState(() {
      _r = r.data;
      _error = r.error;
    });
  }

  Future<void> _checkFile() async {
    final file = await tpPickFile(context, images: true, pdf: true, maxMb: 15);
    if (file == null || !mounted) return;
    setState(() => _checking = true);
    final r = await DiplomaApi.map('diploma_public_check_file', {'p_ref': widget.reference, 'p_sha256': fileSha256(file.bytes)});
    if (!mounted) return;
    setState(() {
      _checking = false;
      if (r.error != null) {
        gToast(context, r.error!);
      } else if (r.data?['limited'] == true) {
        _fileOk = false;
        _fileResult = 'Trop d’essais. Réessayez dans quelques minutes.';
      } else if (r.data?['matches'] == true) {
        _fileOk = true;
        _fileResult = 'Ce fichier est identique à : ${diplomaRoles[r.data?['role']] ?? 'un document du dossier'}.';
      } else {
        _fileOk = false;
        _fileResult = 'Ce fichier ne correspond à aucun document du dossier (il a pu être modifié, recadré ou rescanné).';
      }
    });
  }

  @override
  Widget build(BuildContext context) => TpPage(title: 'Vérification d’un diplôme', menu: false, children: _content());

  List<Widget> _content() {
    if (_error != null) return [TpEmpty(title: 'Vérification impossible', text: _error!, icon: Icons.cloud_off_rounded, action: 'Réessayer', onAction: _load)];
    final r = _r;
    if (r == null) return const [Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()))];
    if (r['limited'] == true) return const [TpEmpty(title: 'Trop de tentatives', text: 'Réessayez dans quelques minutes.', icon: Icons.hourglass_bottom_rounded)];
    if (r['found'] != true) return const [TpEmpty(title: 'Aucun diplôme consultable', text: 'Ce lien est inconnu, ou la personne titulaire a coupé le partage.', icon: Icons.search_off_rounded)];
    final status = '${r['status']}';
    final proof = r['proof'] is Map ? Map<String, dynamic>.from(r['proof'] as Map) : const <String, dynamic>{};
    final altered = status == 'verified' && (proof['integrity'] != 'intact' || proof['signature'] == 'invalid');
    return [
      TpCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          DiplomaChip(
            altered ? 'rejected' : (status == 'under_review' ? 'on_hold' : status),
            label: altered ? 'ALERTE : preuve altérée' : switch (status) { 'verified' => 'Validé par Boutik-École', 'revoked' => 'Validation révoquée', _ => 'En cours de réexamen' },
          ),
          const SizedBox(height: 12),
          Text('${r['title'] ?? diplomaKinds[r['kind']] ?? 'Diplôme'}', style: tpSt(17, w: FontWeight.w800)),
          const SizedBox(height: 10),
          diplomaLine(r.containsKey('holder_name') ? 'Titulaire' : 'Titulaire (initiales)', r['holder_name'] ?? r['holder_initials']),
          diplomaLine('Niveau', r['level']),
          diplomaLine('Filière', r['field']),
          diplomaLine('Spécialité', r['specialty']),
          diplomaLine('Authentification officielle', r['authentication_status'] == 'authenticated' ? null : (r['authentication_status'] == null ? null : 'Non fournie : seules les pièces ont été contrôlées')),
          diplomaLine('Délivré par', r['awarding_body']),
          diplomaLine('Date d’obtention', tpDate(r['award_date'])),
          diplomaLine('Authentification officielle déclarée et contrôlée', r['authenticating_body']),
          diplomaLine('Date d’authentification', tpDate(r['authentication_date'])),
          diplomaLine('Validé sur Boutik-École le', tpDate(r['validated_at'])),
          diplomaLine('Révoqué le', tpDate(r['revoked_at'])),
          diplomaLine('Référence', r['ref']),
        ]),
      ),
      TpCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Preuve', style: tpSt(14, w: FontWeight.w800)),
          const SizedBox(height: 6),
          for (final l in diplomaProofLines(proof)) Padding(padding: const EdgeInsets.only(bottom: 4), child: Text(l, style: tpSt(12.5, h: 1.45, c: l.contains('ALERTE') ? tpRed : tpInk))),
          SelectableText('${proof['content_hash'] ?? ''}', style: tpSt(11, c: tpGrey)),
        ]),
      ),
      tpNote(diplomaDisclaimer),
      if (status != 'under_review') ...[
        tpSection('Vous avez reçu un fichier ?', hint: 'Comparez-le : son empreinte est calculée sur votre appareil, le fichier n’est pas envoyé.'),
        TpButton('Comparer un fichier', _checkFile, dark: false, busy: _checking, icon: Icons.fact_check_outlined),
        if (_fileResult != null) tpNote(_fileResult!, c: _fileOk ? const Color(0xFF1F7A4D) : tpRed),
      ],
    ];
  }
}
