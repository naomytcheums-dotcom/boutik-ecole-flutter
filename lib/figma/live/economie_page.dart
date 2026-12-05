import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import '../i18n.dart' show I18n, Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../gdata.dart';
import '../gen.dart' show GToggle, gToast;
import 'device_prefs.dart';
import 'tp_ui.dart';

/// État honnête d'un réglage d'économie de données : ce que l'application fait réellement maintenant.
enum EcoState { active, inactive, waiting, noEffect, unavailable }

/// Un des cinq réglages de l'écran « Économie de données » : ce qu'il fait, et son effet réel à cet instant (jamais présumé).
class EcoModel {
  const EcoModel({required this.key, required this.title, required this.what, required this.state, required this.detail, this.scope = ''});

  /// Clé du réglage mémorisé sur l'appareil (null : indicateur sans interrupteur).
  final String? key;
  final String title, what, detail, scope;
  final EcoState state;

  String get stateLabel => switch (state) {
        EcoState.active => 'Actif',
        EcoState.inactive => 'Désactivé',
        EcoState.waiting => 'Actif, en attente du réseau mobile',
        EcoState.noEffect => 'Sans effet pour le moment',
        EcoState.unavailable => 'Non disponible',
      };
}

/// Les cinq réglages et l'effet réel de chacun. [cellular] : l'appareil est sur données mobiles ; [networkKnown] : le type de réseau est détectable.
/// Les réglages dépendent du réseau : sur Wi-Fi (ou si le réseau n'est pas détectable) ils ne bloquent rien, et l'écran le dit.
List<EcoModel> ecoModels(Map<String, bool> p, {required bool cellular, required bool networkKnown}) {
  final saver = p['data_saver'] ?? true, low = p['low_images'] ?? true, wifiVideo = p['wifi_video'] ?? true, wifiSync = p['wifi_sync'] ?? true, never = p['sync_never'] ?? false;
  const unknownNet = 'Le type de réseau (Wi-Fi ou données mobiles) n’est pas détectable sur ce navigateur ou cet appareil : cette condition ne peut pas être vérifiée.';
  return [
    EcoModel(
      key: 'data_saver',
      title: 'Mode économie de données',
      what: 'Les vidéos ne démarrent plus toutes seules (vous les lancez à la main). C’est le réglage principal des images réduites.',
      scope: 'Mémorisé sur cet appareil, pas sur votre compte.',
      state: saver ? EcoState.active : EcoState.inactive,
      detail: saver ? 'Lecture automatique des vidéos coupée.' : 'Retour au fonctionnement normal (sauf si « Wi-Fi uniquement » ci-dessous bloque la lecture sur données mobiles).',
    ),
    EcoModel(
      key: 'low_images',
      title: 'Images basse qualité sur réseau mobile',
      what: 'Les photos distantes sont décodées en 480 px au plus, uniquement sur données mobiles et quand le mode économie est actif. En Wi-Fi : qualité normale.',
      scope: 'Agit sur les photos chargées depuis internet par l’application.',
      state: !saver
          ? EcoState.noEffect
          : !low
              ? EcoState.inactive
              : (!networkKnown || !cellular)
                  ? EcoState.waiting
                  : EcoState.active,
      detail: !saver
          ? 'Sans effet : le mode économie est désactivé.'
          : !low
              ? 'Les photos gardent leur qualité normale, même sur données mobiles.'
              : !networkKnown
                  ? unknownNet
                  : cellular
                      ? 'Données mobiles détectées : photos réduites à 480 px.'
                      : 'Wi-Fi détecté : photos en qualité normale. La réduction s’applique dès que vous passez sur données mobiles.',
    ),
    EcoModel(
      key: 'wifi_video',
      title: 'Téléchargement des vidéos',
      what: '« Wi-Fi uniquement » refuse le téléchargement d’une vidéo sur données mobiles (message « Connectez-vous en Wi-Fi pour télécharger ») et bloque aussi son démarrage automatique. Désactivé : Wi-Fi et données mobiles.',
      state: wifiVideo ? ((!networkKnown || !cellular) ? EcoState.waiting : EcoState.active) : EcoState.inactive,
      detail: !wifiVideo
          ? 'Téléchargement autorisé en Wi-Fi comme sur données mobiles.'
          : !networkKnown
              ? unknownNet
              : cellular
                  ? 'Données mobiles détectées : téléchargement des vidéos refusé.'
                  : 'Wi-Fi détecté : téléchargement autorisé. Il sera refusé dès que vous serez sur données mobiles.',
    ),
    EcoModel(
      key: 'wifi_sync',
      title: 'Synchronisation en arrière-plan',
      what: 'Concerne l’actualisation automatique des compteurs (notifications, messages non lus), toutes les 25 secondes. « Wi-Fi uniquement » la suspend sur données mobiles ; la connexion est revérifiée à chaque actualisation.',
      state: never
          ? EcoState.noEffect
          : wifiSync
              ? ((!networkKnown || !cellular) ? EcoState.waiting : EcoState.active)
              : EcoState.inactive,
      detail: never
          ? 'Sans effet : « Ne jamais synchroniser » est activé et prime.'
          : !wifiSync
              ? 'Actualisation automatique en Wi-Fi comme sur données mobiles.'
              : !networkKnown
                  ? unknownNet
                  : cellular
                      ? 'Données mobiles détectées : actualisation automatique suspendue.'
                      : 'Wi-Fi détecté : actualisation automatique en cours. Elle sera suspendue sur données mobiles.',
    ),
    EcoModel(
      key: 'sync_never',
      title: 'Ne jamais synchroniser',
      what: 'Plus aucune actualisation automatique des compteurs, quel que soit le réseau : actualisez à la main en rouvrant la page.',
      state: never ? EcoState.active : EcoState.inactive,
      detail: never ? 'Aucune actualisation automatique.' : 'Actualisation automatique selon le réglage précédent.',
    ),
  ];
}

Color _stateColor(EcoState s) => switch (s) {
      EcoState.active => tpGreen,
      EcoState.waiting => const Color(0xFF9A6200),
      EcoState.noEffect || EcoState.unavailable => tpGrey,
      EcoState.inactive => tpGrey,
    };

/// Texte que l'on peut sélectionner et copier (traduit comme les autres textes de l'application).
Widget ecoSelectable(String s, TextStyle style, {TextAlign? align}) => SelectableText(I18n.tr(s), style: style, textAlign: align);

/// Écran 184 en service réel : les cinq réglages avec leur effet réel, textes sélectionnables, flèche retour présente dès l'ouverture.
class EconomieDonneesLive extends ConsumerStatefulWidget {
  const EconomieDonneesLive({super.key});
  @override
  ConsumerState<EconomieDonneesLive> createState() => _EconomieDonneesLiveState();
}

class _EconomieDonneesLiveState extends ConsumerState<EconomieDonneesLive> {
  @override
  void initState() {
    super.initState();
    GData.refreshNetwork().then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final prefs = ref.watch(dataPrefsProvider);
    final models = ecoModels(prefs, cellular: GData.cellular, networkKnown: GData.networkTypeKnown);
    return TpPage(
      title: 'Économie de données',
      actions: [
        TpRound(
          icon: Icons.copy_rounded,
          label: 'Copier le détail des réglages',
          onTap: () {
            final text = [for (final m in models) '${I18n.tr(m.title)} : ${I18n.tr(m.stateLabel)}\n${I18n.tr(m.what)}\n${I18n.tr(m.detail)}'].join('\n\n');
            Clipboard.setData(ClipboardData(text: text));
            gToast(context, 'Détail des réglages copié.');
          },
        ),
      ],
      children: [
        ecoSelectable('Ces cinq réglages sont enregistrés sur cet appareil et agissent réellement ; chacun indique ci-dessous ce qu’il fait maintenant.', tpSt(13, c: tpGrey, h: 1.5)),
        const SizedBox(height: 12),
        for (final m in models) _ModelCard(model: m, value: prefs[m.key] ?? false, onChanged: (v) => ref.read(dataPrefsProvider.notifier).set(m.key!, v)),
        const SizedBox(height: 4),
        TpCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: ecoSelectable('Consommation de données', tpSt(14, w: FontWeight.w700))),
              _StateChip(EcoState.unavailable.name, 'Non disponible', _stateColor(EcoState.unavailable)),
            ]),
            const SizedBox(height: 6),
            ecoSelectable('La consommation de données n’est pas mesurée par l’application : aucun chiffre n’est affiché plutôt qu’un chiffre inventé.', tpSt(12.5, c: tpGrey, h: 1.5)),
          ]),
        ),
      ],
    );
  }
}

class _StateChip extends StatelessWidget {
  const _StateChip(this.id, this.label, this.color);
  final String id, label;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
        key: ValueKey('eco-etat-$id'),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: color.withValues(alpha: .12), borderRadius: BorderRadius.circular(12)),
        child: Text(label, style: tpSt(11, w: FontWeight.w700, c: color)),
      );
}

class _ModelCard extends StatelessWidget {
  const _ModelCard({required this.model, required this.value, required this.onChanged});
  final EcoModel model;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final color = _stateColor(model.state);
    return TpCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: ecoSelectable(model.title, tpSt(14, w: FontWeight.w700))),
          const SizedBox(width: 10),
          SizedBox(
            width: 42,
            height: 24,
            child: GToggle(on: value, onColor: tpInk, offColor: const Color(0xFFDAD8DF), knob: 18, onChanged: onChanged),
          ),
        ]),
        const SizedBox(height: 6),
        Align(alignment: Alignment.centerLeft, child: _StateChip(model.key ?? '', model.stateLabel, color)),
        const SizedBox(height: 8),
        ecoSelectable(model.what, tpSt(12.5, c: tpGrey, h: 1.5)),
        const SizedBox(height: 6),
        ecoSelectable(model.detail, tpSt(12.5, w: FontWeight.w600, h: 1.5)),
        if (model.scope.isNotEmpty) ...[const SizedBox(height: 6), ecoSelectable(model.scope, tpSt(11.5, c: tpGrey, h: 1.4))],
      ]),
    );
  }
}
