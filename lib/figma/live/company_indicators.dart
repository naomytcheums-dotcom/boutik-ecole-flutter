import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'backend.dart';

/// Indicateurs réels d'une organisation (F-030) : stages pourvus, emplois pourvus, missions confiées, collaborations.
/// Tout vient de la fonction serveur company_indicators (chiffres agrégés, aucune identité) ; jamais de valeur d'exemple.

/// [ownerId] vide : l'organisation de la personne connectée.
final companyIndicatorsProvider = FutureProvider.autoDispose.family<Map<String, dynamic>?, String>((ref, ownerId) async {
  final r = await Backend.rpc('company_indicators', {if (ownerId.isNotEmpty) 'p_owner': ownerId});
  if (r.error != null) throw StateError(r.error!);
  return r.data is Map ? Map<String, dynamic>.from(r.data as Map) : null;
}, retry: (_, _) => null);

/// Étiquettes et valeurs à afficher ; une rubrique absente de la réponse n'est pas affichée.
List<(String label, int value)> companyIndicatorStats(Map<String, dynamic> d) {
  int? n(String k) => (d[k] as num?)?.toInt();
  return [
    if (n('stages_filled') != null) ('Stages pourvus', n('stages_filled')!),
    if (n('jobs_filled') != null) ('Emplois pourvus', n('jobs_filled')!),
    if (n('missions_given') != null) ('Missions confiées', n('missions_given')!),
    if (n('missions_done') != null) ('Missions terminées', n('missions_done')!),
    if (n('collaborations') != null) ('Collaborations', n('collaborations')!),
  ];
}
