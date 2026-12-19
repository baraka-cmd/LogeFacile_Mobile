import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../routes/app_routes.dart';
import '../domain/admin_listing_review.dart';
import 'admin_listing_review_provider.dart';

class AdminListingReviewsScreen extends StatefulWidget {
  const AdminListingReviewsScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  State<AdminListingReviewsScreen> createState() =>
      _AdminListingReviewsScreenState();
}

class _AdminListingReviewsScreenState extends State<AdminListingReviewsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  final _searchController = TextEditingController();
  final _listingIdController = TextEditingController();
  final _ownerIdController = TextEditingController();
  String _period = '';
  DateTimeRange? _dateRange;
  String _publication = '';
  String _reported = '';
  String _ratingBucket = '';
  String _reportStatus = '';

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<AdminListingReviewProvider>().loadReviews();
      context.read<AdminListingReviewProvider>().loadReports();
    });
    _tabs.addListener(() {
      if (!_tabs.indexIsChanging && mounted && _tabs.index == 1) {
        context.read<AdminListingReviewProvider>().loadReports(
              status: _reportStatus,
            );
      }
    });
  }

  @override
  void dispose() {
    _tabs.dispose();
    _searchController.dispose();
    _listingIdController.dispose();
    _ownerIdController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final body = Column(
      children: [
        Material(
          color: Theme.of(context).colorScheme.surface,
          child: TabBar(
            controller: _tabs,
            tabs: const [
              Tab(text: 'Tous les avis'),
              Tab(text: 'Signalements'),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabs,
            children: [_reviewsTab(), _reportsTab()],
          ),
        ),
      ],
    );
    if (widget.embedded) return SafeArea(child: body);
    return Scaffold(
      appBar: AppBar(title: const Text('Avis des logements')),
      body: body,
    );
  }

  Widget _reviewsTab() {
    return Consumer<AdminListingReviewProvider>(
      builder: (context, provider, _) {
        return RefreshIndicator(
          onRefresh: () => _loadReviews(provider, page: 1),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _statistics(provider.statistics),
              const SizedBox(height: 12),
              TextField(
                controller: _searchController,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  labelText: 'Rechercher un avis, locataire ou logement',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: IconButton(
                    onPressed: () => _loadReviews(provider, page: 1),
                    icon: const Icon(Icons.arrow_forward),
                  ),
                ),
                onSubmitted: (_) => _loadReviews(provider, page: 1),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _filter<String>(
                    label: 'Publication',
                    value: _publication,
                    values: const {
                      '': 'Tous',
                      'published': 'Publiés',
                      'hidden': 'Masqués',
                      'pending': 'En attente',
                    },
                    onChanged: (value) {
                      _publication = value;
                      _loadReviews(provider, page: 1);
                    },
                  ),
                  _filter<String>(
                    label: 'Signalement',
                    value: _reported,
                    values: const {
                      '': 'Tous',
                      'true': 'Signalés',
                      'false': 'Non signalés',
                    },
                    onChanged: (value) {
                      _reported = value;
                      _loadReviews(provider, page: 1);
                    },
                  ),
                  _filter<String>(
                    label: 'Période',
                    value: _period,
                    values: const {
                      '': 'Toutes les périodes',
                      'today': 'Aujourd’hui',
                      'week': 'Cette semaine',
                      'month': 'Ce mois',
                    },
                    onChanged: (value) {
                      _period = value;
                      _dateRange = null;
                      _loadReviews(provider, page: 1);
                    },
                  ),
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
                        _dateRange = selected;
                        _period = 'custom';
                        _loadReviews(provider, page: 1);
                      }
                    },
                    icon: const Icon(Icons.date_range),
                    label: Text(_dateRange == null
                        ? 'Dates personnalisées'
                        : '${_dateRange!.start.toIso8601String().substring(0, 10)} → ${_dateRange!.end.toIso8601String().substring(0, 10)}'),
                  ),
                  if (_dateRange != null)
                    TextButton(
                      onPressed: () {
                        _dateRange = null;
                        _period = '';
                        _loadReviews(provider, page: 1);
                      },
                      child: const Text('Effacer les dates'),
                    ),
                  _filter<String>(
                    label: 'Note',
                    value: _ratingBucket,
                    values: const {
                      '': 'Toutes les notes',
                      'negative': 'Négatifs (1–2)',
                      'neutral': 'Neutres (3)',
                      'positive': 'Positifs (4–5)',
                    },
                    onChanged: (value) {
                      _ratingBucket = value;
                      _loadReviews(provider, page: 1);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _listingIdController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'ID logement',
                        isDense: true,
                      ),
                      onSubmitted: (_) => _loadReviews(provider, page: 1),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _ownerIdController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'ID propriétaire',
                        isDense: true,
                      ),
                      onSubmitted: (_) => _loadReviews(provider, page: 1),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Appliquer les identifiants',
                    onPressed: () => _loadReviews(provider, page: 1),
                    icon: const Icon(Icons.filter_alt),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (provider.loading)
                const LinearProgressIndicator()
              else if (provider.error != null)
                _error(provider.error!, () => _loadReviews(provider, page: 1))
              else if (provider.reviews.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(28),
                  child: Center(child: Text('Aucun avis immobilier trouvé.')),
                )
              else
                ...provider.reviews.map(_reviewTile),
              if (provider.total > 0)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Page ${provider.page}/${provider.lastPage} • ${provider.total} avis'),
                    Row(
                      children: [
                        IconButton(
                          onPressed: provider.page > 1
                              ? () => _loadReviews(provider, page: provider.page - 1)
                              : null,
                          icon: const Icon(Icons.chevron_left),
                        ),
                        IconButton(
                          onPressed: provider.page < provider.lastPage
                              ? () => _loadReviews(provider, page: provider.page + 1)
                              : null,
                          icon: const Icon(Icons.chevron_right),
                        ),
                      ],
                    ),
                  ],
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _reportsTab() {
    return Consumer<AdminListingReviewProvider>(
      builder: (context, provider, _) {
        return RefreshIndicator(
          onRefresh: () => provider.loadReports(status: _reportStatus),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _filter<String>(
                label: 'État du signalement',
                value: _reportStatus,
                values: const {
                  '': 'Tous',
                  'open': 'Nouveaux',
                  'under_review': 'En cours',
                  'resolved': 'Résolus',
                  'dismissed': 'Rejetés',
                  'escalated': 'Escaladés',
                },
                onChanged: (value) {
                  _reportStatus = value;
                  provider.loadReports(status: value);
                },
              ),
              const SizedBox(height: 12),
              if (provider.loading)
                const LinearProgressIndicator()
              else if (provider.error != null)
                _error(provider.error!, () => provider.loadReports(status: _reportStatus))
              else if (provider.reports.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(28),
                  child: Center(child: Text('Aucun signalement dans cette file.')),
                )
              else
                ...provider.reports.map((report) => _reportTile(provider, report)),
            ],
          ),
        );
      },
    );
  }

  Widget _statistics(Map<String, dynamic> stats) {
    const keys = [
      ('total_reviews', 'Avis'),
      ('published_reviews', 'Publiés'),
      ('hidden_reviews', 'Masqués'),
      ('reported_reviews', 'Signalés'),
      ('open_reports', 'À traiter'),
      ('negative_reviews', 'Notes 1–2'),
    ];
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: keys.map((item) {
        final value = (stats[item.$1] as num? ?? 0).toInt();
        return SizedBox(
          width: 104,
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('$value', style: Theme.of(context).textTheme.titleLarge),
                  Text(item.$2, maxLines: 1, overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _reviewTile(AdminListingReview review) {
    final listingTitle = review.listing?['title']?.toString() ?? 'Logement #${review.listingId}';
    final tenant = review.tenant?['name']?.toString() ?? 'Locataire';
    return Card(
      child: ListTile(
        leading: CircleAvatar(child: Text('${review.rating}/5')),
        title: Text(listingTitle, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(
          '$tenant • ${review.status} • ${review.reportsCount} signalement(s)\n${review.content}',
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
        ),
        isThreeLine: true,
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.pushNamed(
          context,
          AppRoutes.adminListingReviewDetail,
          arguments: {'reviewId': review.id},
        ),
      ),
    );
  }

  Widget _reportTile(
    AdminListingReviewProvider provider,
    AdminListingReviewReport report,
  ) {
    final review = report.review;
    return Card(
      child: ListTile(
        title: Text(report.reason.replaceAll('_', ' ')),
        subtitle: Text(
          'Signalement #${report.id} • ${report.status}\n'
          '${review?['content_excerpt'] ?? report.details ?? 'Avis concerné'}',
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
        ),
        onTap: review?['id'] is num
            ? () => Navigator.pushNamed(
                  context,
                  AppRoutes.adminListingReviewDetail,
                  arguments: {'reviewId': (review!['id'] as num).toInt()},
                )
            : null,
        trailing: report.status == 'open' || report.status == 'under_review' || report.status == 'escalated'
            ? PopupMenuButton<String>(
                enabled: !provider.actionLoading,
                onSelected: (decision) => _resolveReport(provider, report, decision),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'start_review', child: Text('Commencer l’examen')),
                  PopupMenuItem(value: 'keep', child: Text('Maintenir la publication')),
                  PopupMenuItem(value: 'hide', child: Text('Masquer l’avis')),
                  PopupMenuItem(value: 'dismiss', child: Text('Rejeter le signalement')),
                  PopupMenuItem(value: 'escalate', child: Text('Escalader')),
                ],
              )
            : Text(report.status),
      ),
    );
  }

  Future<void> _resolveReport(
    AdminListingReviewProvider provider,
    AdminListingReviewReport report,
    String decision,
  ) async {
    final result = await _decisionDialog(
      title: 'Confirmer le traitement',
      initialReason: decision == 'keep' ? 'no_policy_violation' : 'other',
    );
    if (result == null || !mounted) return;
    final ok = await provider.resolveReport(
      reportId: report.id,
      decision: decision,
      reasonCode: result.$1,
      adminNote: result.$2,
      status: _reportStatus,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(ok ? 'Signalement traité.' : provider.error ?? 'Échec du traitement.')),
    );
    if (ok && report.review?['id'] is num) {
      await provider.loadReviews();
    }
  }

  Future<(String, String)?> _decisionDialog({
    required String title,
    required String initialReason,
  }) async {
    final note = TextEditingController();
    var reason = initialReason;
    final result = await showDialog<(String, String)>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(title),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                value: reason,
                decoration: const InputDecoration(labelText: 'Motif'),
                items: const [
                  DropdownMenuItem(value: 'fake_review', child: Text('Avis inventé')),
                  DropdownMenuItem(value: 'insulting_content', child: Text('Propos insultants')),
                  DropdownMenuItem(value: 'harassment', child: Text('Harcèlement ou menaces')),
                  DropdownMenuItem(value: 'personal_information', child: Text('Données personnelles')),
                  DropdownMenuItem(value: 'irrelevant_content', child: Text('Contenu hors sujet')),
                  DropdownMenuItem(value: 'misleading_information', child: Text('Information trompeuse')),
                  DropdownMenuItem(value: 'spam', child: Text('Spam')),
                  DropdownMenuItem(value: 'discriminatory_content', child: Text('Discrimination')),
                  DropdownMenuItem(value: 'no_policy_violation', child: Text('Aucune violation constatée')),
                  DropdownMenuItem(value: 'other', child: Text('Autre')),
                ],
                onChanged: (value) => setDialogState(() => reason = value ?? 'other'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: note,
                minLines: 3,
                maxLines: 5,
                maxLength: 2000,
                decoration: const InputDecoration(
                  labelText: 'Note administrative obligatoire',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () {
                if (note.text.trim().length >= 5) {
                  Navigator.pop(dialogContext, (reason, note.text.trim()));
                }
              },
              child: const Text('Confirmer'),
            ),
          ],
        ),
      ),
    );
    note.dispose();
    return result;
  }

  Widget _filter<T>({
    required String label,
    required T value,
    required Map<T, String> values,
    required ValueChanged<T> onChanged,
  }) {
    return SizedBox(
      width: 190,
      child: DropdownButtonFormField<T>(
        value: value,
        isExpanded: true,
        decoration: InputDecoration(labelText: label, isDense: true),
        items: values.entries
            .map((entry) => DropdownMenuItem<T>(
                  value: entry.key,
                  child: Text(entry.value, overflow: TextOverflow.ellipsis),
                ))
            .toList(),
        onChanged: (next) {
          if (next != null) onChanged(next);
        },
      ),
    );
  }

  Widget _error(String message, Future<void> Function() retry) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Text(message, textAlign: TextAlign.center),
            TextButton(onPressed: retry, child: const Text('Réessayer')),
          ],
        ),
      );

  Future<void> _loadReviews(
    AdminListingReviewProvider provider, {
    required int page,
  }) =>
      provider.loadReviews(
        search: _searchController.text,
        publicationStatus: _publication,
        reported: _reported,
        ratingBucket: _ratingBucket,
        listingId: int.tryParse(_listingIdController.text.trim()),
        ownerId: int.tryParse(_ownerIdController.text.trim()),
        period: _period,
        dateFrom: _dateRange?.start.toIso8601String().substring(0, 10) ?? '',
        dateTo: _dateRange?.end.toIso8601String().substring(0, 10) ?? '',
        page: page,
      );
}
