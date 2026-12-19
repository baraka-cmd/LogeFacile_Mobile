import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../routes/app_routes.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/sources/admin_marketplace_api.dart';
import '../widgets/admin_scaffold.dart';

class AdminKycScreen extends StatefulWidget {
  const AdminKycScreen({super.key});

  @override
  State<AdminKycScreen> createState() => _AdminKycScreenState();
}

class _AdminKycScreenState extends State<AdminKycScreen> {
  final _api = AdminMarketplaceApi();
  final _search = TextEditingController();
  List<Map<String, dynamic>> _submissions = [];
  Map<String, dynamic> _stats = {};
  String? _status;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final values = await Future.wait([
        _api.getKycSubmissions(search: _search.text, status: _status),
        _api.getKycStats(),
      ]);
      if (!mounted) return;
      setState(() {
        _submissions = values[0] as List<Map<String, dynamic>>;
        _stats = values[1] as Map<String, dynamic>;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AdminScaffold(
      title: 'Vérification KYC',
      subtitle: 'Dossiers vendeurs et justificatifs',
      currentRoute: AppRoutes.adminKyc,
      onNavigate: (route) {
        if (route.isNotEmpty) Navigator.of(context).pushNamed(route);
      },
      
      child: ColoredBox(
        color: AppColors.cream,
        child: Column(
          children: [
            _buildStats(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextField(
                controller: _search,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _load(),
                decoration: InputDecoration(
                  hintText: 'Référence, vendeur ou boutique',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: IconButton(
                    onPressed: _load,
                    icon: const Icon(Icons.search),
                  ),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            SizedBox(
              height: 42,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  _filter('Tous', null),
                  _filter('Soumis', 'submitted'),
                  _filter('En revue', 'under_review'),
                  _filter('À corriger', 'correction_requested'),
                  _filter('Vérifiés', 'verified'),
                  _filter('Refusés', 'rejected'),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Expanded(child: _buildList()),
          ],
        ),
      ),
    );
  }

  Widget _buildStats() {
    const keys = [
      ('total', 'Total'),
      ('submitted', 'Soumis'),
      ('under_review', 'En revue'),
      ('correction_requested', 'À corriger'),
    ];
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: keys.map((item) {
          return Expanded(
            child: Column(
              children: [
                Text(
                  '${_stats[item.$1] ?? '—'}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                Text(
                  item.$2,
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _filter(String label, String? status) {
    final selected = _status == status;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) {
          setState(() => _status = status);
          _load();
        },
      ),
    );
  }

  Widget _buildList() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return _KycMessage(
        message: _error!,
        action: 'Réessayer',
        onPressed: _load,
      );
    }
    if (_submissions.isEmpty) {
      return const _KycMessage(message: 'Aucun dossier KYC pour ces filtres.');
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        itemCount: _submissions.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final item = _submissions[index];
          final seller = _asMap(item['seller']);
          final store = _asMap(item['store']);
          return Card(
            margin: EdgeInsets.zero,
            color: Colors.white,
            child: ListTile(
              title: Text(
                store['shop_name'] as String? ?? 'Boutique',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                '${seller['name'] ?? 'Vendeur'} · ${item['reference'] ?? ''}\n'
                '${_statusLabel(item['status'])} · Version ${item['version'] ?? 1}',
                maxLines: 2,
              ),
              isThreeLine: true,
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context)
                  .pushNamed(
                    AppRoutes.adminKycDetail,
                    arguments: {'submission_id': item['id']},
                  )
                  .then((_) => _load()),
            ),
          );
        },
      ),
    );
  }
}

class AdminKycDetailScreen extends StatefulWidget {
  const AdminKycDetailScreen({super.key, required this.submissionId});

  final int submissionId;

  @override
  State<AdminKycDetailScreen> createState() => _AdminKycDetailScreenState();
}

class _AdminKycDetailScreenState extends State<AdminKycDetailScreen>
    with WidgetsBindingObserver {
  final _api = AdminMarketplaceApi();
  Map<String, dynamic>? _submission;
  List<Map<String, dynamic>> _history = [];
  String? _identityNumber;
  String? _error;
  bool _loading = true;
  bool _actionInProgress = false;
  File? _temporaryDocument;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _removeTemporaryDocument();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _removeTemporaryDocument();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final values = await Future.wait([
        _api.getKycSubmission(widget.submissionId),
        _api.getKycHistory(widget.submissionId),
      ]);
      if (!mounted) return;
      setState(() {
        _submission = values[0] as Map<String, dynamic>;
        _history = values[1] as List<Map<String, dynamic>>;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _submission ?? const <String, dynamic>{};
    final store = _asMap(data['store']);
    return AdminScaffold(
      title: 'Dossier KYC',
      subtitle: data['reference'] as String?,
      currentRoute: AppRoutes.adminKycDetail,
      onNavigate: (route) {
        if (route.isNotEmpty) Navigator.of(context).pushNamed(route);
      },
      onLogout: () {},
      child: ColoredBox(
        color: AppColors.cream,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
            ? _KycMessage(
                message: _error!,
                action: 'Réessayer',
                onPressed: _load,
              )
            : _buildDetails(data, store),
      ),
    );
  }

  Widget _buildDetails(Map<String, dynamic> data, Map<String, dynamic> store) {
    final seller = _asMap(data['seller']);
    final documents = (data['documents'] as List? ?? const [])
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
    final status = data['status'] as String? ?? '';
    final assigned = _asMap(data['assigned_to']);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _panel('Vendeur et boutique', [
          _detailLine('Vendeur', seller['name']),
          _detailLine('Email', seller['email']),
          _detailLine('Téléphone', seller['phone']),
          _detailLine('Boutique', store['shop_name']),
          _detailLine(
            'Adresse',
            [
              store['address'],
              store['city'],
              store['country'],
            ].whereType<String>().where((value) => value.isNotEmpty).join(', '),
          ),
          _detailLine('Référence', data['reference']),
          _detailLine('Version', data['version']),
          _detailLine('Statut', _statusLabel(status)),
          _detailLine('Agent responsable', assigned['name']),
          _detailLine('Soumis le', data['submitted_at']),
          _detailLine('Notes du vendeur', data['seller_notes']),
          _detailLine('Motif de décision', data['decision_reason']),
        ]),
        const SizedBox(height: 12),
        _panel(
          'Documents justificatifs',
          documents.isEmpty
              ? [const Text('Aucun document joint à cette version.')]
              : documents.map(_documentTile).toList(),
        ),
        if (documents.any((doc) => doc['document_number_masked'] != null)) ...[
          const SizedBox(height: 12),
          _panel('Numéro d’identité', [
            Text(_identityNumber ?? _maskedIdentity(documents)),
            const SizedBox(height: 8),
            if (_canViewSensitiveData)
              OutlinedButton.icon(
                onPressed: _identityNumber == null ? _revealIdentity : null,
                icon: const Icon(Icons.visibility_outlined),
                label: Text(
                  _identityNumber == null
                      ? 'Afficher le numéro complet'
                      : 'Consulté',
                ),
              ),
          ]),
        ],
        const SizedBox(height: 12),
        _panel(
          'Historique des décisions',
          _history.isEmpty
              ? [const Text('Aucune action enregistrée.')]
              : _history.map((event) {
                  final actor = _asMap(event['actor']);
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(_statusLabel(event['action'])),
                    subtitle: Text(
                      '${actor['name'] ?? 'Personnel'} · '
                      '${event['from_status'] ?? '—'} → ${event['to_status'] ?? '—'}\n'
                      '${event['reason'] ?? ''}\n${event['created_at'] ?? ''}',
                    ),
                    isThreeLine: true,
                    dense: true,
                  );
                }).toList(),
        ),
        const SizedBox(height: 16),
        if (!_isFinalStatus(status)) _buildActions(status),
      ],
    );
  }

  Widget _documentTile(Map<String, dynamic> document) {
    final isPdf = document['mime_type'] == 'application/pdf';
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        isPdf ? Icons.picture_as_pdf_outlined : Icons.image_outlined,
      ),
      title: Text(document['original_name'] as String? ?? 'Justificatif'),
      subtitle: Text(
        '${_statusLabel(document['document_type'])} · '
        '${document['file_size'] ?? 0} octets · Version ${document['version'] ?? 1}',
      ),
      trailing: const Icon(Icons.open_in_new),
      onTap: () => _openDocument(document, isPdf),
    );
  }

  Future<void> _openDocument(Map<String, dynamic> document, bool isPdf) async {
    final documentId = document['id'];
    if (documentId is! num) return;
    try {
      final bytes = await _api.getKycDocument(
        widget.submissionId,
        documentId.toInt(),
      );
      if (!mounted) return;
      if (isPdf) {
        await _openPdf(bytes, documentId.toInt());
      } else {
        await showDialog<void>(
          context: context,
          builder: (context) => Dialog.fullscreen(
            child: Scaffold(
              appBar: AppBar(
                title: Text(
                  document['original_name'] as String? ?? 'Justificatif',
                ),
                actions: [
                  IconButton(
                    tooltip: 'Fermer',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              body: InteractiveViewer(
                minScale: 0.5,
                maxScale: 5,
                child: Center(child: Image.memory(bytes, fit: BoxFit.contain)),
              ),
            ),
          ),
        );
      }
    } catch (error) {
      if (mounted) _showMessage('Impossible d’ouvrir le document : $error');
    }
  }

  Future<void> _openPdf(Uint8List bytes, int documentId) async {
    final directory = await getTemporaryDirectory();
    final file = File(
      '${directory.path}${Platform.pathSeparator}shoppro-kyc-${widget.submissionId}-$documentId.pdf',
    );
    await file.writeAsBytes(bytes, flush: true);
    _temporaryDocument = file;
    final result = await OpenFilex.open(file.path, type: 'application/pdf');
    if (result.type != ResultType.done && mounted) {
      _showMessage(
        'Aucun lecteur PDF compatible n’est disponible sur cet appareil.',
      );
      await _removeTemporaryDocument();
    }
  }

  Future<void> _removeTemporaryDocument() async {
    final file = _temporaryDocument;
    _temporaryDocument = null;
    if (file != null && await file.exists()) {
      try {
        await file.delete();
      } on FileSystemException catch (error) {
        debugPrint(
          'Nettoyage du justificatif KYC temporaire impossible : $error',
        );
      }
    }
  }

  String _maskedIdentity(List<Map<String, dynamic>> documents) {
    final identity = documents.firstWhere(
      (doc) => doc['document_type'] == 'identity',
      orElse: () => const {},
    );
    return identity['document_number_masked'] as String? ?? 'Numéro masqué';
  }

  Future<void> _revealIdentity() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Donnée personnelle sensible'),
        content: const Text(
          'L’accès au numéro complet sera journalisé. Confirmez uniquement si cette donnée est nécessaire à la vérification.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Continuer'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      final number = await _api.getIdentityNumber(widget.submissionId);
      if (mounted) setState(() => _identityNumber = number);
    } catch (error) {
      if (mounted) _showMessage('Accès refusé ou numéro indisponible : $error');
    }
  }

  Widget _buildActions(String status) {
    final actor = context.watch<AuthProvider>().user;
    final canReview = actor?.isAdmin == true ||
        actor?.permissions.contains('admin.kyc.review') == true;
    final canApprove = actor?.isAdmin == true ||
        actor?.permissions.contains('admin.kyc.approve') == true;
    final canReject = actor?.isAdmin == true ||
        actor?.permissions.contains('admin.kyc.reject') == true;
    final canClaim = status == 'submitted';
    final canDecide = status == 'under_review';
    final actions = <Widget>[
      if (canClaim && canReview)
        OutlinedButton.icon(
          onPressed: _actionInProgress
              ? null
              : () => _runAction(_api.claimKyc(widget.submissionId)),
          icon: const Icon(Icons.assignment_ind_outlined),
          label: const Text('Prendre en charge'),
        ),
      if (canDecide && canReview)
        OutlinedButton(
          onPressed: _actionInProgress
              ? null
              : () => _runReasonAction(
                    'Demander des corrections',
                    (reason) =>
                        _api.requestKycCorrection(widget.submissionId, reason),
                  ),
          child: const Text('Demander une correction'),
        ),
      if (canDecide && canReject)
        OutlinedButton(
          onPressed: _actionInProgress
              ? null
              : () => _runReasonAction(
                    'Refuser le dossier',
                    (reason) => _api.rejectKyc(widget.submissionId, reason),
                  ),
          style: OutlinedButton.styleFrom(foregroundColor: AppColors.error),
          child: const Text('Refuser'),
        ),
      if (canDecide && canApprove)
        FilledButton.icon(
          onPressed: _actionInProgress ? null : _approve,
          icon: const Icon(Icons.verified_outlined),
          label: const Text('Approuver'),
        ),
    ];
    if (actions.isEmpty) return const SizedBox.shrink();
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: actions,
    );
  }

  bool get _canViewSensitiveData {
    final actor = context.watch<AuthProvider>().user;
    return actor?.isAdmin == true ||
        actor?.permissions.contains('admin.kyc.view_sensitive') == true;
  }

  bool _isFinalStatus(String status) =>
      status == 'verified' || status == 'rejected';

  Future<void> _approve() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Approuver ce dossier ?'),
        content: const Text(
          'La boutique pourra être activée selon les autres conditions de publication.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Approuver'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await _runAction(_api.approveKyc(widget.submissionId));
    }
  }

  Future<void> _runReasonAction(
    String title,
    Future<void> Function(String) action,
  ) async {
    final controller = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          minLines: 2,
          maxLines: 4,
          decoration: const InputDecoration(
            hintText: 'Motif obligatoire (5 caractères minimum).',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () {
              final value = controller.text.trim();
              if (value.length < 5) return;
              Navigator.pop(context, value);
            },
            child: const Text('Confirmer'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (reason != null) await _runAction(action(reason));
  }

  Future<void> _runAction(Future<void> action) async {
    setState(() => _actionInProgress = true);
    try {
      await action;
      await _load();
      if (mounted) _showMessage('Dossier mis à jour.');
    } catch (error) {
      if (mounted) _showMessage('Action impossible : $error');
    } finally {
      if (mounted) setState(() => _actionInProgress = false);
    }
  }

  Widget _panel(String title, List<Widget> children) => Card(
    color: Colors.white,
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
          ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    ),
  );

  Widget _detailLine(String label, dynamic value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 130,
          child: Text(
            label,
            style: const TextStyle(color: AppColors.textSecondary),
          ),
        ),
        Expanded(child: Text(value == null || value == '' ? '—' : '$value')),
      ],
    ),
  );

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

Map<String, dynamic> _asMap(dynamic value) =>
    value is Map ? Map<String, dynamic>.from(value) : const {};

String _statusLabel(dynamic value) {
  switch (value) {
    case 'submitted':
      return 'Soumis';
    case 'under_review':
      return 'En cours d’examen';
    case 'correction_requested':
      return 'Correction demandée';
    case 'verified':
      return 'Vérifié';
    case 'rejected':
      return 'Refusé';
    case 'identity':
      return 'Pièce d’identité';
    case 'business_registration':
      return 'Enregistrement commercial';
    case 'tax_document':
      return 'Document fiscal';
    case 'claim':
      return 'Prise en charge';
    case 'request_correction':
      return 'Demande de correction';
    case 'approve':
      return 'Approbation';
    case 'reject':
      return 'Refus';
    default:
      return value?.toString() ?? '—';
  }
}

class _KycMessage extends StatelessWidget {
  const _KycMessage({required this.message, this.action, this.onPressed});

  final String message;
  final String? action;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message, textAlign: TextAlign.center),
          if (action != null) ...[
            const SizedBox(height: 12),
            TextButton(onPressed: onPressed, child: Text(action!)),
          ],
        ],
      ),
    ),
  );
}
