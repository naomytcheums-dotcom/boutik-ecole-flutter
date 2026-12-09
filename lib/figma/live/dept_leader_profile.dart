import 'package:flutter/material.dart' hide Text;
import '../i18n.dart' show Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'auth.dart';
import 'dept_space.dart' show DeptCall, DeptData, deptMap;
import 'tp_ui.dart';

/// Profil du chef de département : sa personne, sa fonction et son département. Ce n'est pas un profil étudiant
/// (pas de compétences, de portfolio ni de CV) : la page publique du département et l'espace de gestion sont deux entrées distinctes.
class DeptLeaderProfileScreen extends ConsumerWidget {
  const DeptLeaderProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(authProvider.select((a) => a.current));
    return TpPage(title: 'Mon profil', subtitle: 'Chef de département', children: [
      TpCard(
        child: Row(children: [
          CircleAvatar(radius: 28, backgroundColor: tpViolet.withValues(alpha: .12), child: Text((me?.name ?? '?').isEmpty ? '?' : me!.name.characters.first.toUpperCase(), style: tpSt(22, w: FontWeight.w800, c: tpViolet))),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(me?.name ?? '', style: tpSt(17, w: FontWeight.w800)),
            Text('Responsable institutionnel', style: tpSt(12.5, c: tpGrey)),
          ])),
        ]),
      ),
      tpSection('Ma fonction'),
      DeptData(const DeptCall('my_department'), (d) {
        final m = deptMap(d);
        if (m['attached'] != true) return tpNote('Votre compte n’est pas encore rattaché à un département : l’administrateur doit le faire. Voir « Mon département ».');
        return TpCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${m['department'] ?? ''}', style: tpSt(16, w: FontWeight.w800)),
            if ('${m['institution'] ?? ''}'.isNotEmpty) Text('${m['institution']}', style: tpSt(13, c: tpGrey)),
          ]),
        );
      }),
      tpSection('Aller à'),
      TpCard(onTap: () => context.push('/departement'), child: Row(children: [const Icon(Icons.dashboard_outlined, color: tpViolet), const SizedBox(width: 12), Expanded(child: Text('Espace de gestion du département', style: tpSt(14.5, w: FontWeight.w700))), const Icon(Icons.chevron_right_rounded)])),
      TpCard(onTap: () => context.push('/universites'), child: Row(children: [const Icon(Icons.account_balance_outlined, color: tpViolet), const SizedBox(width: 12), Expanded(child: Text('Universités sur Boutik-École', style: tpSt(14.5, w: FontWeight.w700))), const Icon(Icons.chevron_right_rounded)])),
      tpNote('Vos informations personnelles se modifient dans les paramètres du compte. La page publique du département montre le département, pas votre profil personnel.'),
    ]);
  }
}
