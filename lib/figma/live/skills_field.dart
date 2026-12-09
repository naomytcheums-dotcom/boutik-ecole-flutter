import 'package:flutter/material.dart';

/// Champ « plusieurs compétences » : des suggestions s'affichent dès la première lettre, chaque choix devient une étiquette.
/// [controller] garde la même forme qu'avant (valeurs séparées par des virgules) : les enregistrements ne changent pas.
class SkillsField extends StatefulWidget {
  const SkillsField({super.key, required this.controller, this.decoration, this.style, this.max = 15, this.suggestions = skillSuggestions});
  final TextEditingController controller;
  final InputDecoration? decoration;
  final TextStyle? style;
  final int max;
  final List<String> suggestions;

  @override
  State<SkillsField> createState() => _SkillsFieldState();
}

class _SkillsFieldState extends State<SkillsField> {
  final _input = TextEditingController();
  final _focus = FocusNode();
  late final List<String> _chosen = [for (final s in widget.controller.text.split(',')) if (s.trim().isNotEmpty) s.trim()];

  @override
  void dispose() {
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _sync([String pending = '']) => widget.controller.text = [..._chosen, if (pending.trim().isNotEmpty) pending.trim()].join(', ');

  void _add(String value) {
    final v = value.replaceAll(',', ' ').trim();
    if (v.isEmpty) return;
    setState(() {
      if (_chosen.length < widget.max && !_chosen.any((c) => skillKey(c) == skillKey(v))) _chosen.add(v);
      _input.clear();
    });
    _sync();
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final matches = skillMatches(_input.text, widget.suggestions, _chosen);
    final typed = _input.text.trim();
    final style = widget.style ?? const TextStyle(fontSize: 14, color: Color(0xFF111015));
    return Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      if (_chosen.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Wrap(spacing: 6, runSpacing: 6, children: [
            for (final c in _chosen)
              InputChip(
                label: Text(c, style: style.copyWith(fontSize: 12.5)),
                deleteButtonTooltipMessage: 'Retirer $c',
                onDeleted: () {
                  setState(() => _chosen.remove(c));
                  _sync(_input.text);
                },
              ),
          ]),
        ),
      TextField(
        controller: _input,
        focusNode: _focus,
        style: style,
        decoration: widget.decoration ?? const InputDecoration(hintText: 'Tapez une compétence…', border: OutlineInputBorder()),
        textInputAction: TextInputAction.done,
        onChanged: (v) {
          // la virgule valide la compétence tapée (ou collée) ; ce qui suit la dernière virgule reste en cours de saisie
          if (v.contains(',')) {
            final parts = v.split(',');
            final rest = parts.removeLast().trimLeft();
            for (final p in parts) {
              _add(p);
            }
            _input.value = TextEditingValue(text: rest, selection: TextSelection.collapsed(offset: rest.length));
            setState(() {});
            return _sync(rest);
          }
          setState(() {});
          _sync(v);
        },
        onSubmitted: _add,
      ),
      if (typed.isNotEmpty)
        Container(
          margin: const EdgeInsets.only(top: 4),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFE3DFEC))),
          child: Material(
            type: MaterialType.transparency,
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (final m in matches) InkWell(borderRadius: BorderRadius.circular(14), onTap: () => _add(m), child: Padding(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11), child: Text(m, style: style))),
              if (!matches.any((m) => skillKey(m) == skillKey(typed)))
                InkWell(borderRadius: BorderRadius.circular(14), onTap: () => _add(typed), child: Padding(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11), child: Text('Ajouter « $typed »', style: style.copyWith(color: const Color(0xFF6D4AFF), fontWeight: FontWeight.w600)))),
            ]),
          ),
        ),
    ]);
  }
}

/// Clé de comparaison : sans majuscules ni accents.
String skillKey(String s) {
  const from = 'àâäéèêëîïôöùûüçÀÂÄÉÈÊËÎÏÔÖÙÛÜÇ';
  const to = 'aaaeeeeiioouuucaaaeeeeiioouuuc';
  var out = s.toLowerCase();
  for (var i = 0; i < from.length; i++) {
    out = out.replaceAll(from[i], to[i]);
  }
  return out.trim();
}

/// Six suggestions au plus : d'abord celles qui commencent par la saisie, puis celles qui la contiennent.
List<String> skillMatches(String typed, List<String> all, List<String> chosen) {
  final q = skillKey(typed);
  if (q.isEmpty) return const [];
  final taken = {for (final c in chosen) skillKey(c)};
  final free = [for (final s in all) if (!taken.contains(skillKey(s))) s];
  return [
    ...free.where((s) => skillKey(s).startsWith(q)),
    ...free.where((s) => !skillKey(s).startsWith(q) && skillKey(s).contains(q)),
  ].take(6).toList();
}

/// Compétences proposées, réparties sur les filières de l'IUT (tertiaire, industriel, numérique) et les métiers courants.
const skillSuggestions = <String>[
  // numérique, électrique, réseaux
  'Python', 'Java', 'JavaScript', 'TypeScript', 'PHP', 'C', 'C++', 'C#', 'Dart', 'Flutter', 'React', 'Angular', 'Vue.js', 'Node.js', 'Laravel', 'Django',
  'HTML et CSS', 'SQL', 'Bases de données', 'Développement web', 'Développement mobile', 'Intelligence artificielle', 'Analyse de données', 'Cybersécurité',
  'Administration systèmes', 'Linux', 'Réseaux informatiques', 'Télécommunications', 'Fibre optique', 'Cloud', 'Git', 'Électronique', 'Électricité industrielle',
  'Automatisme', 'Automates programmables', 'Arduino', 'Raspberry Pi', 'Instrumentation', 'Maintenance biomédicale',
  // industriel
  'AutoCAD', 'SolidWorks', 'Dessin technique', 'Mécanique', 'Maintenance industrielle', 'Usinage', 'Soudure', 'Chaudronnerie', 'Thermodynamique', 'Froid et climatisation',
  'Énergie solaire', 'Éolien', 'Métallurgie', 'Topographie', 'Béton armé', 'Génie civil', 'Métré', 'Géologie', 'Exploitation minière', 'Météorologie',
  'Biotechnologie', 'Contrôle qualité', 'Transformation alimentaire', 'Hygiène et sécurité', 'Impression 3D',
  // tertiaire
  'Comptabilité', 'Finance', 'Audit', 'Fiscalité', 'Paie', 'Gestion des ressources humaines', 'Recrutement', 'Gestion de projet', 'Organisation administrative',
  'Secrétariat', 'Logistique', 'Transport', 'Gestion des stocks', 'Achats', 'Commerce', 'Vente', 'Négociation', 'Marketing digital', 'Community management',
  'Étude de marché', 'Entrepreneuriat', 'Microsoft Excel', 'Microsoft Word', 'PowerPoint', 'Sage', 'Power BI',
  // création et communication
  'Design graphique', 'Photoshop', 'Illustrator', 'Figma', 'UI/UX design', 'Montage vidéo', 'Photographie', 'Rédaction', 'Traduction', 'Anglais', 'Français',
  'Prise de parole en public', 'Travail en équipe', 'Leadership', 'Couture', 'Cuisine', 'Pâtisserie', 'Coiffure', 'Menuiserie', 'Décoration',
];
