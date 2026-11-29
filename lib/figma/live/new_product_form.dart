import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../i18n.dart' show Text;
import 'auth.dart';
import 'offer_types.dart';
import 'seller.dart';
import 'seller_new_product.dart';
import 'tp_ui.dart';

/// Écran 58 « Nouveau produit » en mode connecté : une seule colonne défilante (aucun chevauchement), aperçu des photos et de la
/// vidéo avec retrait, mêmes champs arrondis partout et boutons fixes en bas.
class NewProductForm extends ConsumerStatefulWidget {
  const NewProductForm({super.key});
  @override
  ConsumerState<NewProductForm> createState() => _NewProductFormState();
}

class _NewProductFormState extends ConsumerState<NewProductForm> {
  final title = TextEditingController();
  final price = TextEditingController();
  final stock = TextEditingController();
  final desc = TextEditingController();
  final sup = TextEditingController();
  String busy = ''; // '', 'draft' ou 'publish'

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) resetNewProduct(ref);
    });
  }

  @override
  void dispose() {
    for (final c in [title, price, stock, desc, sup]) {
      c.dispose();
    }
    super.dispose();
  }

  void _put(String key, String v) => ref.read(formProvider.notifier).put(key, v);

  Future<void> _send(bool publish) async {
    if (busy.isNotEmpty) return;
    setState(() => busy = publish ? 'publish' : 'draft');
    try {
      await submitListing(ref, context, publish: publish);
    } finally {
      if (mounted) setState(() => busy = '');
    }
  }

  Widget _error(String key) {
    final e = ref.watch(errorsProvider)[key];
    if (e == null) return const SizedBox.shrink();
    return Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(e, style: tpSt(12, w: FontWeight.w600, c: tpRed)));
  }

  @override
  Widget build(BuildContext context) {
    final category = ref.watch(formProvider)['np_cat'] ?? publishCategories.first;
    final service = offerTypeOfCategory(category) == 'service';
    return TpPage(
      title: 'Nouveau produit',
      bottom: Row(children: [
        Expanded(child: TpButton('Brouillon', () => _send(false), dark: false, busy: busy == 'draft')),
        const SizedBox(width: 12),
        Expanded(child: TpButton('Publier', () => _send(true), busy: busy == 'publish')),
      ]),
      children: [
        const NewProductMediaSection(),
        TpField('Titre du produit', title, required: true, maxLength: 80, onChanged: (v) => _put('np_title', v)),
        _error('np_title'),
        TpSelect('Type d’offre et catégorie', category, publishCategories, (v) => _put('np_cat', v), required: true, allowCustom: false),
        if (offerTypeOfCategory(category) != 'product') tpNote(offerTypeLabels[offerTypeOfCategory(category)]!),
        if (service) tpNote('Un service se publie avec le formulaire « Nouveau service ».', c: tpRed),
        _error('np_cat'),
        TpField('Prix (FCFA)', price, required: true, keyboard: TextInputType.number, maxLength: 10, onChanged: (v) => _put('np_price', v)),
        _error('np_price'),
        TpField('Quantité en stock', stock, required: true, keyboard: TextInputType.number, maxLength: 6, onChanged: (v) => _put('np_stock', v)),
        _error('np_stock'),
        TpField('Description', desc, lines: 3, maxLength: 2000, onChanged: (v) => _put('np_desc', v)),
        TpField('Enseignant encadrant (facultatif)', sup, maxLength: 80, onChanged: (v) => _put('np_sup', v)),
      ],
    );
  }
}
