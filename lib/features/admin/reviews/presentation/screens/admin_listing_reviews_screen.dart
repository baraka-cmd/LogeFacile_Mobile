import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../routes/app_routes.dart';
import '../../../../auth/presentation/providers/auth_provider.dart';
import '../../../presentation/widgets/admin_scaffold.dart';
import '../providers/admin_listing_review_provider.dart';
import '../../data/models/admin_listing_review_model.dart';

class AdminListingReviewsScreen extends StatefulWidget {
  const AdminListingReviewsScreen({super.key, this.initialTab = 0});
  final int initialTab;

  @override
  State<AdminListingReviewsScreen> createState() => _AdminListingReviewsScreenState();
}

class _AdminListingReviewsScreenState extends State<AdminListingReviewsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  final _search = TextEditingController();
  final _listingId = TextEditingController();
  final _ownerId = TextEditingController();
  DateTimeRange? _dateRange;
  String _publication = '';
  String _reportStatus = '';
  String _ratingBucket = '';
  String _reported = '';
  String _period = '';

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this, initialIndex: widget.initialTab.clamp(0, 1));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadReviews();
      _loadReports();
    });
  }

  @override
  void dispose() {
    _tabs.dispose();
    _search.dispose();
    _listingId.dispose();
    _ownerId.dispose();
    super.dispose();
  }

  void _loadReviews([int page = 1]) {
    context.read<AdminListingReviewProvider>().loadReviews(
      search: _search.text, publicationStatus: _publication,
      reportStatus: _reportStatus, ratingBucket: _ratingBucket,
      reported: _reported, period: _dateRange == null ? _period : 'custom',
      listingId: int.tryParse(_listingId.text.trim()),
      ownerId: int.tryParse(_ownerId.text.trim()),
      dateFrom: _dateRange?.start.toIso8601String().substring(0, 10) ?? '',
      dateTo: _dateRange?.end.toIso8601String().substring(0, 10) ?? '',
      targetPage: page,
    );
  }

  void _loadReports([int page = 1]) {
    context.read<AdminListingReviewProvider>().loadReports(
      search: _search.text, status: _reportStatus,
      listingId: int.tryParse(_listingId.text.trim()),
      ownerId: int.tryParse(_ownerId.text.trim()),
      dateFrom: _dateRange?.start.toIso8601String().substring(0, 10) ?? '',
      dateTo: _dateRange?.end.toIso8601String().substring(0, 10) ?? '',
      targetPage: page,
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    return AdminScaffold(
      title: 'Avis immobiliers',
      subtitle: 'Réputation des logements et modération',
      currentRoute: widget.initialTab == 1 ? AppRoutes.adminListingReviewReports : AppRoutes.adminListingReviews,
      adminName: user?.name ?? 'Administration',
      adminEmail: user?.email ?? '',
      adminAvatar: user?.avatar,
      onNavigate: (route) => Navigator.of(context).pushNamed(route),
      child: Column(children: [
        Material(
          color: Theme.of(context).colorScheme.surface,
          child: TabBar(controller: _tabs, tabs: const [
            Tab(icon: Icon(Icons.star_outline), text: 'Tous les avis'),
            Tab(icon: Icon(Icons.flag_outlined), text: 'Signalements'),
          ]),
        ),
        Expanded(child: TabBarView(controller: _tabs, children: [_reviewsTab(), _reportsTab()])),
      ]),
    );
  }

  Widget _reviewsTab() {
    return Consumer<AdminListingReviewProvider>(builder: (context, provider, _) {
      return Column(children: [
        _statistics(provider.statistics),
        _filters(provider, reports: false),
        Expanded(child: provider.loading && provider.reviews.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : provider.error != null && provider.reviews.isEmpty
                ? _error(provider.error!, () => _loadReviews())
                : provider.reviews.isEmpty
                    ? const Center(child: Text('Aucun avis immobilier trouvé.'))
                    : RefreshIndicator(
                        onRefresh: () async => _loadReviews(provider.page),
                        child: ListView.builder(
                          padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                          itemCount: provider.reviews.length + 1,
                          itemBuilder: (context, index) {
                            if (index == provider.reviews.length) {
                              return _pagination(provider.page, provider.lastPage, _loadReviews);
                            }
                            return _reviewCard(provider.reviews[index]);
                          },
                        ),
                      )),
      ]);
    });
  }

  Widget _reportsTab() {
    return Consumer<AdminListingReviewProvider>(builder: (context, provider, _) {
      return Column(children: [
        _reportStatistics(provider.reportStatistics),
        _filters(provider, reports: true),
        Expanded(child: provider.loading && provider.reports.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : provider.error != null && provider.reports.isEmpty
                ? _error(provider.error!, () => _loadReports())
                : provider.reports.isEmpty
                    ? const Center(child: Text('Aucun signalement pour ces filtres.'))
                    : RefreshIndicator(
                        onRefresh: () async => _loadReports(provider.reportPage),
                        child: ListView.builder(
                          padding: const EdgeInsets.all(12),
                          itemCount: provider.reports.length + 1,
                          itemBuilder: (context, index) {
                            if (index == provider.reports.length) {
                              return _pagination(provider.reportPage, provider.reportLastPage, _loadReports);
                            }
                            return _reportCard(provider.reports[index]);
                          },
                        ),
                      )),
      ]);
    });
  }

  Widget _reportStatistics(Map<String, dynamic> values) {
    int value(String key) => values[key] is num ? (values[key] as num).toInt() : 0;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 2),
      child: Wrap(spacing: 8, runSpacing: 8, children: [
        _stat('Nouveaux', value('new_reports')),
        _stat('En cours', value('under_review_reports')),
        _stat('Résolus', value('resolved_reports')),
        _stat('Rejetés', value('dismissed_reports')),
        _stat('Escaladés', value('escalated_reports')),
      ]),
    );
  }

  Widget _statistics(Map<String, dynamic> values) {
    int value(String key) => values[key] is num ? (values[key] as num).toInt() : 0;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 2),
      child: Wrap(spacing: 8, runSpacing: 8, children: [
        _stat('Avis', value('total_reviews')),
        _stat('Publiés', value('published_reviews')),
        _stat('Masqués', value('hidden_reviews')),
        _stat('Signalés', value('reported_reviews')),
        _stat('À traiter', value('open_reports')),
        _stat('Négatifs', value('negative_reviews')),
      ]),
    );
  }

  Widget _stat(String label, int value) => Container(
    constraints: const BoxConstraints(minWidth: 94),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(value.toString(), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
      Text(label, style: Theme.of(context).textTheme.labelSmall),
    ]),
  );

  Widget _filters(AdminListingReviewProvider provider, {required bool reports}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: Column(children: [
        TextField(
          controller: _search,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => reports ? _loadReports() : _loadReviews(),
          decoration: InputDecoration(
            hintText: 'Rechercher un commentaire, un logement…',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: IconButton(
              tooltip: 'Rechercher',
              onPressed: () => reports ? _loadReports() : _loadReviews(),
              icon: const Icon(Icons.arrow_forward),
            ),
            border: const OutlineInputBorder(), isDense: true,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          if (!reports) _filter<String>(
            value: _publication, label: 'Publication',
            items: const {'': 'Tous', 'published': 'Publiés', 'hidden': 'Masqués', 'pending': 'En attente'},
            onChanged: (v) { setState(() => _publication = v); _loadReviews(); },
          ),
          _filter<String>(
            value: _reportStatus, label: 'Signalement',
            items: const {'': 'Tous', 'open': 'Nouveaux', 'under_review': 'En examen', 'resolved': 'Résolus', 'dismissed': 'Rejetés', 'escalated': 'Escaladés'},
            onChanged: (v) { setState(() => _reportStatus = v); reports ? _loadReports() : _loadReviews(); },
          ),
          if (!reports) _filter<String>(
            value: _ratingBucket, label: 'Note',
            items: const {'': 'Toutes les notes', 'negative': 'Négatifs (1–2)', 'neutral': 'Neutres (3)', 'positive': 'Positifs (4–5)'},
            onChanged: (v) { setState(() => _ratingBucket = v); _loadReviews(); },
          ),
          if (!reports) _filter<String>(
            value: _reported, label: 'Signalés',
            items: const {'': 'Tous', '1': 'Signalés', '0': 'Non signalés'},
            onChanged: (v) { setState(() => _reported = v); _loadReviews(); },
          ),
          if (!reports) _filter<String>(
            value: _period, label: 'Période',
            items: const {'': 'Toutes les dates', 'today': 'Aujourd’hui', 'week': 'Cette semaine', 'month': 'Ce mois'},
            onChanged: (v) { setState(() => _period = v); _loadReviews(); },
          ),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
            child: TextField(
              controller: _listingId,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'ID logement',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              onSubmitted: (_) => reports ? _loadReports() : _loadReviews(),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _ownerId,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'ID propriétaire',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              onSubmitted: (_) => reports ? _loadReports() : _loadReviews(),
            ),
          ),
          IconButton(
            tooltip: 'Appliquer les filtres',
            onPressed: () => reports ? _loadReports() : _loadReviews(),
            icon: const Icon(Icons.filter_alt),
          ),
        ]),
        const SizedBox(height: 4),
        Wrap(spacing: 8, children: [
          OutlinedButton.icon(
            onPressed: () async {
              final now = DateTime.now();
              final selected = await showDateRangePicker(
                context: context,
                firstDate: DateTime(2020),
                lastDate: DateTime(now.year + 1),
                initialDateRange: _dateRange,
              );
              if (selected != null) {
                setState(() {
                  _dateRange = selected;
                  _period = 'custom';
                });
                reports ? _loadReports() : _loadReviews();
              }
            },
            icon: const Icon(Icons.date_range),
            label: Text(_dateRange == null
                ? 'Période personnalisée'
                : '${_dateRange!.start.toIso8601String().substring(0, 10)} → ${_dateRange!.end.toIso8601String().substring(0, 10)}'),
          ),
          if (_dateRange != null)
            TextButton(
              onPressed: () {
                setState(() {
                  _dateRange = null;
                  _period = '';
                });
                reports ? _loadReports() : _loadReviews();
              },
              child: const Text('Effacer'),
            ),
        ]),
      ]),
    );
  }

  Widget _filter<T>({required T value, required String label, required Map<T, String> items, required ValueChanged<T> onChanged}) {
    return SizedBox(
      width: 180,
      child: DropdownButtonFormField<T>(
        initialValue: value, isExpanded: true,
        decoration: InputDecoration(labelText: label, border: const OutlineInputBorder(), isDense: true),
        items: items.entries.map((entry) => DropdownMenuItem<T>(
          value: entry.key, child: Text(entry.value, overflow: TextOverflow.ellipsis),
        )).toList(),
        onChanged: (next) { if (next != null) onChanged(next); },
      ),
    );
  }

  Widget _reviewCard(AdminListingReviewModel review) {
    return Card(
      margin: const EdgeInsets.only(bottom: 9),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        title: Row(children: [
          Text(review.rating.toString() + '/5', style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(width: 8),
          Expanded(child: Text(review.listingTitle ?? ('Logement #' + review.listingId.toString()), maxLines: 1, overflow: TextOverflow.ellipsis)),
          _status(review.publicationStatus),
        ]),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(review.content, maxLines: 2, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 5),
            Text((review.tenantName ?? 'Locataire') + ' • ' + (review.neighborhood ?? 'Quartier non renseigné') + ' • ' + review.reportsCount.toString() + ' signalement(s)'),
          ]),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.of(context).pushNamed(
          AppRoutes.adminListingReviewDetail, arguments: {'review_id': review.id},
        ).then((_) => _loadReviews(providerPage(context))),
      ),
    );
  }

  int providerPage(BuildContext context) => context.read<AdminListingReviewProvider>().page;

  Widget _reportCard(AdminListingReviewReportModel report) {
    final canModerate = _can('admin.listing_reviews.moderate') || _can('moderate-review');
    return Card(
      margin: const EdgeInsets.only(bottom: 9),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(report.listingTitle ?? ('Avis #' + (report.reviewId?.toString() ?? '—')), style: const TextStyle(fontWeight: FontWeight.w700))),
            _status(report.status),
          ]),
          const SizedBox(height: 5),
          Text('Motif : ' + _reasonLabel(report.reason)),
          if ((report.details ?? '').isNotEmpty) Text(report.details!),
          if ((report.reviewExcerpt ?? '').isNotEmpty) Text('Avis : ' + report.reviewExcerpt!, maxLines: 2, overflow: TextOverflow.ellipsis),
          Text('Signalé par ' + (report.reporterName ?? 'Utilisateur')),
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: [
            TextButton(
              onPressed: report.reviewId == null ? null : () => Navigator.of(context).pushNamed(
                AppRoutes.adminListingReviewDetail, arguments: {'review_id': report.reviewId},
              ),
              child: const Text('Consulter l’avis'),
            ),
            if (canModerate && ['open', 'under_review', 'escalated'].contains(report.status))
              FilledButton.tonal(onPressed: () => _resolveReport(report), child: const Text('Traiter')),
          ]),
        ]),
      ),
    );
  }

  Future<void> _resolveReport(AdminListingReviewReportModel report) async {
    final decision = await _decisionDialog(report);
    if (decision == null || !mounted) return;
    final ok = await context.read<AdminListingReviewProvider>().resolveReport(
      report.id, decision: decision['decision']!, reasonCode: decision['reason_code']!,
      adminNote: decision['admin_note']!,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(ok ? 'Signalement traité.' : context.read<AdminListingReviewProvider>().error ?? 'Échec du traitement.'),
    ));
  }

  Future<Map<String, String>?> _decisionDialog(AdminListingReviewReportModel report) async {
    String decision = 'start_review';
    String reason = 'other';
    final note = TextEditingController();
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(builder: (context, setDialogState) => AlertDialog(
        title: const Text('Traiter le signalement'),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          DropdownButtonFormField<String>(
            initialValue: decision, decoration: const InputDecoration(labelText: 'Décision'),
            items: [
              if (report.status == 'open')
                const DropdownMenuItem(value: 'start_review', child: Text('Commencer l’examen')),
              if (report.reviewStatus != 'hidden' || _can('admin.listing_reviews.restore') || _can('moderate-review'))
                const DropdownMenuItem(value: 'keep', child: Text('Maintenir / publier')),
              if (_can('admin.listing_reviews.hide') || _can('moderate-review'))
                const DropdownMenuItem(value: 'hide', child: Text('Masquer l’avis')),
              const DropdownMenuItem(value: 'dismiss', child: Text('Rejeter le signalement')),
              if (report.status != 'escalated')
                const DropdownMenuItem(value: 'escalate', child: Text('Escalader')),
            ],
            onChanged: (v) => setDialogState(() => decision = v ?? decision),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: reason, decoration: const InputDecoration(labelText: 'Motif de décision'),
            items: _reasonOptions.entries.map((e) => DropdownMenuItem(value: e.key, child: Text(e.value))).toList(),
            onChanged: (v) => setDialogState(() => reason = v ?? reason),
          ),
          const SizedBox(height: 10),
          TextField(controller: note, minLines: 3, maxLines: 5, decoration: const InputDecoration(labelText: 'Note administrative obligatoire', border: OutlineInputBorder())),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Annuler')),
          FilledButton(
            onPressed: () {
              if (note.text.trim().length < 5) return;
              Navigator.pop(dialogContext, {'decision': decision, 'reason_code': reason, 'admin_note': note.text.trim()});
            },
            child: const Text('Confirmer'),
          ),
        ],
      )),
    );
    note.dispose();
    return result;
  }

  Widget _pagination(int page, int lastPage, ValueChanged<int> onPage) {
    if (lastPage <= 1) return const SizedBox(height: 8);
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        IconButton(onPressed: page > 1 ? () => onPage(page - 1) : null, icon: const Icon(Icons.chevron_left)),
        Text('Page ' + page.toString() + ' / ' + lastPage.toString()),
        IconButton(onPressed: page < lastPage ? () => onPage(page + 1) : null, icon: const Icon(Icons.chevron_right)),
      ]),
    );
  }

  Widget _status(String status) {
    final label = switch (status) {
      'published' => 'Publié', 'hidden' => 'Masqué', 'pending' => 'En attente',
      'open' => 'Nouveau', 'under_review' => 'En examen', 'resolved' => 'Résolu',
      'dismissed' => 'Rejeté', 'escalated' => 'Escaladé', _ => status,
    };
    return Chip(label: Text(label, style: const TextStyle(fontSize: 10)), visualDensity: VisualDensity.compact);
  }

  String _reasonLabel(String reason) => _reasonOptions[reason] ?? reason;

  bool _can(String permission) {
    final user = context.read<AuthProvider>().user;
    return user?.isAdmin == true || (user?.permissions.contains(permission) ?? false);
  }

  Widget _error(String message, VoidCallback retry) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(message, textAlign: TextAlign.center),
        const SizedBox(height: 12),
        OutlinedButton(onPressed: retry, child: const Text('Réessayer')),
      ]),
    ),
  );

  static const Map<String, String> _reasonOptions = {
    'fake_review': 'Avis inventé', 'insulting_content': 'Propos insultants',
    'harassment': 'Harcèlement ou menaces', 'personal_information': 'Données personnelles',
    'irrelevant_content': 'Contenu hors sujet', 'misleading_information': 'Informations trompeuses',
    'spam': 'Spam', 'discriminatory_content': 'Propos discriminatoires',
    'no_policy_violation': 'Aucune violation constatée', 'other': 'Autre motif',
  };
}
