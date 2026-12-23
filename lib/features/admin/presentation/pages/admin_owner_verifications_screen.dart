import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../routes/app_routes.dart';
import '../../../shared/auth/presentation/providers/auth_provider.dart';
import '../../data/sources/admin_owner_verification_api.dart';
import '../widgets/admin_scaffold.dart';

class AdminOwnerVerificationsScreen extends StatefulWidget {
  const AdminOwnerVerificationsScreen({super.key});
  @override
  State<AdminOwnerVerificationsScreen> createState() =>
      _AdminOwnerVerificationsScreenState();
}

class _AdminOwnerVerificationsScreenState
    extends State<AdminOwnerVerificationsScreen> {
  final _api = AdminOwnerVerificationApi();
  final _search = TextEditingController();
  List<Map<String, dynamic>> _cases = [];
  Map<String, dynamic> _stats = {};
  String? _status;
  String? _identityStatus;
  String? _authorityStatus;
  int? _assignedTo;
  bool _unassigned = false;
  DateTimeRange? _submittedRange;
  List<Map<String, dynamic>> _agents = [];
  String? _error;
  bool _loading = true;
  bool _loadingMore = false;
  int _page = 1;
  int _lastPage = 1;
  int _loadGeneration = 0;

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

  Future<void> _load({bool loadMore = false}) async {
    if (loadMore && (_page >= _lastPage || _loadingMore)) return;
    final generation = ++_loadGeneration;
    if (loadMore) {
      setState(() {
        _page++;
        _loadingMore = true;
      });
    } else {
      setState(() {
        _page = 1;
        _loading = true;
        _loadingMore = false;
        _error = null;
      });
    }
    try {
      final casesFuture = _api.getAdminCases(
        page: _page,
        search: _search.text,
        status: _status,
        identityStatus: _identityStatus,
        authorityStatus: _authorityStatus,
        assignedTo: _assignedTo,
        unassigned: _unassigned,
        submittedFrom: _submittedRange?.start,
        submittedTo: _submittedRange?.end,
      );
      final statsFuture = _api.getAdminStats();
      final agentsFuture = _api.getAgents();
      final casesResponse = await casesFuture;
      final statsResponse = await statsFuture;
      final agentsResponse = await agentsFuture;
      if (!mounted || generation != _loadGeneration) return;
      final rows = casesResponse['data'];
      final pagination = casesResponse['pagination'];
      final items = rows is List
          ? rows
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList()
          : <Map<String, dynamic>>[];
      setState(() {
        _cases = loadMore ? [..._cases, ...items] : items;
        _lastPage = pagination is Map
            ? (pagination['last_page'] as num?)?.toInt() ?? 1
            : 1;
        _stats = statsResponse['data'] is Map
            ? Map<String, dynamic>.from(statsResponse['data'] as Map)
            : {};
        _agents = agentsResponse;
        _loading = false;
        _loadingMore = false;
      });
    } catch (error) {
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        if (loadMore) _page = (_page - 1).clamp(1, _lastPage).toInt();
        if (!loadMore || _cases.isEmpty) _error = error.toString();
        _loading = false;
        _loadingMore = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) => AdminScaffold(
    title: 'Vérification des propriétaires',
    subtitle: 'Dossiers immobiliers et justificatifs',
    currentRoute: AppRoutes.adminOwnerVerifications,
    onNavigate: (route) {
      if (route.isNotEmpty) Navigator.of(context).pushNamed(route);
    },
    child: ColoredBox(
      color: AppColors.cream,
      child: Column(
        children: [
          _statsBar(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _search,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _load(),
              decoration: InputDecoration(
                hintText: 'Nom, email ou référence',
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
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                _filter('Tous', null),
                _filter('Soumis', 'submitted'),
                _filter('En examen', 'under_review'),
                _filter('Correction', 'correction_required'),
                _filter('À reprendre', 'resubmitted'),
                _filter('Approuvés', 'approved'),
                _filter('Rejetés', 'rejected'),
              ],
            ),
          ),
          _advancedFilters(),
          Expanded(child: _list()),
        ],
      ),
    ),
  );

  Widget _statsBar() {
    const items = [
      ('total', 'Total'),
      ('submitted', 'Soumis'),
      ('under_review', 'En examen'),
      ('correction_required', 'Corrections'),
    ];
    final seconds = (_stats['average_processing_seconds'] as num?)?.toInt();
    final average = seconds == null
        ? '—'
        : seconds < 3600
        ? '${(seconds / 60).round()} min'
        : '${(seconds / 3600).toStringAsFixed(1)} h';
    final agents = _stats['by_agent'] is List
        ? (_stats['by_agent'] as List)
              .whereType<Map>()
              .map(
                (item) =>
                    '${item['agent_name'] ?? 'Agent'} : ${item['total'] ?? 0}',
              )
              .join(' · ')
        : '';
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
      child: Column(
        children: [
          Row(
            children: items
                .map(
                  (item) => Expanded(
                    child: Column(
                      children: [
                        Text(
                          (_stats[item.$1] ?? '—').toString(),
                          style: const TextStyle(
                            fontSize: 17,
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
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 8),
          Text(
            'Temps moyen : ${average} · Non attribués : ${_stats['unassigned'] ?? 0} · Reçus (30 j) : ${_stats['submitted_last_30_days'] ?? 0}',
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
          if (agents.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'Dossiers par agent : ${agents}',
              style: const TextStyle(
                fontSize: 10,
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }

  Widget _advancedFilters() => Padding(
    padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
    child: Column(
      children: [
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String?>(
                value: _identityStatus,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Identité',
                  isDense: true,
                ),
                items: const [
                  DropdownMenuItem(value: null, child: Text('Tous')),
                  DropdownMenuItem(value: 'pending', child: Text('En attente')),
                  DropdownMenuItem(value: 'verified', child: Text('Vérifiée')),
                  DropdownMenuItem(
                    value: 'not_established',
                    child: Text('Non établie'),
                  ),
                ],
                onChanged: (value) {
                  setState(() => _identityStatus = value);
                  _load();
                },
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: DropdownButtonFormField<String?>(
                value: _authorityStatus,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Droit immobilier',
                  isDense: true,
                ),
                items: const [
                  DropdownMenuItem(value: null, child: Text('Tous')),
                  DropdownMenuItem(value: 'pending', child: Text('En attente')),
                  DropdownMenuItem(value: 'verified', child: Text('Vérifié')),
                  DropdownMenuItem(
                    value: 'not_established',
                    child: Text('Non établi'),
                  ),
                ],
                onChanged: (value) {
                  setState(() => _authorityStatus = value);
                  _load();
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<int>(
                value: _unassigned ? -1 : _assignedTo,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Agent responsable',
                  isDense: true,
                ),
                items: [
                  const DropdownMenuItem(
                    value: null,
                    child: Text('Tous les agents'),
                  ),
                  const DropdownMenuItem(
                    value: -1,
                    child: Text('Non attribués'),
                  ),
                  ..._agents.map(
                    (agent) => DropdownMenuItem(
                      value: (agent['id'] as num).toInt(),
                      child: Text(
                        (agent['name'] ?? agent['email'] ?? 'Agent').toString(),
                      ),
                    ),
                  ),
                ],
                onChanged: (value) {
                  setState(() {
                    _unassigned = value == -1;
                    _assignedTo = value == null || value == -1 ? null : value;
                  });
                  _load();
                },
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: _chooseDateRange,
              icon: const Icon(Icons.date_range, size: 18),
              label: Text(
                _submittedRange == null ? 'Période' : 'Dates choisies',
              ),
            ),
            if (_submittedRange != null)
              IconButton(
                tooltip: 'Effacer la période',
                onPressed: () {
                  setState(() => _submittedRange = null);
                  _load();
                },
                icon: const Icon(Icons.close),
              ),
          ],
        ),
      ],
    ),
  );

  Future<void> _chooseDateRange() async {
    final now = DateTime.now();
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 1),
      initialDateRange: _submittedRange,
    );
    if (range == null) return;
    setState(() => _submittedRange = range);
    _load();
  }

  Widget _filter(String label, String? value) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
    child: ChoiceChip(
      label: Text(label),
      selected: _status == value,
      onSelected: (_) {
        setState(() => _status = value);
        _load();
      },
    ),
  );

  Widget _list() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null && _cases.isEmpty)
      return _Message(_error!, onRetry: _load);
    if (_cases.isEmpty)
      return const _Message('Aucun dossier pour ces filtres.');
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _cases.length + (_page < _lastPage ? 1 : 0),
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          if (index == _cases.length) {
            return Center(
              child: TextButton(
                onPressed: _loadingMore ? null : () => _load(loadMore: true),
                child: Text(_loadingMore ? 'Chargement…' : 'Charger plus'),
              ),
            );
          }
          final item = _cases[index];
          final owner = _map(item['owner']);
          final agent = _map(item['assigned_agent']);
          final subtitle =
              (item['reference'] ?? '').toString() +
              ' · ' +
              _label(item['status']) +
              '\nIdentité : ' +
              _label(item['identity_status']) +
              ' · Droit : ' +
              _label(item['authority_status']) +
              '\nAgent : ' +
              (agent['name']?.toString() ?? 'Non attribué') +
              '\nAnnonces : ' +
              (owner['listings_count'] ?? 0).toString() +
              ' · Activité : ' +
              _formatDate(item['last_activity_at']);
          return Card(
            color: Colors.white,
            child: ListTile(
              title: Text(
                owner['name']?.toString() ?? 'Propriétaire',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(subtitle),
              isThreeLine: true,
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context)
                  .pushNamed(
                    AppRoutes.adminOwnerVerificationDetail,
                    arguments: {'case_id': (item['id'] as num).toInt()},
                  )
                  .then((_) => _load()),
            ),
          );
        },
      ),
    );
  }
}

class AdminOwnerVerificationDetailScreen extends StatefulWidget {
  const AdminOwnerVerificationDetailScreen({super.key, required this.caseId});
  final int caseId;
  @override
  State<AdminOwnerVerificationDetailScreen> createState() =>
      _AdminOwnerVerificationDetailScreenState();
}

class _AdminOwnerVerificationDetailScreenState
    extends State<AdminOwnerVerificationDetailScreen> {
  final _api = AdminOwnerVerificationApi();
  Map<String, dynamic>? _data;
  List<Map<String, dynamic>> _events = [];
  String? _error;
  bool _loading = true;
  bool _busy = false;
  int _loadGeneration = 0;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final generation = ++_loadGeneration;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final values = await Future.wait([
        _api.getAdminCase(widget.caseId),
        _can('admin.owners.verification.history.view')
            ? _api.getAdminHistory(widget.caseId)
            : Future.value(<String, dynamic>{'data': <dynamic>[]}),
      ]);
      if (!mounted || generation != _loadGeneration) return;
      final events = values[1]['data'];
      setState(() {
        _data = values[0]['data'] is Map
            ? Map<String, dynamic>.from(values[0]['data'] as Map)
            : null;
        _events = events is List
            ? events
                  .whereType<Map>()
                  .map((e) => Map<String, dynamic>.from(e))
                  .toList()
            : [];
        _loading = false;
      });
    } catch (error) {
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  bool _can(String permission) {
    final user = context.read<AuthProvider>().user;
    return user?.isAdmin == true ||
        user?.permissions.contains(permission) == true;
  }

  Future<void> _perform(Future<Map<String, dynamic>> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
      await _load();
      if (mounted) _toast('Opération enregistrée.');
    } catch (error) {
      if (mounted) _toast(error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _data ?? const <String, dynamic>{};
    return AdminScaffold(
      title: 'Dossier immobilier',
      subtitle: data['reference']?.toString(),
      currentRoute: AppRoutes.adminOwnerVerificationDetail,
      onNavigate: (route) {
        if (route.isNotEmpty) Navigator.of(context).pushNamed(route);
      },
      child: ColoredBox(
        color: AppColors.cream,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
            ? _Message(_error!, onRetry: _load)
            : _details(data),
      ),
    );
  }

  Widget _details(Map<String, dynamic> data) {
    final owner = _map(data['owner']);
    final agent = _map(data['assigned_agent']);
    final docs = _list(data['documents']);
    final corrections = _list(data['corrections']);
    final quality = data['representation_type'] == 'mandatary'
        ? 'Mandataire'
        : 'Propriétaire direct';
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _panel('Profil du propriétaire', [
          _line('Nom', owner['name']),
          _line('Email', owner['email']),
          _line('Téléphone', owner['phone']),
          _line('État du compte', owner['account_status']),
          _line('Identifiant', owner['id']),
          _line('Agent', agent['name'] ?? 'Non attribué'),
          _line('Nombre d’annonces', owner['listings_count']),
          _line('Dernière activité', _formatDate(data['last_activity_at'])),
          _line('Qualité déclarée', quality),
        ]),
        const SizedBox(height: 12),
        _panel('Résultats distincts', [
          _line('Identité', _label(data['identity_status'])),
          _line(
            'Droit de proposer un logement',
            _label(data['authority_status']),
          ),
          _line('Dossier', _label(data['status'])),
          if (data['decision_reason'] != null)
            _line('Motif', data['decision_reason']),
        ]),
        const SizedBox(height: 12),
        _panel(
          'Justificatifs',
          docs.isEmpty
              ? <Widget>[const Text('Aucun justificatif.')]
              : docs.map<Widget>(_document).toList(),
        ),
        const SizedBox(height: 12),
        _panel(
          'Demandes de correction',
          corrections.isEmpty
              ? <Widget>[const Text('Aucune demande.')]
              : corrections
                    .map<Widget>(
                      (item) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(item['reason']?.toString() ?? 'Correction'),
                        subtitle: Text(
                          (item['category'] ?? '').toString() +
                              ' · ' +
                              (item['status'] ?? '').toString() +
                              '\n' +
                              (item['expected_action'] ?? '').toString() +
                              '\n' +
                              (item['response_note'] ?? '').toString(),
                        ),
                        isThreeLine: true,
                      ),
                    )
                    .toList(),
        ),
        const SizedBox(height: 12),
        _panel(
          'Historique append-only',
          !_can('admin.owners.verification.history.view')
              ? [
                  const Text(
                    'Votre rôle ne permet pas de consulter l’historique détaillé.',
                  ),
                ]
              : (_events.isEmpty
                    ? [const Text('Aucun événement.')]
                    : _events
                          .map<Widget>(
                            (event) => ListTile(
                              contentPadding: EdgeInsets.zero,
                              dense: true,
                              title: Text(_label(event['event_type'])),
                              subtitle: Text(
                                (_map(event['actor'])['name'] ?? 'Système')
                                        .toString() +
                                    ' · ' +
                                    (event['from_status'] ?? '—').toString() +
                                    ' → ' +
                                    (event['to_status'] ?? '—').toString() +
                                    '\n' +
                                    (event['reason'] ?? '').toString() +
                                    '\n' +
                                    (event['created_at'] ?? '').toString(),
                              ),
                            ),
                          )
                          .toList()),
        ),
      ],
    );
  }

  Widget _document(Map<String, dynamic> doc) {
    final canAccess = doc['access_available'] == true;
    final status = _data?['status']?.toString() ?? '';
    final user = context.watch<AuthProvider>().user;
    final assignedAgent = _map(_data?['assigned_agent']);
    final isAssignedToMe = assignedAgent['id'] == user?.id;
    final canReview =
        status == 'under_review' &&
        _can('admin.owners.verification.review') &&
        (isAssignedToMe || user?.isAdmin == true);

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.description_outlined),
      title: Text(
        doc['original_filename']?.toString() ?? _label(doc['document_type']),
      ),
      subtitle: Text(
        '${_label(doc['scan_status'])} · ${_label(doc['review_status'])}',
      ),
      trailing: Wrap(
        children: [
          if (canAccess)
            IconButton(
              tooltip: 'Consulter le justificatif',
              onPressed: () => _openDocument(doc),
              icon: const Icon(Icons.visibility_outlined),
            ),
          if (canAccess && canReview)
            PopupMenuButton<String>(
              tooltip: 'Examiner le document',
              onSelected: (value) => _reviewDocument(doc, value),
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'accepted', child: Text('Accepter')),
                PopupMenuItem(
                  value: 'insufficient',
                  child: Text('Insuffisant'),
                ),
                PopupMenuItem(
                  value: 'replacement_required',
                  child: Text('Demander un remplacement'),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _actions(Map<String, dynamic> data) {
    final status = data['status']?.toString() ?? '';
    final user = context.watch<AuthProvider>().user;
    final agent = _map(data['assigned_agent']);
    final mine = agent['id'] == user?.id;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (_busy)
          const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        if (!['approved', 'rejected', 'withdrawn'].contains(status) &&
            _can('admin.owners.verification.assign'))
          OutlinedButton(
            onPressed: _assignAgent,
            child: Text(
              mine ? 'Gérer l’affectation' : 'Attribuer / réattribuer',
            ),
          ),
        if (['submitted', 'resubmitted'].contains(status) &&
            _can('admin.owners.verification.review') &&
            (mine ||
                (agent['id'] == null &&
                    _can('admin.owners.verification.assign')) ||
                user?.isAdmin == true))
          FilledButton(
            onPressed: () => _perform(() => _api.startReview(widget.caseId)),
            child: const Text('Commencer l’examen'),
          ),
        if (status == 'under_review' &&
            _can('admin.owners.verification.correct') &&
            (mine || user?.isAdmin == true))
          OutlinedButton(
            onPressed: _requestCorrection,
            child: const Text('Demander une correction'),
          ),
        if (status == 'under_review' &&
            _can('admin.owners.verification.approve') &&
            (mine || user?.isAdmin == true))
          FilledButton(
            onPressed: _confirmApprove,
            child: const Text('Approuver'),
          ),
        if (status == 'under_review' &&
            _can('admin.owners.verification.reject') &&
            (mine || user?.isAdmin == true))
          OutlinedButton(
            onPressed: _confirmReject,
            child: const Text('Rejeter'),
          ),
        if (status == 'approved' && _can('admin.owners.verification.reverify'))
          OutlinedButton(
            onPressed: _requestReverification,
            child: const Text('Demander une nouvelle vérification'),
          ),
      ],
    );
  }

  Future<void> _requestReverification() async {
    final controller = TextEditingController();
    final reason = await showDialog<String?>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Nouvelle vérification'),
        content: TextField(
          controller: controller,
          minLines: 2,
          maxLines: 4,
          decoration: const InputDecoration(
            labelText: 'Motif obligatoire',
            hintText: 'Ex. changement de situation ou réexamen nécessaire',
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
              if (value.length >= 5) Navigator.pop(context, value);
            },
            child: const Text('Créer le nouveau dossier'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (reason == null || reason.trim().length < 5) return;

    setState(() => _busy = true);
    try {
      final response = await _api.requestReverification(
        widget.caseId,
        reason.trim(),
      );
      final data = response['data'];
      final newCaseId = data is Map ? (data['id'] as num?)?.toInt() : null;
      if (!mounted) return;
      if (newCaseId == null)
        throw Exception(
          'Le nouveau dossier n’a pas été retourné par le serveur.',
        );
      Navigator.pushReplacementNamed(
        context,
        AppRoutes.adminOwnerVerificationDetail,
        arguments: {'case_id': newCaseId},
      );
    } catch (error) {
      if (mounted) _toast(error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _assignAgent() async {
    try {
      final agents = await _api.getAgents();
      if (!mounted) return;
      final current = _map(_data?['assigned_agent']);
      int? selected = current['id'] is num
          ? (current['id'] as num).toInt()
          : null;
      final result = await showDialog<Map<String, dynamic>?>(
        context: context,
        builder: (context) => StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: const Text('Affectation du dossier'),
            content: DropdownButtonFormField<int?>(
              value: selected,
              decoration: const InputDecoration(labelText: 'Agent responsable'),
              items: [
                const DropdownMenuItem<int?>(
                  value: null,
                  child: Text('Retirer l’affectation'),
                ),
                ...agents.map(
                  (agent) => DropdownMenuItem<int?>(
                    value: (agent['id'] as num).toInt(),
                    child: Text(
                      (agent['name'] ?? agent['email'] ?? 'Agent').toString(),
                    ),
                  ),
                ),
              ],
              onChanged: (value) => setDialogState(() => selected = value),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Annuler'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, {'id': selected}),
                child: const Text('Enregistrer'),
              ),
            ],
          ),
        ),
      );
      if (result == null) return;
      final id = result['id'] as int?;
      await _perform(() => _api.assignAgent(widget.caseId, id));
    } catch (error) {
      if (mounted) _toast(error.toString());
    }
  }

  Future<void> _reviewDocument(Map<String, dynamic> doc, String status) async {
    final controller = TextEditingController();
    final reason = await showDialog<String?>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Examiner le justificatif'),
        content: TextField(
          controller: controller,
          minLines: 2,
          maxLines: 4,
          decoration: InputDecoration(
            labelText: status == 'accepted'
                ? 'Commentaire facultatif'
                : 'Motif obligatoire',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () {
              if (status != 'accepted' && controller.text.trim().length < 5)
                return;
              Navigator.pop(context, controller.text.trim());
            },
            child: const Text('Confirmer'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (reason == null) return;
    await _perform(
      () => _api.reviewDocument(
        widget.caseId,
        (doc['id'] as num).toInt(),
        status: status,
        reason: reason,
      ),
    );
  }

  Future<void> _requestCorrection() async {
    final reason = TextEditingController();
    final expected = TextEditingController();
    final docs = _list(_data?['documents']);
    int? selectedId;
    final result = await showDialog<Map<String, dynamic>?>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Demander une correction'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<int?>(
                  value: selectedId,
                  decoration: const InputDecoration(
                    labelText: 'Document concerné',
                  ),
                  items: [
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text('Demande générale'),
                    ),
                    ...docs.map(
                      (doc) => DropdownMenuItem<int?>(
                        value: (doc['id'] as num).toInt(),
                        child: Text(doc['document_type'].toString()),
                      ),
                    ),
                  ],
                  onChanged: (value) =>
                      setDialogState(() => selectedId = value),
                ),
                TextField(
                  controller: reason,
                  minLines: 2,
                  maxLines: 4,
                  decoration: const InputDecoration(labelText: 'Motif'),
                ),
                TextField(
                  controller: expected,
                  minLines: 2,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Action attendue',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () {
                if (reason.text.trim().length < 5) return;
                Navigator.pop(context, {
                  'id': selectedId,
                  'reason': reason.text.trim(),
                  'expected': expected.text.trim(),
                });
              },
              child: const Text('Envoyer'),
            ),
          ],
        ),
      ),
    );
    if (result == null) return;
    await _perform(
      () => _api.requestCorrection(
        widget.caseId,
        category: result['id'] == null ? 'general' : 'document',
        reason: result['reason'] as String,
        expectedAction: result['expected'] as String,
        documentId: result['id'] as int?,
      ),
    );
  }

  Future<void> _confirmApprove() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Approuver ce dossier ?'),
        content: const Text(
          'Le serveur vérifiera à nouveau les documents, l’identité et le droit de proposer le logement.',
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
    if (ok == true) await _perform(() => _api.approve(widget.caseId));
  }

  Future<void> _confirmReject() async {
    final controller = TextEditingController();
    final reason = await showDialog<String?>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Rejeter le dossier'),
        content: TextField(
          controller: controller,
          minLines: 2,
          maxLines: 4,
          decoration: const InputDecoration(labelText: 'Motif obligatoire'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () {
              if (controller.text.trim().length < 5) return;
              Navigator.pop(context, controller.text.trim());
            },
            child: const Text('Confirmer le rejet'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (reason != null)
      await _perform(() => _api.reject(widget.caseId, reason));
  }

  Future<void> _openDocument(Map<String, dynamic> doc) async {
    try {
      final bytes = await _api.getDocumentBytes(
        widget.caseId,
        (doc['id'] as num).toInt(),
      );
      if (!mounted) return;
      if (doc['mime_type'] == 'application/pdf') {
        await Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) => _OwnerVerificationPdfViewer(
              bytes: bytes,
              documentId: (doc['id'] as num).toInt(),
              title: doc['original_filename']?.toString() ?? 'Justificatif',
            ),
          ),
        );
      } else {
        await showDialog<void>(
          context: context,
          builder: (context) => Dialog.fullscreen(
            child: Scaffold(
              appBar: AppBar(
                title: Text(
                  doc['original_filename']?.toString() ?? 'Justificatif',
                ),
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
      if (mounted) _toast(error.toString());
    }
  }

  void _toast(String message) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(message)));
}

class _OwnerVerificationPdfViewer extends StatelessWidget {
  const _OwnerVerificationPdfViewer({
    required this.bytes,
    required this.documentId,
    required this.title,
  });

  final Uint8List bytes;
  final int documentId;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: PdfViewer.data(
        bytes,
        sourceName: 'owner-verification-document-$documentId',
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.message, {this.onRetry});
  final String message;
  final VoidCallback? onRetry;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message, textAlign: TextAlign.center),
          if (onRetry != null)
            TextButton(onPressed: onRetry, child: const Text('Réessayer')),
        ],
      ),
    ),
  );
}

Map<String, dynamic> _map(dynamic value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};
List<Map<String, dynamic>> _list(dynamic value) => value is List
    ? value.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
    : [];

Widget _panel(String title, List<Widget> children) => Card(
  color: Colors.white,
  child: Padding(
    padding: const EdgeInsets.all(14),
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

Widget _line(String label, dynamic value) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 3),
  child: Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SizedBox(
        width: 125,
        child: Text(
          label,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
        ),
      ),
      Expanded(
        child: Text(
          value?.toString().isNotEmpty == true ? value.toString() : '—',
          style: const TextStyle(fontSize: 12),
        ),
      ),
    ],
  ),
);

String _formatDate(dynamic value) {
  final parsed = DateTime.tryParse(value?.toString() ?? '');
  if (parsed == null) return '—';
  final local = parsed.toLocal();
  return '${local.day.toString().padLeft(2, '0')}/${local.month.toString().padLeft(2, '0')}/${local.year}';
}

String _label(dynamic value) {
  final raw = value?.toString() ?? '';
  return switch (raw) {
    'draft' => 'Brouillon',
    'submitted' => 'Soumis',
    'under_review' => 'En examen',
    'correction_required' => 'Correction demandée',
    'resubmitted' => 'Nouvelle soumission',
    'approved' => 'Approuvé',
    'rejected' => 'Rejeté',
    'withdrawn' => 'Retiré',
    'verified' => 'Vérifié',
    'not_established' => 'Non établi',
    'pending' => 'En attente',
    'clean' => 'Sain',
    'unavailable' => 'Analyse indisponible',
    'infected' => 'Fichier infecté',
    'failed' => 'Échec analyse',
    'accepted' => 'Accepté',
    'insufficient' => 'Insuffisant',
    'replacement_required' => 'Remplacement requis',
    'case_created' => 'Dossier créé',
    'case_submitted' => 'Dossier soumis',
    'case_assigned' => 'Dossier attribué',
    'review_started' => 'Examen commencé',
    'document_uploaded' => 'Document envoyé',
    'document_reviewed' => 'Document examiné',
    'correction_requested' => 'Correction demandée',
    'corrections_resubmitted' => 'Corrections soumises',
    'case_approved' => 'Dossier approuvé',
    'case_rejected' => 'Dossier rejeté',
    _ => raw.isEmpty ? '—' : raw.replaceAll('_', ' '),
  };
}
