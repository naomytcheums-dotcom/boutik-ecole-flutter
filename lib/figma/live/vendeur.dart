import 'talent_pages.dart';
import 'talent_passport.dart' show TalentPassportSection;
import 'certificates_page.dart' show CertificatesPage;
import 'tp_ui.dart' show TpButton;
import 'package:flutter/material.dart' hide Text;
import '../i18n.dart' show Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth.dart';
import 'impact.dart' show RpcMap;
import 'money_lot.dart';
import 'profile_data.dart';
import 'store.dart' show fcfa, selectedProductProvider;
import 'verification.dart' show StudentVerificationCard;

/// Espace vendeur (écrans 66 Revenus, 67 Statistiques, 69 Validations) : chiffres calculés sur les commandes payées de ses annonces
/// (migration 20261105000800) et état réel de ses justificatifs. Les vues d'annonces et le taux de conversion ne sont pas mesurés.

const _ink = Color(0xFF111015);
const _grey = Color(0xFF57545F);
TextStyle _st(double size, {FontWeight w = FontWeight.w500, Color c = _ink}) => TextStyle(fontFamily: 'PlusJakartaSans', fontSize: size, fontWeight: w, color: c);

final sellerRevenueProvider = NotifierProvider<RpcMap, Map<String, dynamic>?>(() => RpcMap('seller_revenue', needsLogin: true));

int _i(Object? v) => ((v as num?) ?? 0).toInt();

Widget _note(double w, String t, {double h = 140}) => Container(width: w, height: h, alignment: Alignment.center, padding: const EdgeInsets.symmetric(horizontal: 24), child: Text(t, textAlign: TextAlign.center, style: _st(13, c: _grey).copyWith(height: 1.5)));

Widget _tile(String l, String v, String? sub) => Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFECE8F2))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(l, style: _st(11.5, c: _grey)), const SizedBox(height: 6), Text(v, maxLines: 1, overflow: TextOverflow.ellipsis, style: _st(16, w: FontWeight.w800)), if (sub != null) Text(sub, style: _st(11, c: _grey))]),
      ),
    );

Widget _bars(List<Map<String, dynamic>> rows, String key, String Function(String) label, double width) {
  final maxA = rows.fold<double>(0, (a, r) => _i(r['amount']) > a ? _i(r['amount']).toDouble() : a);
  if (rows.isEmpty || maxA == 0) return SizedBox(width: width, height: 80, child: Center(child: Text('Aucune vente payée sur cette période.', style: _st(12.5, c: _grey))));
  return SizedBox(
    width: width,
    height: 170,
    child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
      for (final r in rows)
        Expanded(
          child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
            Text(fcfa(_i(r['amount'])), maxLines: 1, style: _st(9, c: _grey)),
            const SizedBox(height: 3),
            Container(height: 110 * (_i(r['amount']) / maxA) + 2, margin: const EdgeInsets.symmetric(horizontal: 8), decoration: BoxDecoration(color: const Color(0xFF5A3FE0), borderRadius: BorderRadius.circular(6))),
            const SizedBox(height: 4),
            Text(label('${r[key]}'), style: _st(10.5, c: _grey)),
          ]),
        ),
    ]),
  );
}

List<Map<String, dynamic>> _list(Object? v) => [for (final x in (v as List? ?? const [])) Map<String, dynamic>.from(x as Map)];

Widget? _gate(WidgetRef ref, Map<String, dynamic>? d, double width) {
  if (ref.watch(authProvider.select((a) => a.current == null))) return _note(width, 'Connectez-vous pour voir vos chiffres.');
  if (d == null) return _note(width, 'Chargement…');
  if (ref.read(sellerRevenueProvider.notifier).error) return _note(width, 'Vos chiffres ne peuvent pas être lus pour le moment. Vérifiez votre connexion puis revenez sur cet écran.');
  return null;
}

/// 66 : disponible, en attente, reversé, et ventes des six derniers mois.
class SellerRevenuePanel extends ConsumerWidget {
  const SellerRevenuePanel({super.key, this.width = 342});
  final double width;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(sellerRevenueProvider);
    final g = _gate(ref, d, width);
    if (g != null) return SizedBox(width: width, child: g);
    return SizedBox(
      width: width,
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [_tile('Disponible', fcfa(_i(d!['available'])), null), const SizedBox(width: 12), _tile('En attente', fcfa(_i(d['pending_amount'])), '${_i(d['pending_count'])} paiement${_i(d['pending_count']) > 1 ? 's' : ''} · part nette')]),
        const SizedBox(height: 12),
        Row(children: [_tile('Déjà reversé', fcfa(_i(d['paid_out'])), null), const SizedBox(width: 12), _tile('Retrait en cours', fcfa(_i(d['scheduled']) + _i(d['requested'])), _i(d['requested']) > 0 ? 'demande envoyée' : 'reversement prévu')]),
        const SizedBox(height: 12),
        Row(children: [_tile('En attente de livraison', fcfa(_i(d['held'])), _i(d['frozen']) > 0 ? '${fcfa(_i(d['frozen']))} bloqués' : 'Débloqué après livraison'), const SizedBox(width: 12), _tile('À reverser', fcfa(_i(d['owed'])), 'Paiements à la livraison')]),
        const SizedBox(height: 10),
        Text('Parts nettes ${(d['rule'] ?? '').toString().isEmpty ? '(règle de répartition en vigueur)' : '(règle ${d['rule']} : vendeur / fonds d’innovation / plateforme)'}, calculées sur le prix des articles, hors livraison. Ce montant reste en attente de livraison et de validation jusqu’à la confirmation de l’acheteur, ou ${_i(d['hold_hours']) > 0 ? '${_i(d['hold_hours'])} h' : 'le délai prévu'} après la livraison sans réclamation.', style: _st(12, c: _grey).copyWith(height: 1.4)),
        const SizedBox(height: 14),
        Wrap(spacing: 10, runSpacing: 8, children: [
          TpButton('Demander un retrait', () => requestPayoutDialog(context, ref), compact: true),
          TpButton('Mes retraits', () => payoutHistoryDialog(context, ref), dark: false, compact: true),
          TpButton('Relevé de ventes', () => statementDialog(context), dark: false, compact: true),
        ]),
        if (_list(d['holds']).isNotEmpty) ...[
          const SizedBox(height: 18),
          Text('Pourquoi ce montant est-il en attente ?', style: _st(13.5, w: FontWeight.w700)),
          const SizedBox(height: 6),
          for (final h in _list(d['holds']).take(6)) Padding(padding: const EdgeInsets.only(bottom: 6), child: Text('${h['ref']} · ${fcfa(_i(h['amount']))} : ${holdReasonLabel(h)}', style: _st(12, c: _grey).copyWith(height: 1.4))),
        ],
        const SizedBox(height: 22),
        Text('Gains nets · 6 mois', style: _st(15, w: FontWeight.w700)),
        const SizedBox(height: 4),
        Text('Total : ${fcfa(_i(d['total']))} sur ${_i(d['orders'])} commande${_i(d['orders']) > 1 ? 's' : ''} (parts nettes débloquées ou en attente de livraison)', style: _st(12, c: _grey)),
        const SizedBox(height: 12),
        _bars(_list(d['months']), 'month', (m) => m.length >= 7 ? m.substring(5) : m, width),
      ]),
      ),
    );
  }
}

/// 67 : ventes par semaine (huit dernières semaines).
class SellerStatsPanel extends ConsumerWidget {
  const SellerStatsPanel({super.key, this.width = 342});
  final double width;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(sellerRevenueProvider);
    final g = _gate(ref, d, width);
    if (g != null) return SizedBox(width: width, child: g);
    return SizedBox(
      width: width,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [_tile('Ventes payées', '${_i(d!['orders'])}', null), const SizedBox(width: 12), _tile('Chiffre d’affaires brut', fcfa(_i(d['gross'])), 'Ma part nette : ${fcfa(_i(d['total']) + _i(d['cod_net']))}')]),
        const SizedBox(height: 22),
        Text('Ventes par semaine', style: _st(15, w: FontWeight.w700)),
        const SizedBox(height: 12),
        _bars(_list(d['weeks']), 'week', (w) => w.length >= 10 ? '${w.substring(8)}/${w.substring(5, 7)}' : w, width),
        const SizedBox(height: 18),
        Text('Les vues d’annonces et le taux de conversion ne sont pas encore mesurés.', style: _st(12, c: _grey).copyWith(height: 1.5)),
      ]),
    );
  }
}

/// 69 : justificatifs réellement envoyés et décision de vérification de chacun.
class ValidationsPanel extends ConsumerWidget {
  const ValidationsPanel({super.key, this.width = 342});
  final double width;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(authProvider.select((a) => a.current == null))) return SizedBox(width: width, child: _note(width, 'Connectez-vous pour voir vos validations.'));
    // La conformité (carte d'étudiant, certificat, matricule) ne concerne que les étudiants-vendeurs.
    if (ref.watch(authProvider.select((a) => a.current?.role != 1 || (a.current?.staff ?? '').isNotEmpty))) {
      return SizedBox(width: width, child: _note(width, 'Votre compte est actif : aucune validation de pièces n’est demandée. La vérification (carte d’étudiant, certificat de scolarité, matricule) ne concerne que les étudiants-vendeurs.', h: 160));
    }
    final docs = ref.watch(myDocsProvider);
    final a = ref.watch(profileAccountProvider);
    if (docs == null) return SizedBox(width: width, child: _note(width, 'Chargement…'));
    if (ref.watch(docsErrorProvider) && docs.isEmpty) {
      return SizedBox(width: width, child: Column(mainAxisSize: MainAxisSize.min, children: [
        _note(width, 'Vos pièces ne peuvent pas être lues pour le moment : leur état n’est pas affiché pour ne pas vous faire croire qu’elles manquent.', h: 110),
        TextButton(onPressed: () => ref.read(myDocsProvider.notifier).refresh(), child: Text('Réessayer', style: _st(13, w: FontWeight.w700, c: const Color(0xFF5A3FE0)))),
      ]));
    }
    const kinds = [('student_card', 'Carte d’étudiant'), ('enrollment_certificate', 'Certificat de scolarité'), ('diploma', 'Diplôme')];
    final rows = <(String, String, String)>[
      for (final k in kinds)
        () {
          final d = latestDoc(docs, k.$1);
          return (k.$2, d == null ? 'Non envoyé' : (d.status == 'rejected' && d.note.isNotEmpty ? '${d.name} — motif : ${d.note}' : d.name), d == null ? 'À fournir' : d.statusLabel);
        }(),
      ('Matricule', a.matricule.isEmpty ? 'Non renseigné' : a.matricule, a.matricule.isEmpty ? 'À fournir' : 'Renseigné'),
    ];
    final ok = rows.take(kinds.length).where((r) => r.$3 == 'Vérifié').length;
    Color tone(String s) => s == 'Vérifié' || s == 'Renseigné' ? const Color(0xFF0F7A52) : s == 'Refusé' ? const Color(0xFFC0392B) : const Color(0xFF8F5400);
    // état réel de la certification : c'est lui, et non le nombre de pièces, qui autorise la publication d'annonces
    const certLabels = {
      'approved': 'Compte certifié : vous pouvez publier des annonces.',
      'pending': 'Certification en attente de décision du département : vous pouvez enregistrer des brouillons, pas encore publier.',
      'review': 'Certification en cours d’examen par le département : vous pouvez enregistrer des brouillons, pas encore publier.',
      'rejected': 'Certification refusée : corrigez votre dossier puis refaites une demande pour publier.',
      'revoked': 'Certification révoquée : contactez le département pour publier de nouveau.',
      'none': 'Compte non certifié : envoyez vos justificatifs puis demandez la certification pour publier des annonces.',
    };
    final certOk = a.certification == 'approved';
    final canAsk = a.certification == 'none' || a.certification == 'rejected';
    return SizedBox(
      width: width,
      child: SingleChildScrollView(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: width,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: certOk ? const Color(0xFFDDF5EC) : const Color(0xFFFFF4E0), borderRadius: BorderRadius.circular(16)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Certification du compte', style: _st(14, w: FontWeight.w800, c: certOk ? const Color(0xFF0F7A52) : const Color(0xFF8F5400))),
            const SizedBox(height: 4),
            Text(certLabels[a.certification] ?? certLabels['none']!, style: _st(12.5).copyWith(height: 1.4)),
            if (canAsk) Padding(padding: const EdgeInsets.only(top: 8), child: GestureDetector(onTap: () => requestCertificationFlow(ref, context), child: SizedBox(height: 48, child: Align(alignment: Alignment.centerLeft, child: Text('Demander la certification', style: _st(13, w: FontWeight.w700, c: const Color(0xFF5A3FE0))))))),
            Text('Le badge « Identité vérifiée » affiché aux acheteurs vient de cette certification, décidée par le département après examen de vos pièces.', style: _st(11.5, c: _grey).copyWith(height: 1.4)),
          ]),
        ),
        const SizedBox(height: 14),
        StudentVerificationCard(width: width),
        const SizedBox(height: 18),
        Text('Conformité du compte', style: _st(16, w: FontWeight.w700)),
        const SizedBox(height: 4),
        Text('$ok justificatif${ok > 1 ? 's' : ''} vérifié${ok > 1 ? 's' : ''} sur ${kinds.length} (le matricule est déclaré par vous, il n’entre pas dans ce décompte)', style: _st(12.5, c: _grey)),
        const SizedBox(height: 14),
        for (final r in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(r.$1, style: _st(13.5, w: FontWeight.w600)), const SizedBox(height: 2), Text(r.$2, maxLines: 2, overflow: TextOverflow.ellipsis, style: _st(11.5, c: _grey))])),
              Text(r.$3, style: _st(11.5, w: FontWeight.w700, c: tone(r.$3))),
            ]),
          ),
      ])),
    );
  }
}

/// Fiche produit (écran 32, variante de l'écran 05) : le produit réellement choisi, sans caractéristiques inventées.
class SelectedProductInfo extends ConsumerWidget {
  const SelectedProductInfo({super.key, this.width = 342});
  final double width;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(selectedProductProvider);
    return SizedBox(
      width: width,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(p.title, style: _st(22, w: FontWeight.w700)),
        const SizedBox(height: 8),
        Text(fcfa(p.price), style: _st(18, w: FontWeight.w700)),
        const SizedBox(height: 14),
        Text(p.description, style: _st(13.5, c: const Color(0xFF4A4854)).copyWith(height: 1.55)),
        const SizedBox(height: 22),
        Text('Vendeur : ${p.seller}', style: _st(14, w: FontWeight.w600)),
        const SizedBox(height: 4),
        Text('Département : ${p.department}', style: _st(12, c: _grey)),
      ]),
    );
  }
}

/// Écrans 227 et 229 : carte de présentation construite sur le profil réel (nom, établissement, compétences, présentation, dernier CV envoyé).
class MyProfileCard extends ConsumerWidget {
  const MyProfileCard({super.key, this.width = 342, this.scroll = false, this.passport = true, this.entete = true});

  /// Faux quand la page montre déjà le nom, la présentation et les compétences juste au-dessus.
  final bool entete;
  final double width;

  /// Vrai quand la carte occupe un cadre de hauteur fixe (écran 74) : elle défile au lieu de déborder.
  final bool scroll;

  /// Faux dans le CV vivant (227, 229) : ni niveaux/badges ni raccourcis du passport, étrangers au CV partagé.
  final bool passport;

  /// Sur grand écran, un bouton garde la largeur de son texte au lieu de barrer la page.
  Widget _taille(Widget b) => width > 500 ? IntrinsicWidth(child: b) : b;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(authProvider.select((a) => a.current == null))) return _note(width, 'Connectez-vous pour voir votre profil.');
    final a = ref.watch(profileAccountProvider);
    final docs = ref.watch(myDocsProvider);
    final cv = latestDoc(docs, 'cv');
    final skills = [for (final s in a.skills.split(RegExp(r'[,;\n]'))) if (s.trim().isNotEmpty) s.trim()];
    final card = SizedBox(
      width: width,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (entete) ...[Text(a.name, style: _st(22, w: FontWeight.w800)), const SizedBox(height: 4)],
        Text([if (a.department.isNotEmpty) a.department, if (a.institution.isNotEmpty) a.institution].join(' · '), style: _st(12.5, c: _grey)),
        const SizedBox(height: 6),
        Text(a.certified ? '✓ Profil certifié par l’établissement' : switch (a.certification) {
          'pending' => 'Certification en attente d’examen',
          'review' => 'Certification en cours d’examen',
          'rejected' => 'Certification refusée : complétez votre dossier et refaites une demande',
          'revoked' => 'Certification révoquée',
          _ => 'Profil non certifié',
        }, style: _st(12.5, w: FontWeight.w600, c: a.certified ? const Color(0xFF0F7A52) : _grey)),
        if (passport && !a.certified && (a.certification == 'none' || a.certification == 'rejected') && a.role != 0)
          Padding(padding: const EdgeInsets.only(top: 6), child: _taille(TpButton('Demander la certification', () => requestCertificationFlow(ref, context), dark: false, compact: true))),
        if (entete) ...[
        const SizedBox(height: 16),
        Text(a.bio.isEmpty ? 'Aucune présentation renseignée. Ajoutez-la depuis votre profil.' : a.bio, style: _st(13.5, c: a.bio.isEmpty ? _grey : _ink).copyWith(height: 1.55)),
        const SizedBox(height: 18),
        Text('Compétences', style: _st(15, w: FontWeight.w700)),
        const SizedBox(height: 8),
        if (skills.isEmpty) Text('Aucune compétence renseignée.', style: _st(13, c: _grey)) else Wrap(spacing: 8, runSpacing: 8, children: [for (final s in skills) Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7), decoration: BoxDecoration(color: const Color(0xFFEEE9FF), borderRadius: BorderRadius.circular(14)), child: Text(s, style: _st(12, w: FontWeight.w600, c: const Color(0xFF5A3FE0))))]),
        ],
        if (passport) ...[
          const SizedBox(height: 18),
          Text('Niveau et badges', style: _st(15, w: FontWeight.w700)),
          const SizedBox(height: 8),
          TalentPassportSection(width: width),
        ],
        const SizedBox(height: 18),
        Text('CV envoyé', style: _st(15, w: FontWeight.w700)),
        const SizedBox(height: 6),
        Text(docs == null ? 'Chargement…' : (cv == null ? 'Aucun CV envoyé pour le moment.' : cv.name), style: _st(13, c: _grey)),
        if (passport) ...[
          const SizedBox(height: 18),
          Wrap(spacing: 8, runSpacing: 8, children: [
            _taille(TpButton('Mes compétences', () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SkillsPage())), dark: false, compact: true)),
            _taille(TpButton(cv == null ? 'Ajouter un CV' : 'Gérer mes documents', () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const DocumentsPage())), dark: false, compact: true)),
            _taille(TpButton('Mon portfolio', () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PortfolioPage())), dark: false, compact: true)),
            _taille(TpButton('Mes certificats', () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CertificatesPage())), dark: false, compact: true)),
          ]),
        ],
      ]),
    );
    return scroll ? SingleChildScrollView(padding: const EdgeInsets.only(bottom: 20), child: card) : card;
  }
}
