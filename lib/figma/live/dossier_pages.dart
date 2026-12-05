import 'dart:async';

import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../gen.dart' show gToast;
import '../i18n.dart' show Text;
import 'backend.dart';
import 'entreprise.dart' show dateCourte;
import 'lots.dart' show pickAndUpload;
import 'share.dart' show openUrl;
import 'tp_ui.dart';

/// Dossiers de mission (F-038) : liste puis dossier d'une mission, en PAGES (routes /dossiers et /dossiers/:id), lus par les fonctions serveur
/// my_dossiers et mission_dossier (une seule lecture, refus clair « Dossier introuvable »). Le message d'erreur du serveur est affiché tel quel.

const _missionStatus = {'assigned': 'Attribuée', 'in_progress': 'En cours', 'delivered': 'Livrée', 'closed': 'Clôturée', 'cancelled': 'Annulée'};
const _roleLabel = {'client': 'Vous êtes le client', 'team': 'Équipe de l’organisation cliente', 'provider': 'Vous êtes le prestataire retenu', 'staff': 'Consultation du département'};

class MissionDossiersPage extends ConsumerStatefulWidget {
  const MissionDossiersPage({super.key});
  @override
  ConsumerState<MissionDossiersPage> createState() => _MissionDossiersPageState();
}

class _MissionDossiersPageState extends ConsumerState<MissionDossiersPage> {
  List<Map<String, dynamic>>? items;
  String? error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final r = await Backend.rpc('my_dossiers', const {});
    if (!mounted) return;
    setState(() {
      error = r.error;
      items = [for (final x in (r.data is List ? r.data as List : const [])) if (x is Map) Map<String, dynamic>.from(x)];
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = items;
    return TpPage(
      title: 'Dossiers de mission',
      children: [
        if (l == null) const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator()))
        else if (error != null) TpEmpty(title: 'Lecture impossible', text: Backend.userMessage(error!), icon: Icons.cloud_off_rounded, action: 'Réessayer', onAction: _load)
        else if (l.isEmpty)
          const TpEmpty(title: 'Aucun dossier', text: 'Le dossier s’ouvre lorsqu’une proposition est acceptée. Avant cela, posez vos questions aux auteurs des propositions depuis « Mes besoins ».', icon: Icons.folder_open_rounded)
        else
          for (final m in l)
            TpCard(
              onTap: () => context.push('/dossiers/${m['id']}'),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${m['title']}', maxLines: 2, overflow: TextOverflow.ellipsis, style: tpSt(15, w: FontWeight.w700)),
                    const SizedBox(height: 3),
                    Text([
                      '${m['number'] ?? ''}',
                      _missionStatus['${m['status']}'] ?? '${m['status']}',
                      if ('${m['counterpart'] ?? ''}'.isNotEmpty && '${m['counterpart']}' != 'null') '${m['role']}' == 'provider' ? 'Client : ${m['counterpart']}' : 'Prestataire : ${m['counterpart']}',
                    ].where((e) => e.isNotEmpty).join(' · '), style: tpSt(12, c: tpGrey, h: 1.4)),
                    Text(
                      [
                        '${m['messages'] ?? 0} message${(m['messages'] as num? ?? 0) > 1 ? 's' : ''}',
                        if (m['last_message_at'] != null) 'dernier le ${dateCourte(m['last_message_at'])}',
                      ].join(' · '),
                      style: tpSt(12, c: tpGrey),
                    ),
                  ]),
                ),
                const Icon(Icons.chevron_right, color: tpGrey),
              ]),
            ),
      ],
    );
  }
}

class MissionDossierPage extends ConsumerStatefulWidget {
  const MissionDossierPage({super.key, required this.missionId});
  final String missionId;
  @override
  ConsumerState<MissionDossierPage> createState() => _MissionDossierPageState();
}

class _MissionDossierPageState extends ConsumerState<MissionDossierPage> {
  Map<String, dynamic>? data;
  String? error;
  bool sending = false;
  final text = TextEditingController();
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    _load();
    // Les nouveaux messages de l'autre partie apparaissent sans quitter la page.
    _poll = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted && !sending) _load(silent: true);
    });
  }

  @override
  void dispose() {
    _poll?.cancel();
    text.dispose();
    super.dispose();
  }

  Future<void> _load({bool silent = false}) async {
    final r = await Backend.rpc('mission_dossier', {'p_mission': widget.missionId});
    if (!mounted) return;
    if (r.error != null) {
      if (silent && data != null) return;
      return setState(() => error = r.error);
    }
    setState(() {
      error = null;
      data = r.data is Map ? Map<String, dynamic>.from(r.data as Map) : null;
    });
  }

  Future<void> _send() async {
    final body = text.text.trim();
    if (body.isEmpty) return gToast(context, 'Écrivez un message avant d’envoyer.');
    setState(() => sending = true);
    final r = await Backend.rpc('send_mission_message', {'p_mission': widget.missionId, 'p_body': body, 'p_file': null});
    if (!mounted) return;
    setState(() => sending = false);
    if (r.error != null) return gToast(context, 'Message non envoyé : ${Backend.userMessage(r.error!)}');
    text.clear();
    _load();
  }

  Future<void> _addFile() async {
    final fid = await pickAndUpload(context, ref, 'mission', widget.missionId);
    if (fid == null || !mounted) return;
    final r = await Backend.rpc('send_mission_message', {'p_mission': widget.missionId, 'p_body': 'Fichier ajouté au dossier', 'p_file': fid});
    if (!mounted) return;
    if (r.error != null) gToast(context, 'Fichier déposé, mais le message n’a pas pu être envoyé : ${Backend.userMessage(r.error!)}');
    _load();
  }

  Future<void> _open(Map<String, dynamic> f) async {
    final u = await Backend.projectFileUrl('${f['path']}');
    if (!mounted) return;
    if (u == null) return gToast(context, 'Ce fichier ne peut pas être ouvert pour le moment. Réessayez.');
    await openUrl(context, u);
  }

  @override
  Widget build(BuildContext context) {
    final d = data;
    if (d == null) {
      return TpPage(
        title: 'Dossier de mission',
        children: [
          if (error == null) const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator()))
          else TpEmpty(title: 'Dossier indisponible', text: Backend.userMessage(error!), icon: Icons.cloud_off_rounded, action: 'Réessayer', onAction: _load),
        ],
      );
    }
    final m = d['mission'] is Map ? Map<String, dynamic>.from(d['mission'] as Map) : const <String, dynamic>{};
    final msgs = [for (final x in (d['messages'] as List? ?? const [])) if (x is Map) Map<String, dynamic>.from(x)];
    final files = [for (final x in (d['files'] as List? ?? const [])) if (x is Map) Map<String, dynamic>.from(x)];
    final canWrite = d['can_write'] == true;
    final counterpart = '${m['counterpart'] ?? ''}';
    return TpPage(
      title: 'Dossier ${m['number'] ?? ''}',
      subtitle: '${m['title'] ?? ''}',
      bottom: canWrite
          ? Column(mainAxisSize: MainAxisSize.min, children: [
              TpField('Votre message', text, lines: 2, maxLength: 2000),
              Row(children: [
                Expanded(child: TpButton('Ajouter un fichier', sending ? null : _addFile, dark: false, icon: Icons.attach_file_rounded)),
                const SizedBox(width: 10),
                Expanded(child: TpButton('Envoyer', sending ? null : _send, busy: sending)),
              ]),
            ])
          : tpNote('Ce dossier est en lecture seule : la mission n’est plus en cours.'),
      children: [
        Text([
          _missionStatus['${m['status']}'] ?? '${m['status']}',
          _roleLabel['${m['role']}'] ?? '',
          if (counterpart.isNotEmpty && counterpart != 'null') '${m['role']}' == 'provider' ? 'Client : $counterpart' : 'Prestataire : $counterpart',
        ].where((e) => e.isNotEmpty).join(' · '), style: tpSt(12.5, c: tpGrey, h: 1.4)),
        if (files.isNotEmpty) ...[
          tpSection('Fichiers du dossier'),
          for (final f in files)
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _open(f),
                child: Row(children: [
                  const Icon(Icons.attach_file_rounded, size: 20, color: tpViolet),
                  const SizedBox(width: 8),
                  Expanded(child: Text('${f['name']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: tpSt(13, w: FontWeight.w600))),
                  Text('${f['owner_name'] ?? ''}', style: tpSt(11.5, c: tpGrey)),
                ]),
              ),
            ),
        ],
        tpSection('Messages'),
        if (msgs.isEmpty) tpNote('Aucun message pour le moment.'),
        for (final x in msgs)
          Align(
            alignment: x['mine'] == true ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              constraints: const BoxConstraints(maxWidth: 520),
              decoration: BoxDecoration(color: x['mine'] == true ? const Color(0xFFEFEBFA) : Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: tpLine)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${x['mine'] == true ? 'Moi' : (x['sender_name'] ?? 'Participant')} · ${dateCourte(x['created_at'])}', style: tpSt(11.5, c: tpGrey, w: FontWeight.w600)),
                const SizedBox(height: 3),
                Text('${x['body']}', style: tpSt(13.5, h: 1.45)),
                if (x['file'] is Map)
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _open(Map<String, dynamic>.from(x['file'] as Map)),
                    child: ConstrainedBox(constraints: const BoxConstraints(minHeight: 44), child: Align(alignment: Alignment.centerLeft, widthFactor: 1, child: Text('📎 ${(x['file'] as Map)['name']}', style: tpSt(12.5, c: tpViolet, w: FontWeight.w600)))),
                  ),
              ]),
            ),
          ),
      ],
    );
  }
}
