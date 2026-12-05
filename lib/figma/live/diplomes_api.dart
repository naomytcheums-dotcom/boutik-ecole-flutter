import 'package:crypto/crypto.dart' show sha256;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' hide Text;

import '../i18n.dart' show Text;
import 'backend.dart';
import 'share.dart' show siteUrl;
import 'tp_ui.dart';

/// Passeport de diplômes (F-037) : libellés, appels au serveur et petits composants communs aux trois écrans (titulaire, contrôle, vérification publique).
/// Trois choses sont toujours présentées séparément : le diplôme délivré par l'organisme, son authentification officielle (déclarée et pièce à l'appui),
/// et la vérification faite par Boutik-École.
const diplomaBucket = 'diplomas-private';

const diplomaKinds = {'diploma': 'Diplôme', 'student_card': 'Carte étudiante', 'attestation': 'Attestation', 'certification': 'Certification', 'qualification': 'Qualification'};

const diplomaStatuses = {
  'draft': 'Brouillon',
  'submitted': 'Envoyé, en attente',
  'in_review': 'En cours d’examen',
  'needs_info': 'Complément demandé',
  'on_hold': 'En attente',
  'verified': 'Validé par Boutik-École',
  'rejected': 'Refusé',
  'revoked': 'Validation révoquée',
};

/// Déclaration de la personne titulaire : l'authentification officielle reste facultative au dépôt.
const diplomaAuthStatuses = {'not_authenticated': 'Non authentifié', 'pending': 'Démarche en cours', 'authenticated': 'Authentifié officiellement'};

const diplomaRoles = {'diploma': 'Scan du diplôme original', 'authentication': 'Preuve officielle d’authentification', 'complement': 'Justificatif complémentaire'};

/// Informations que la personne titulaire peut choisir de montrer sur la page publique.
const diplomaShareFields = {
  'name': 'Nom complet',
  'title': 'Intitulé',
  'field': 'Spécialité',
  'awarding_body': 'Organisme qui a délivré',
  'award_date': 'Date d’obtention',
  'authentication': 'Organisme et date d’authentification',
};

const diplomaActions = {
  'created': 'Dossier créé',
  'document_added': 'Document ajouté',
  'document_removed': 'Document retiré',
  'submitted': 'Dossier envoyé',
  'review_started': 'Examen commencé',
  'needs_info': 'Complément demandé',
  'on_hold': 'Mis en attente',
  'verified': 'Validé par Boutik-École',
  'rejected': 'Refusé',
  'revoked': 'Validation révoquée',
  'observation': 'Observation interne',
  'share_enabled': 'Partage activé',
  'share_disabled': 'Partage désactivé',
  'contested': 'Contestation envoyée',
  'contest_accepted': 'Contestation acceptée',
  'contest_dismissed': 'Contestation écartée',
};

const diplomaDisclaimer = 'La validation Boutik-École n’est ni la délivrance du diplôme ni son authentification officielle : elle indique que les pièces déposées ont été contrôlées par l’administrateur de la plateforme.';

String diplomaPublicUrl(String ref) => '$siteUrl/#/verifier/diplome/$ref';

/// Empreinte SHA-256 calculée sur l'appareil.
String fileSha256(Uint8List bytes) => sha256.convert(bytes).toString();

Color diplomaStatusColor(String s) => switch (s) { 'verified' => const Color(0xFF1F7A4D), 'rejected' || 'revoked' => tpRed, 'needs_info' || 'on_hold' => const Color(0xFF9A6400), _ => tpViolet };

class DiplomaChip extends StatelessWidget {
  const DiplomaChip(this.status, {super.key, this.label});
  final String status;
  final String? label;
  @override
  Widget build(BuildContext context) {
    final c = diplomaStatusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: c.withValues(alpha: .1), borderRadius: BorderRadius.circular(100)),
      child: Text(label ?? diplomaStatuses[status] ?? status, style: tpSt(11.5, w: FontWeight.w700, c: c)),
    );
  }
}

/// Case à cocher sur une carte au fond translucide (son propre Material, sinon l'effet de toucher est masqué).
Widget tpCheck(String label, bool value, ValueChanged<bool?> onChanged) => Material(
      type: MaterialType.transparency,
      child: CheckboxListTile(contentPadding: EdgeInsets.zero, dense: true, controlAffinity: ListTileControlAffinity.leading, title: Text(label, style: tpSt(13, h: 1.35)), value: value, onChanged: onChanged),
    );

Widget diplomaLine(String label, Object? value) {
  final v = '${value ?? ''}';
  if (v.isEmpty || v == 'null') return const SizedBox.shrink();
  return Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: tpSt(11.5, c: tpGrey)),
      Text(v, style: tpSt(13.5, w: FontWeight.w600, h: 1.35)),
    ]),
  );
}

/// État de la preuve cryptographique, formulé sans en dire plus qu'elle ne prouve.
List<String> diplomaProofLines(Map<String, dynamic> proof) {
  final anchor = proof['anchor'] is Map ? Map<String, dynamic>.from(proof['anchor'] as Map) : const <String, dynamic>{};
  return [
    proof['integrity'] == 'intact' ? 'Intégrité : le contenu correspond à l’empreinte scellée à la validation.' : 'Intégrité : ALERTE, le contenu ne correspond plus à l’empreinte scellée.',
    switch ('${proof['signature']}') {
      'valid' => 'Signature serveur : valide.',
      'invalid' => 'Signature serveur : ALERTE, invalide.',
      'key_unavailable' => 'Signature serveur : clé indisponible.',
      _ => 'Signature serveur : non configurée sur ce serveur.',
    },
    switch ('${anchor['status']}') {
      'confirmed' => anchor['path_ok'] == false ? 'Blockchain : ALERTE, le chemin ne mène pas à la racine inscrite.' : 'Blockchain Bitcoin : empreinte inscrite au bloc ${anchor['bitcoin_height']} (${tpDate(anchor['bitcoin_time'])}).',
      'submitted' => 'Blockchain Bitcoin : envoi effectué, confirmation en attente.',
      'pending_submit' => 'Blockchain Bitcoin : envoi en préparation.',
      _ => 'Blockchain : empreinte pas encore inscrite.',
    },
  ];
}

class DiplomaApi {
  static Future<({List<Map<String, dynamic>>? rows, String? error})> list(String fn, [Map<String, dynamic> params = const {}]) async {
    final r = await Backend.rpc(fn, params);
    if (r.error != null) return (rows: null, error: r.error);
    final d = r.data;
    return (rows: [if (d is List) for (final x in d) Map<String, dynamic>.from(x as Map)], error: null);
  }

  static Future<({Map<String, dynamic>? data, String? error})> map(String fn, Map<String, dynamic> params) async {
    final r = await Backend.rpc(fn, params);
    if (r.error != null) return (data: null, error: r.error);
    final d = r.data;
    return d is Map ? (data: Map<String, dynamic>.from(d), error: null) : (data: null, error: 'Réponse inattendue du serveur.');
  }
}
