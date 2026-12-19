import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../data/owner_verification_api.dart';

class OwnerVerificationScreen extends StatefulWidget {
  const OwnerVerificationScreen({super.key});
  @override
  State<OwnerVerificationScreen> createState() => _OwnerVerificationScreenState();
}

class _OwnerVerificationScreenState extends State<OwnerVerificationScreen> {
  final _api = OwnerVerificationApi();
  Map<String, dynamic>? _caseData;
  Map<String, dynamic> _catalogue = {};
  List<Map<String, dynamic>> _history = [];
  String _representation = 'owner';
  String? _selectedType;
  String? _error;
  bool _loading = true;
  bool _busy = false;
  int _loadGeneration = 0;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final generation = ++_loadGeneration;
    setState(() { _loading = true; _error = null; });
    try {
      final values = await Future.wait([_api.getOwnerCase(), _api.getOwnerHistory()]);
      if (!mounted || generation != _loadGeneration) return;
      final data = values[0]['data'];
      final catalogue = values[0]['document_types'];
      final history = values[1]['data'];
      setState(() {
        _caseData = data is Map ? Map<String, dynamic>.from(data) : null;
        _catalogue = catalogue is Map ? Map<String, dynamic>.from(catalogue) : {};
        _history = history is List ? history.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList() : [];
        _representation = _caseData?['representation_type']?.toString() ?? 'owner';
        final available = _availableTypes().keys.toList();
        _selectedType = available.isEmpty ? null : available.first;
        _loading = false;
      });
    } catch (error) {
      if (!mounted || generation != _loadGeneration) return;
      setState(() { _error = error.toString(); _loading = false; });
    }
  }

  Map<String, dynamic> _availableTypes() {
    final result = <String, dynamic>{};
    for (final entry in _catalogue.entries) {
      if (entry.value is! Map) continue;
      final item = Map<String, dynamic>.from(entry.value as Map);
      final requiredFor = item['required_for'];
      if (requiredFor is List && (requiredFor.contains(_representation) || entry.key == 'additional_supporting_document')) {
        result[entry.key] = item;
      }
    }
    return result;
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try { await action(); await _load(); }
    catch (error) { if (mounted) _toast(error.toString()); }
    finally { if (mounted) setState(() => _busy = false); }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ma vérification'),
        actions: [IconButton(onPressed: _load, icon: const Icon(Icons.refresh))],
      ),
      body: _loading ? const Center(child: CircularProgressIndicator())
        : _error != null ? _message(_error!, retry: _load)
        : _caseData == null ? _createForm()
        : _caseView(),
    );
  }

  Widget _createForm() => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      const Icon(Icons.verified_user_outlined, size: 52, color: AppColors.primary),
      const SizedBox(height: 12),
      Text('Vérifiez votre identité et votre droit de proposer des logements.',
        style: Theme.of(context).textTheme.titleMedium, textAlign: TextAlign.center),
      const SizedBox(height: 20),
      DropdownButtonFormField<String>(
        value: _representation,
        decoration: const InputDecoration(labelText: 'Votre qualité'),
        items: const [
          DropdownMenuItem(value: 'owner', child: Text('Je suis propriétaire du logement')),
          DropdownMenuItem(value: 'mandatary', child: Text('Je suis mandataire / gestionnaire autorisé')),
        ],
        onChanged: _busy ? null : (value) => setState(() => _representation = value ?? 'owner'),
      ),
      const SizedBox(height: 16),
      FilledButton(
        onPressed: _busy ? null : () => _run(() async {
          await _api.createOwnerCase(_representation);
        }),
        child: const Text('Créer mon dossier'),
      ),
      const SizedBox(height: 12),
      const Text('La vérification de l’identité est distincte de la vérification du droit de proposer le logement.'),
    ],
  );

  Widget _caseView() {
    final data = _caseData!;
    final status = data['status']?.toString() ?? '';
    final documents = _list(data['documents']);
    final corrections = _list(data['corrections']);
    final canEdit = status == 'draft' || status == 'correction_required';
    final canSubmit = status == 'draft';

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(padding: const EdgeInsets.all(16), children: [
        Card(child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(data['reference']?.toString() ?? 'Dossier', style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            _line('État du dossier', _label(status)),
            _line('Identité', _label(data['identity_status'])),
            _line('Droit de proposer', _label(data['authority_status'])),
            _line('Qualité', _representation == 'mandatary' ? 'Mandataire' : 'Propriétaire direct'),
            if (data['decision_reason'] != null) _line('Motif', data['decision_reason'].toString()),
          ]),
        )),
        const SizedBox(height: 12),
        if (canEdit) _uploadPanel(),
        _panel('Mes justificatifs', documents.isEmpty
          ? [const Text('Aucun justificatif envoyé.')]
          : documents.map((doc) => ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.description_outlined),
              title: Text(doc['document_type']?.toString() ?? 'Document'),
              subtitle: Text(_label(doc['scan_status']) + ' · ' + _label(doc['review_status'])),
              trailing: status == 'draft'
                  ? IconButton(
                      tooltip: 'Retirer du brouillon',
                      onPressed: _busy ? null : () => _run(() async {
                        await _api.removeOwnerDocument(
                          (data['id'] as num).toInt(),
                          (doc['id'] as num).toInt(),
                        );
                      }),
                      icon: const Icon(Icons.delete_outline),
                    )
                  : null,
            )).toList()),
        const SizedBox(height: 12),
        _panel('Demandes de correction', corrections.isEmpty
          ? [const Text('Aucune correction demandée.')]
          : corrections.map((item) => _correctionCard(item, documents)).toList()),
        const SizedBox(height: 12),
        _panel('Historique', _history.isEmpty
          ? [const Text('Aucun événement enregistré.')]
          : _history.map((event) => ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(_label(event['event_type'])),
              subtitle: Text((event['reason'] ?? '').toString() + '\n' + (event['created_at'] ?? '').toString()),
            )).toList()),
        if (status == 'resubmitted')
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text('Vos corrections ont été transmises. Le service de vérification va reprendre l’examen.'),
          ),
        if (status == 'rejected') ...[
          const SizedBox(height: 12),
          _newCasePanel(),
        ],
        if (canSubmit) ...[
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _busy ? null : () => _run(() async { await _api.submitOwnerCase((data['id'] as num).toInt()); }),
            child: const Text('Soumettre le dossier'),
          ),
        ],
        if (_busy) const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator())),
      ]),
    );
  }

  Widget _newCasePanel() => _panel('Soumettre un nouveau dossier', [
    DropdownButtonFormField<String>(
      value: _representation,
      decoration: const InputDecoration(labelText: 'Votre qualité'),
      items: const [
        DropdownMenuItem(value: 'owner', child: Text('Propriétaire direct')),
        DropdownMenuItem(value: 'mandatary', child: Text('Mandataire / gestionnaire autorisé')),
      ],
      onChanged: _busy ? null : (value) => setState(() => _representation = value ?? 'owner'),
    ),
    const SizedBox(height: 8),
    FilledButton(
      onPressed: _busy ? null : () => _run(() async {
        await _api.createOwnerCase(_representation);
      }),
      child: const Text('Créer un nouveau dossier'),
    ),
  ]);

  Widget _uploadPanel() {
    final types = _availableTypes();
    if (types.isEmpty) return const SizedBox.shrink();
    _selectedType ??= types.keys.first;
    return _panel('Ajouter un justificatif', [
      DropdownButtonFormField<String>(
        value: types.containsKey(_selectedType) ? _selectedType : types.keys.first,
        decoration: const InputDecoration(labelText: 'Type de justificatif'),
        items: types.entries.map((entry) => DropdownMenuItem(
          value: entry.key,
          child: Text((entry.value as Map)['label']?.toString() ?? entry.key),
        )).toList(),
        onChanged: _busy ? null : (value) => setState(() => _selectedType = value),
      ),
      const SizedBox(height: 10),
      OutlinedButton.icon(
        onPressed: _busy ? null : _pickAndUpload,
        icon: const Icon(Icons.upload_file_outlined),
        label: const Text('Choisir un fichier sécurisé'),
      ),
      const Text('Formats acceptés : JPEG, PNG ou PDF. Taille maximale : 5 Mo.'),
    ]);
  }

  Widget _correctionCard(Map<String, dynamic> item, List<Map<String, dynamic>> documents) {
    final open = item['status'] == 'open';
    final documentId = item['document_id'] is num ? (item['document_id'] as num).toInt() : null;
    final matches = documentId == null ? <Map<String, dynamic>>[] : documents.where((d) => d['id'] == documentId).toList();
    final original = matches.isEmpty ? null : matches.first;
    return Card(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(item['reason']?.toString() ?? 'Correction demandée', style: const TextStyle(fontWeight: FontWeight.w600)),
          if (item['expected_action'] != null) Text(item['expected_action'].toString()),
          Text('État : ' + _label(item['status'])),
          if (open && documentId != null)
            TextButton.icon(
              onPressed: _busy || original == null ? null : () => _pickAndUpload(replacesDocumentId: documentId, documentType: original['document_type']?.toString()),
              icon: const Icon(Icons.upload_file_outlined),
              label: const Text('Remplacer le justificatif'),
            ),
          if (open)
            TextButton(
              onPressed: _busy ? null : () => _respond(item),
              child: const Text('Envoyer ma réponse'),
            ),
          if (item['response_note'] != null) Text('Votre réponse : ' + item['response_note'].toString()),
        ]),
      ),
    );
  }

  Future<void> _pickAndUpload({int? replacesDocumentId, String? documentType}) async {
    final type = documentType ?? _selectedType;
    if (type == null || _caseData == null) return;
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['jpg', 'jpeg', 'png', 'pdf'],
    );
    if (file == null) return;
    if (file.size > 5 * 1024 * 1024) {
      _toast('Le fichier dépasse la taille maximale de 5 Mo.');
      return;
    }
    final bytes = await file.readAsBytes();
    if (bytes.lengthInBytes > 5 * 1024 * 1024) {
      _toast('Le fichier dépasse la taille maximale de 5 Mo.');
      return;
    }

    await _run(() async {
      await _api.uploadOwnerDocument(
        caseId: (_caseData!['id'] as num).toInt(),
        documentType: type,
        bytes: bytes,
        fileName: file.name,
        replacesDocumentId: replacesDocumentId,
      );
    });
  }

  Future<void> _respond(Map<String, dynamic> item) async {
    final note = TextEditingController();
    final value = await showDialog<String?>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Répondre à la correction'),
        content: TextField(controller: note, minLines: 2, maxLines: 4,
          decoration: const InputDecoration(labelText: 'Votre explication')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
          FilledButton(onPressed: () {
            if (note.text.trim().length < 3) return;
            Navigator.pop(context, note.text.trim());
          }, child: const Text('Envoyer')),
        ],
      ),
    );
    note.dispose();
    if (value == null || _caseData == null) return;
    await _run(() async {
      await _api.respondToCorrection(
        (_caseData!['id'] as num).toInt(),
        (item['id'] as num).toInt(),
        value,
      );
    });
  }

  Widget _message(String text, {VoidCallback? retry}) => Center(child: Padding(
    padding: const EdgeInsets.all(24),
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      Text(text, textAlign: TextAlign.center),
      if (retry != null) TextButton(onPressed: retry, child: const Text('Réessayer')),
    ]),
  ));

  Widget _panel(String title, List<Widget> children) => Card(
    child: Padding(padding: const EdgeInsets.all(14), child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [Text(title, style: const TextStyle(fontWeight: FontWeight.w700)), const SizedBox(height: 10), ...children],
    )),
  );

  Widget _line(String label, dynamic value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(children: [
      SizedBox(width: 145, child: Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12))),
      Expanded(child: Text(value?.toString() ?? '—')),
    ]),
  );

  List<Map<String, dynamic>> _list(dynamic value) => value is List
      ? value.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
      : <Map<String, dynamic>>[];

  String _label(dynamic value) {
    final raw = value?.toString() ?? '';
    return switch (raw) {
      'draft' => 'Brouillon', 'submitted' => 'Soumis', 'under_review' => 'En examen',
      'correction_required' => 'Correction demandée', 'resubmitted' => 'Nouvelle soumission',
      'approved' => 'Approuvé', 'rejected' => 'Rejeté', 'verified' => 'Vérifié',
      'not_established' => 'Non établi', 'pending' => 'En attente', 'clean' => 'Sain',
      'unavailable' => 'Analyse indisponible', 'infected' => 'Fichier infecté',
      'failed' => 'Échec analyse', 'accepted' => 'Accepté', 'insufficient' => 'Insuffisant',
      'replacement_required' => 'Remplacement requis', _ => raw.replaceAll('_', ' '),
    };
  }

  void _toast(String message) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}
