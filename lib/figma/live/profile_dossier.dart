import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../gdata.dart' show gNetImage;
import '../gen.dart' show gToast;
import '../i18n.dart' show Text;
import 'auth.dart';
import 'backend.dart';
import 'l10_cv.dart' show CvSections, cvPublicProvider;
import 'talent_pages.dart' show PortfolioPage;
import 'tp_ui.dart';

/// Entre étudiants : inviter une personne dans son équipe (hackathon, concours, projet). Le serveur refuse si elle n'accepte pas les invitations.
Future<void> inviterDansMonEquipe(BuildContext context, String userId, String name) async {
  final msg = TextEditingController();
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text('Inviter $name dans mon équipe'),
      content: TextField(controller: msg, maxLength: 500, maxLines: 3, decoration: const InputDecoration(labelText: 'Message (facultatif)', hintText: 'Pour quel hackathon ou projet ?')),
      actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Annuler')), TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Envoyer'))],
    ),
  );
  if (ok != true || !context.mounted) return;
  final r = await Backend.rpc('teammate_invite', {'p_user': userId, 'p_message': msg.text});
  if (!context.mounted) return;
  gToast(context, r.error != null ? Backend.userMessage(r.error!) : 'Invitation envoyée à $name.');
}

/// Ce qu'une personne a déposé, directement sur son profil : les éléments de son portfolio (images, vidéos, liens, réalisations) puis son CV.
/// [userId] vide : le mien. [compact] : bande de hauteur fixe pour le profil sur téléphone.
class ProfileDossier extends ConsumerStatefulWidget {
  const ProfileDossier({super.key, this.userId = '', this.ownerName = '', this.compact = false});
  final String userId, ownerName;
  final bool compact;

  /// Hauteur de la bande compacte (téléphone).
  static const compactHeight = 208.0;

  @override
  ConsumerState<ProfileDossier> createState() => _ProfileDossierState();
}

class _ProfileDossierState extends ConsumerState<ProfileDossier> {
  List<Map<String, dynamic>>? items;

  bool get mine => widget.userId.isEmpty;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final uid = mine ? Backend.userId : widget.userId;
    if (!Backend.ready || uid == null || uid.isEmpty) {
      setState(() => items = const []);
      return;
    }
    final r = await Backend.rows('portfolio_items', 'id,kind,title,url,media_path,featured,created_at', eq: {'owner_id': uid}, order: 'created_at', limit: 24);
    if (!mounted) return;
    setState(() => items = [...r.rows]..sort((a, b) => (b['featured'] == true ? 1 : 0).compareTo(a['featured'] == true ? 1 : 0)));
  }

  Future<void> _portfolio() async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => PortfolioPage(userId: widget.userId, ownerName: widget.ownerName)));
    if (mounted) _load();
  }

  void _cv() => context.push(mine ? '/s/227' : '/s/229?user=${Uri.encodeComponent(widget.userId)}');

  Widget _tile(Map<String, dynamic> it, double side) {
    final path = '${it['media_path'] ?? ''}', kind = '${it['kind']}';
    final image = path.isNotEmpty && kind == 'image' ? Backend.publicUrl('portfolio-media', path) : '';
    final icone = Icon(switch (kind) { 'video' => Icons.play_circle_outline_rounded, 'link' => Icons.link_rounded, 'image' => Icons.image_outlined, _ => Icons.work_outline_rounded }, color: tpViolet, size: 30);
    final fond = ColoredBox(color: const Color(0xFFEDE9F6), child: Center(child: icone));
    return Semantics(
      button: true,
      label: '${it['title']}',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: _portfolio,
        child: SizedBox(
          width: side,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(width: side, height: side, child: image.isEmpty ? fond : gNetImage(image, fit: BoxFit.cover, errorBuilder: (_, _, _) => fond)),
            const SizedBox(height: 4),
            Text('${it['title']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: tpSt(11.5, w: FontWeight.w600)),
          ]),
        ),
      ),
    );
  }

  Widget _lien(IconData icon, String label, VoidCallback onTap) => TextButton.icon(onPressed: onTap, icon: Icon(icon, size: 18, color: tpViolet), label: Text(label, style: tpSt(12.5, w: FontWeight.w700, c: tpViolet)));

  @override
  Widget build(BuildContext context) {
    final l = items;
    final vide = mine ? 'Rien dans votre portfolio pour le moment : ajoutez images, vidéos, liens ou réalisations.' : 'Aucune réalisation déposée pour le moment.';
    final liens = Wrap(spacing: 4, children: [
      _lien(Icons.collections_outlined, mine ? 'Gérer mon portfolio' : 'Tout le portfolio', _portfolio),
      _lien(Icons.description_outlined, mine ? 'Mon CV' : 'Voir le CV', _cv),
      if (!mine && widget.userId != Backend.userId && ref.watch(authProvider.select((a) => a.current?.role == 1 && (a.current?.staff.isEmpty ?? false))))
        _lien(Icons.group_add_outlined, 'Inviter dans mon équipe', () => inviterDansMonEquipe(context, widget.userId, widget.ownerName.isEmpty ? 'cette personne' : widget.ownerName)),
    ]);
    final titre = Text('Portfolio et CV', style: tpSt(15, w: FontWeight.w800));
    if (widget.compact) {
      return SizedBox(
        height: ProfileDossier.compactHeight,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          titre,
          const SizedBox(height: 8),
          SizedBox(
            height: 122,
            child: l == null || l.isEmpty
                ? Align(alignment: Alignment.centerLeft, child: Text(l == null ? 'Chargement…' : vide, style: tpSt(12.5, c: tpGrey)))
                : ListView.separated(scrollDirection: Axis.horizontal, itemCount: l.length, separatorBuilder: (_, _) => const SizedBox(width: 10), itemBuilder: (_, i) => _tile(l[i], 96)),
          ),
          // une seule ligne : la bande a une hauteur fixe, les liens ne doivent jamais passer à la ligne
          SizedBox(height: 48, child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Row(mainAxisSize: MainAxisSize.min, children: liens.children))),
        ]),
      );
    }
    final cv = mine ? null : ref.watch(cvPublicProvider(widget.userId)).value;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      titre,
      const SizedBox(height: 10),
      if (l == null || l.isEmpty) Text(l == null ? 'Chargement…' : vide, style: tpSt(13, c: tpGrey)) else Wrap(spacing: 14, runSpacing: 14, children: [for (final it in l) _tile(it, 160)]),
      const SizedBox(height: 6),
      liens,
      if (cv != null) CvSections(cv: cv, identity: false),
    ]);
  }
}
