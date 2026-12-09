import 'package:flutter/material.dart' hide Text;
import '../i18n.dart' show I18n, Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../gen.dart' show gToast;
import '../registry.dart' show gBuilders;
import 'decisions.dart' show cmsPagesProvider;
import 'guide_data.dart';
import 'support_screens.dart' show helpTopics, openHelpTarget, showHelpArticle;
import 'tp_ui.dart';

/// Guide d'utilisation (179) et aide (49) en service réel : pages « comment faire » par service, liens et vidéos publiés par l'administration,
/// recherche qui répond à chaque frappe dans les rubriques d'aide.

// ---------------------------------------------------------------------------------------------------------------- flèche retour

/// Flèche de retour des maquettes (chevron et trait), dessinée sans chargement : la flèche vectorielle de la maquette n'apparaît qu'après le
/// chargement de son fichier, alors que le rond en verre est déjà là. Posée par-dessus, au même endroit, elle est visible dès l'ouverture.
class BackArrowGlyph extends StatelessWidget {
  const BackArrowGlyph({super.key});
  @override
  Widget build(BuildContext context) => const IgnorePointer(child: CustomPaint(key: ValueKey('fleche-retour'), size: Size(40, 40), painter: _BackArrowPainter()));
}

class _BackArrowPainter extends CustomPainter {
  const _BackArrowPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0xFF111015)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(Path()..moveTo(20.02, 26.436)..lineTo(13.603, 20.02)..lineTo(20.02, 13.603), p);
    canvas.drawLine(const Offset(13.603, 20.02), const Offset(26.436, 20.02), p);
  }

  @override
  bool shouldRepaint(_BackArrowPainter old) => false;
}

// ---------------------------------------------------------------------------------------------------------------- recherche

class _Query extends Notifier<String> {
  @override
  String build() => '';
  void set(String v) => state = v;
}

/// Saisie de la recherche d'aide ou du guide (partagée entre le champ et la liste des résultats).
final helpQueryProvider = NotifierProvider.autoDispose<_Query, String>(_Query.new);

/// Entrées interrogées : sujets du guide, articles d'aide rédigés, questions (FAQ) publiées par l'administration.
List<HelpEntry> helpCorpus(List<Map<String, dynamic>>? cms) => [
      ...guideEntries(),
      for (final e in helpTopics.entries)
        (kind: 'article', title: e.value.title, body: '${e.value.intro} ${[for (final s in e.value.steps) '${s.$1} ${s.$2}'].join(' ')}', ref: e.key),
      for (final r in cms ?? const <Map<String, dynamic>>[])
        if ('${r['kind']}' == 'faq' && r['active'] == true) (kind: 'faq', title: '${r['title']}', body: '${r['body']}', ref: '${r['body']}'),
    ];

/// Résultats pour une saisie : jamais de résultat inventé, vide si la saisie est trop courte.
List<HelpHit> helpResults(List<Map<String, dynamic>>? cms, String q) => searchEntries(helpCorpus(cms), q);

void openHelpHit(BuildContext context, HelpHit h) {
  switch (h.kind) {
    case 'topic':
      openGuideTopic(context, h.ref);
    case 'article':
      showHelpArticle(context, h.ref);
    case 'faq':
      showDialog<void>(
        context: context,
        builder: (d) => AlertDialog(title: Text(h.title), content: SingleChildScrollView(child: SelectableText(I18n.tr(h.ref.isEmpty ? h.title : h.ref))), actions: [TextButton(onPressed: () => Navigator.of(d).pop(), child: Text('Fermer'))]),
      );
  }
}

IconData _kindIcon(String k) => switch (k) { 'topic' => Icons.route_outlined, 'faq' => Icons.help_outline, _ => Icons.menu_book_outlined };

/// Champ de recherche de l'aide et du guide : les résultats se mettent à jour à chaque frappe (le clavier mobile ne « valide » pas ce type de champ).
class HelpSearchField extends ConsumerWidget {
  const HelpSearchField({super.key, required this.hint, this.padLeft = 46});
  final String hint;
  final double padLeft;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Align(
        alignment: Alignment.center,
        child: Padding(
          padding: EdgeInsets.only(left: padLeft, right: 12),
          child: Semantics(
            label: hint,
            textField: true,
            child: TextField(
              key: const ValueKey('aide-recherche'),
              onChanged: ref.read(helpQueryProvider.notifier).set,
              onSubmitted: ref.read(helpQueryProvider.notifier).set,
              textInputAction: TextInputAction.search,
              maxLines: 1,
              cursorColor: const Color(0xFF6A4DFF),
              style: tpSt(13.5, w: FontWeight.w400),
              decoration: InputDecoration(isCollapsed: true, border: InputBorder.none, enabledBorder: InputBorder.none, focusedBorder: InputBorder.none, filled: false, hintText: I18n.tr(hint), hintStyle: tpSt(13.5, w: FontWeight.w400, c: tpGrey)),
            ),
          ),
        ),
      );
}

/// Résultats de la recherche, posés au-dessus du contenu de l'écran ; rien ne s'affiche tant que la saisie fait moins de 2 caractères.
class HelpSearchResults extends ConsumerWidget {
  const HelpSearchResults({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final q = ref.watch(helpQueryProvider).trim();
    if (searchWords(q).isEmpty) return const SizedBox.shrink();
    final hits = helpResults(ref.watch(cmsPagesProvider), q);
    return Align(
      alignment: Alignment.topCenter,
      child: Container(
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFFECE8F2)), boxShadow: const [BoxShadow(color: Color(0x1F403366), blurRadius: 18, offset: Offset(0, 8))]),
        child: Material(
        type: MaterialType.transparency,
        child: hits.isEmpty
            ? Padding(
                padding: const EdgeInsets.all(18),
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Aucun résultat pour « $q ».', style: tpSt(13.5, w: FontWeight.w700)),
                  const SizedBox(height: 6),
                  Text('Essayez un autre mot, ou écrivez au support depuis « Contacter le support ».', style: tpSt(12.5, c: tpGrey, h: 1.4)),
                  const SizedBox(height: 10),
                  TpButton('Contacter le support', () => GoRouter.of(context).push('/aide/contact'), compact: true),
                ]),
              )
            : ListView.separated(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(vertical: 6),
                itemCount: hits.length > 8 ? 8 : hits.length,
                separatorBuilder: (_, _) => const Divider(height: 1, color: Color(0xFFF2EFF6)),
                itemBuilder: (_, i) => ListTile(
                  key: ValueKey('aide-resultat-$i'),
                  dense: true,
                  leading: Container(width: 36, height: 36, decoration: BoxDecoration(color: const Color(0xFFF1EEFB), borderRadius: BorderRadius.circular(12)), child: Icon(_kindIcon(hits[i].kind), size: 18, color: tpViolet)),
                  title: Text(hits[i].title, maxLines: 1, overflow: TextOverflow.ellipsis, style: tpSt(13.5, w: FontWeight.w600)),
                  subtitle: Text(hits[i].snippet, maxLines: 2, overflow: TextOverflow.ellipsis, style: tpSt(11.5, c: tpGrey)),
                  trailing: const Icon(Icons.chevron_right, color: tpGrey),
                  onTap: () => openHelpHit(context, hits[i]),
                ),
              ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------------------------------------------- ressources

Future<void> openGuideUrl(BuildContext context, String url) async {
  var ok = false;
  try {
    ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  } catch (_) {}
  if (!ok && context.mounted) gToast(context, 'Impossible d’ouvrir ce lien sur cet appareil.');
}

/// Liens et vidéos que l'administration a publiés pour [subject] ; rien n'est affiché (pas même un titre) s'il n'y en a aucun.
class GuideResources extends ConsumerWidget {
  const GuideResources({super.key, required this.subject, this.heading = 'Vidéos et liens utiles'});
  final String subject, heading;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final res = parseGuideResources(ref.watch(cmsPagesProvider), subject);
    if (res.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      tpSection(heading),
      for (final r in res)
        TpCard(
          onTap: () => openGuideUrl(context, r.url),
          child: Row(children: [
            Icon(r.isVideo ? Icons.play_circle_fill_rounded : Icons.link_rounded, color: r.isVideo ? const Color(0xFFE5484D) : tpViolet, size: 30),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(r.title, style: tpSt(13.5, w: FontWeight.w700)),
                Text(r.isVideo ? 'Vidéo YouTube · s’ouvre dans YouTube' : (Uri.tryParse(r.url)?.host ?? ''), style: tpSt(11.5, c: tpGrey)),
              ]),
            ),
            const Icon(Icons.open_in_new_rounded, size: 18, color: tpGrey),
          ]),
        ),
    ]);
  }
}

// ---------------------------------------------------------------------------------------------------------------- aperçu d'un écran réel

/// Aperçu réduit d'un écran réel de l'application (celui du manifeste), non interactif : illustre une étape de « comment faire ».
class ScreenPreview extends StatelessWidget {
  const ScreenPreview({super.key, required this.screen, this.width = 220});
  final String screen;
  final double width;

  @override
  Widget build(BuildContext context) {
    final build = gBuilders[screen];
    if (build == null) return const SizedBox.shrink();
    const w = 390.0, h = 844.0;
    final mq = MediaQuery.of(context);
    final pw = width.clamp(120.0, 300.0), ph = pw * h / w;
    return Center(
      child: Container(
        width: pw + 8,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: tpInk, borderRadius: BorderRadius.circular(22)),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: SizedBox(
            width: pw,
            height: ph,
            child: ExcludeSemantics(
              child: IgnorePointer(
                child: FittedBox(
                  fit: BoxFit.fill,
                  child: SizedBox(
                    width: w,
                    height: h,
                    child: MediaQuery(
                      data: mq.copyWith(size: const Size(w, h), padding: EdgeInsets.zero, viewPadding: EdgeInsets.zero, viewInsets: EdgeInsets.zero),
                      child: Builder(builder: build),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------------------------------------------- page « comment faire »

void openGuideTopic(BuildContext context, String id) {
  final t = guideTopicById(id);
  if (t == null) return;
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => GuideTopicPage(topic: t)));
}

/// Page d'explication d'un service : résumé, ressources (si publiées), étapes illustrées par les vrais écrans, puis l'accès au service.
class GuideTopicPage extends ConsumerWidget {
  const GuideTopicPage({super.key, required this.topic});
  final GuideTopic topic;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return TpPage(
      title: topic.title,
      subtitle: 'Comment faire · ${topic.category}',
      children: [
        SelectableText(I18n.tr(topic.summary), style: tpSt(14, c: tpGrey, h: 1.5)),
        GuideResources(subject: topic.title),
        tpSection('Les étapes'),
        for (var i = 0; i < topic.steps.length; i++) _StepCard(index: i + 1, step: topic.steps[i]),
        if (topic.note.isNotEmpty) tpNote(topic.note),
        const SizedBox(height: 8),
        TpButton(topic.openLabel, () => openHelpTarget(context, topic.target, fallback: topic.faq)),
        const SizedBox(height: 10),
        tpNote('Une question reste sans réponse ? Écrivez au support depuis « Contacter le support ».'),
      ],
    );
  }
}

class _StepCard extends StatelessWidget {
  const _StepCard({required this.index, required this.step});
  final int index;
  final GuideStep step;

  @override
  Widget build(BuildContext context) => TpCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(width: 28, height: 28, alignment: Alignment.center, decoration: const BoxDecoration(color: Color(0xFFEEE9FF), shape: BoxShape.circle), child: Text('$index', style: tpSt(13, w: FontWeight.w800, c: tpViolet))),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SelectableText(I18n.tr(step.title), style: tpSt(14, w: FontWeight.w700)),
                const SizedBox(height: 4),
                SelectableText(I18n.tr(step.text), style: tpSt(13, c: tpGrey, h: 1.5)),
              ]),
            ),
          ]),
          if (step.screen != null) ...[const SizedBox(height: 12), ScreenPreview(screen: step.screen!)],
          if (step.route != null) ...[const SizedBox(height: 10), TpButton(step.openLabel ?? 'Ouvrir cet écran', () => GoRouter.of(context).push(step.route!), dark: false, compact: true)],
        ]),
      );
}

// ---------------------------------------------------------------------------------------------------------------- liste des sujets

/// Catégories du guide (Débuter, Acheter, Vendre, Opportunités, Hackathons) : chaque sujet ouvre sa page « comment faire », pas le service lui-même.
class GuideBrowser extends ConsumerStatefulWidget {
  const GuideBrowser({super.key});
  @override
  ConsumerState<GuideBrowser> createState() => _GuideBrowserState();
}

class _GuideBrowserState extends ConsumerState<GuideBrowser> {
  String _cat = guideCategoryNames.first;

  @override
  Widget build(BuildContext context) {
    final rows = guideTopicsOf(_cat);
    final general = parseGuideResources(ref.watch(cmsPagesProvider), 'Général');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(
        height: 42,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 24),
          children: [
            for (final c in guideCategoryNames)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(c, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: _cat == c ? Colors.white : const Color(0xFF57545F))),
                  selected: _cat == c,
                  showCheckmark: false,
                  selectedColor: const Color(0xFF111015),
                  backgroundColor: const Color(0xFFF2EFF6),
                  side: BorderSide.none,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(17)),
                  onSelected: (_) => setState(() => _cat = c),
                ),
              ),
          ],
        ),
      ),
      Expanded(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
          children: [
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0) const Divider(height: 1, color: Color(0xFFF2EFF6)),
              // son propre support d'encre : le fond de la page ne doit pas masquer l'effet d'appui
              Material(type: MaterialType.transparency, child: ListTile(
                key: ValueKey('guide-sujet-${rows[i].id}'),
                contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                leading: Container(width: 40, height: 40, decoration: BoxDecoration(color: const Color(0xFFF1EEFB), borderRadius: BorderRadius.circular(13)), child: const Icon(Icons.menu_book_outlined, size: 20, color: Color(0xFF6D4AFF))),
                title: Text(rows[i].title, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: Color(0xFF111015))),
                subtitle: const Text('Voir comment faire', style: TextStyle(fontSize: 11.5, color: Color(0xFF57545F))),
                trailing: const Icon(Icons.chevron_right, color: Color(0xFF57545F)),
                onTap: () => openGuideTopic(context, rows[i].id),
              )),
            ],
            if (general.isNotEmpty) GuideResources(subject: 'Général'),
          ],
        ),
      ),
    ]);
  }
}
