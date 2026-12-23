import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../../../routes/app_routes.dart';
import '../../../../shared/auth/presentation/providers/auth_provider.dart';
import '../../../presentation/widgets/admin_scaffold.dart';
import '../providers/admin_listing_review_provider.dart';
import '../../data/models/admin_listing_review_model.dart';

class AdminListingReviewsScreen extends StatefulWidget {
  const AdminListingReviewsScreen({super.key, this.initialTab = 0});
  final int initialTab;

  @override
  State<AdminListingReviewsScreen> createState() =>
      _AdminListingReviewsScreenState();
}

class _AdminListingReviewsScreenState extends State<AdminListingReviewsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  final _search = TextEditingController();
  final _listingId = TextEditingController();
  final _ownerId = TextEditingController();
  final _dateFrom = TextEditingController();
  final _dateTo = TextEditingController();
  String _publication = '';
  String _reviewReportStatus = '';
  String _reportsStatus = '';
  String _reportReason = '';
  String _ratingBucket = '';
  String _sortBy = 'recent';
  int? _rating;
  String _reported = '';
  String _period = '';

  @override
  void initState() {
    super.initState();
    final canViewReviews =
        _can('admin.listing_reviews.view') || _can('moderate-review');
    final canViewReports =
        _can('admin.listing_reviews.view_reports') || _can('moderate-review');
    final tabCount = (canViewReviews ? 1 : 0) + (canViewReports ? 1 : 0);
    final initialIndex =
        widget.initialTab == 1 && canViewReports && canViewReviews ? 1 : 0;
    _tabs = TabController(
      length: tabCount == 0 ? 1 : tabCount,
      vsync: this,
      initialIndex: initialIndex,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (canViewReviews) _loadReviews();
      if (canViewReports) _loadReports();
    });
  }

  @override
  void dispose() {
    _tabs.dispose();
    _search.dispose();
    _listingId.dispose();
    _ownerId.dispose();
    _dateFrom.dispose();
    _dateTo.dispose();
    super.dispose();
  }

  void _loadReviews([int page = 1]) {
    if (!_validDateRange(requireBoth: _period == 'custom')) {
      return;
    }
    if (!_validIds(includeOwner: true)) {
      return;
    }
    context.read<AdminListingReviewProvider>().loadReviews(
      search: _search.text,
      publicationStatus: _publication,
      reportStatus: _reviewReportStatus,
      ratingBucket: _ratingBucket,
      rating: _rating,
      reported: _reported,
      sortBy: _sortBy,
      period: _period,
      listingId: int.tryParse(_listingId.text.trim()),
      ownerId: int.tryParse(_ownerId.text.trim()),
      dateFrom: _dateFrom.text.trim(),
      dateTo: _dateTo.text.trim(),
      targetPage: page,
    );
  }

  void _loadReports([int page = 1]) {
    if (!_validDateRange() || !_validIds()) return;
    context.read<AdminListingReviewProvider>().loadReports(
      search: _search.text,
      status: _reportsStatus,
      reason: _reportReason,
      listingId: int.tryParse(_listingId.text.trim()),
      dateFrom: _dateFrom.text.trim(),
      dateTo: _dateTo.text.trim(),
      targetPage: page,
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final canViewReviews =
        _can('admin.listing_reviews.view') || _can('moderate-review');
    final canViewReports =
        _can('admin.listing_reviews.view_reports') || _can('moderate-review');
    final tabs = <Tab>[];
    final pages = <Widget>[];
    if (canViewReviews) {
      tabs.add(
        const Tab(icon: Icon(Icons.star_outline), text: 'Tous les avis'),
      );
      pages.add(_reviewsTab());
    }
    if (canViewReports) {
      tabs.add(
        const Tab(icon: Icon(Icons.flag_outlined), text: 'Signalements'),
      );
      pages.add(_reportsTab());
    }
    if (tabs.isEmpty) {
      tabs.add(const Tab(text: 'Accès restreint'));
      pages.add(
        const Center(
          child: Text(
            'Aucune permission de consultation des avis ou signalements.',
          ),
        ),
      );
    }
    return AdminScaffold(
      title: 'Avis immobiliers',
      subtitle: 'Réputation des logements et modération',
      currentRoute: widget.initialTab == 1
          ? AppRoutes.adminListingReviewReports
          : AppRoutes.adminListingReviews,
      adminName: user?.name ?? 'Administration',
      adminEmail: user?.email ?? '',
      adminAvatar: user?.avatar,
      onNavigate: (route) => Navigator.of(context).pushNamed(route),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
            child: Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: AppColors.surfaceMuted,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: TabBar(
                controller: _tabs,
                labelColor: AppColors.black,
                unselectedLabelColor: AppColors.textSecondary,
                indicator: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: AppColors.softShadow,
                ),
                indicatorSize: TabBarIndicatorSize.tab,
                dividerColor: Colors.transparent,
                labelStyle: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
                unselectedLabelStyle: const TextStyle(
                  fontWeight: FontWeight.w500,
                  fontSize: 12,
                ),
                labelPadding: const EdgeInsets.symmetric(horizontal: 6),
                splashBorderRadius: BorderRadius.circular(12),
                tabs: [
                  for (final tab in tabs)
                    Tab(
                      height: 54,
                      iconMargin: const EdgeInsets.only(bottom: 3),
                      icon: tab.icon,
                      text: tab.text,
                    ),
                ],
              ),
            ),
          ),
          Expanded(
            child: TabBarView(controller: _tabs, children: pages),
          ),
        ],
      ),
    );
  }

  Widget _reviewsTab() {
    return Consumer<AdminListingReviewProvider>(
      builder: (context, provider, _) {
        return RefreshIndicator(
          onRefresh: () async => _loadReviews(provider.page),
          child: ListView(
            key: const ValueKey('admin-property-reviews-list'),
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 20),
            children: [
              _statistics(provider.statistics, reports: false),
              _filters(reports: false),
              if (provider.reviewsLoading && provider.reviews.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (provider.reviewsError != null &&
                  provider.reviews.isEmpty)
                _error(provider.reviewsError!, () => _loadReviews())
              else if (provider.reviews.isEmpty)
                _emptyState(
                  icon: Icons.rate_review_outlined,
                  title: 'Aucun avis trouvé',
                  message: 'Aucun avis ne correspond à ces filtres.',
                )
              else ...[
                for (final review in provider.reviews) _reviewCard(review),
                _pagination(
                  provider.page,
                  provider.lastPage,
                  provider.totalReviews,
                  provider.reviews.length,
                  _loadReviews,
                ),
              ],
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
          onRefresh: () async => _loadReports(provider.reportPage),
          child: ListView(
            key: const ValueKey('admin-property-review-reports-list'),
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 20),
            children: [
              _statistics(provider.statistics, reports: true),
              _filters(reports: true),
              if (provider.reportsLoading && provider.reports.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (provider.reportsError != null &&
                  provider.reports.isEmpty)
                _error(provider.reportsError!, () => _loadReports())
              else if (provider.reports.isEmpty)
                _emptyState(
                  icon: Icons.flag_outlined,
                  title: 'Aucun signalement trouvé',
                  message: 'Aucun signalement ne correspond à ces filtres.',
                )
              else ...[
                for (final report in provider.reports) _reportCard(report),
                _pagination(
                  provider.reportPage,
                  provider.reportLastPage,
                  provider.totalReports,
                  provider.reports.length,
                  _loadReports,
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _statistics(Map<String, dynamic> values, {required bool reports}) {
    if (values.isEmpty) return const SizedBox.shrink();
    int value(String key) =>
        values[key] is num ? (values[key] as num).toInt() : 0;
    final items = reports
        ? <(String, String, IconData, Color)>[
            (
              'À traiter',
              'open_reports',
              Icons.flag_outlined,
              AppColors.danger,
            ),
            (
              'Nouveaux',
              'pending_reports',
              Icons.fiber_new_outlined,
              AppColors.accentPressed,
            ),
            (
              'En examen',
              'under_review_reports',
              Icons.manage_search_outlined,
              AppColors.textSecondary,
            ),
            (
              'Résolus',
              'resolved_reports',
              Icons.check_circle_outline_rounded,
              AppColors.textSecondary,
            ),
            (
              'Rejetés',
              'dismissed_reports',
              Icons.remove_circle_outline_rounded,
              AppColors.textMuted,
            ),
            (
              'Escaladés',
              'escalated_reports',
              Icons.trending_up_rounded,
              AppColors.accent,
            ),
          ]
        : <(String, String, IconData, Color)>[
            (
              'Avis',
              'total_reviews',
              Icons.rate_review_outlined,
              AppColors.accent,
            ),
            (
              'Publiés',
              'published_reviews',
              Icons.visibility_outlined,
              AppColors.textSecondary,
            ),
            (
              'Masqués',
              'hidden_reviews',
              Icons.visibility_off_outlined,
              AppColors.textMuted,
            ),
            (
              'Signalés',
              'reported_reviews',
              Icons.flag_outlined,
              AppColors.danger,
            ),
            (
              'À traiter',
              'open_reports',
              Icons.pending_actions_outlined,
              AppColors.accentPressed,
            ),
            (
              'Nouveaux',
              'pending_reports',
              Icons.fiber_new_outlined,
              AppColors.accent,
            ),
            (
              'En examen',
              'under_review_reports',
              Icons.manage_search_outlined,
              AppColors.textSecondary,
            ),
            (
              'Résolus',
              'resolved_reports',
              Icons.check_circle_outline_rounded,
              AppColors.textSecondary,
            ),
            (
              'Négatifs',
              'negative_reviews',
              Icons.star_half_rounded,
              AppColors.danger,
            ),
          ];
    final visible = items.where((item) => values.containsKey(item.$2)).toList();
    if (visible.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 2),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final columns = constraints.maxWidth >= 900
              ? 5
              : constraints.maxWidth >= 520
              ? 4
              : 3;
          final width = (constraints.maxWidth - (columns - 1) * 8) / columns;
          return Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final item in visible)
                SizedBox(
                  width: width,
                  child: _stat(
                    item.$1,
                    value(item.$2),
                    icon: item.$3,
                    color: item.$4,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _stat(
    String label,
    int value, {
    required IconData icon,
    required Color color,
  }) => Container(
    constraints: const BoxConstraints(minHeight: 86),
    padding: const EdgeInsets.all(11),
    decoration: _surfaceDecoration(),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(icon, size: 16, color: color),
            ),
            const Spacer(),
            Text(
              value.toString(),
              style: const TextStyle(
                fontSize: 19,
                height: 1,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          label,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );

  Widget _filters({required bool reports}) {
    final activeCount = _activeFilterCount(reports: reports);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: _surfaceDecoration(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: AppColors.accentSoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.tune_rounded,
                    size: 18,
                    color: AppColors.black,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Filtrer ${reports ? 'les signalements' : 'les avis'}',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        activeCount == 0
                            ? 'Affinez les résultats affichés'
                            : '$activeCount filtre${activeCount == 1 ? '' : 's'} actif${activeCount == 1 ? '' : 's'}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                if (activeCount > 0)
                  TextButton.icon(
                    onPressed: () => _clearFilters(reports: reports),
                    icon: const Icon(Icons.restart_alt_rounded, size: 18),
                    label: const Text('Effacer'),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _search,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => reports ? _loadReports() : _loadReviews(),
              decoration: InputDecoration(
                hintText: 'Rechercher un commentaire ou un logement',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  tooltip: 'Rechercher',
                  onPressed: () => reports ? _loadReports() : _loadReviews(),
                  icon: const Icon(Icons.arrow_forward_rounded),
                ),
                filled: true,
                fillColor: Theme.of(context).colorScheme.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(
                    color: AppColors.accentPressed,
                    width: 1.5,
                  ),
                ),
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 15),
              ),
            ),
            const SizedBox(height: 10),
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth >= 640
                    ? 3
                    : constraints.maxWidth >= 360
                    ? 2
                    : 1;
                final width =
                    (constraints.maxWidth - (columns - 1) * 8) / columns;
                Widget dropdown<T>({
                  required T value,
                  required String label,
                  required Map<T, String> items,
                  required ValueChanged<T> onChanged,
                }) => _filter<T>(
                  width: width,
                  value: value,
                  label: label,
                  items: items,
                  onChanged: onChanged,
                );

                final controls = <Widget>[];
                if (!reports) {
                  controls.add(
                    dropdown<String>(
                      value: _publication,
                      label: 'Publication',
                      items: const {
                        '': 'Tous les statuts',
                        'published': 'Publiés',
                        'hidden': 'Masqués',
                        'pending': 'En attente',
                      },
                      onChanged: (v) {
                        setState(() => _publication = v);
                        _loadReviews();
                      },
                    ),
                  );
                }
                controls.add(
                  dropdown<String>(
                    value: reports ? _reportsStatus : _reviewReportStatus,
                    label: reports ? 'État du signalement' : 'Avis signalés',
                    items: const {
                      '': 'Tous les statuts',
                      'open': 'Nouveaux',
                      'under_review': 'En examen',
                      'resolved': 'Résolus',
                      'dismissed': 'Rejetés',
                      'escalated': 'Escaladés',
                    },
                    onChanged: (v) {
                      setState(() {
                        if (reports) {
                          _reportsStatus = v;
                        } else {
                          _reviewReportStatus = v;
                        }
                      });
                      reports ? _loadReports() : _loadReviews();
                    },
                  ),
                );
                if (reports) {
                  controls.add(
                    dropdown<String>(
                      value: _reportReason,
                      label: 'Motif',
                      items: const {
                        '': 'Tous les motifs',
                        'fake_review': 'Avis inventé',
                        'insulting_content': 'Insultes',
                        'harassment': 'Harcèlement ou menaces',
                        'personal_information': 'Données personnelles',
                        'unrelated_content': 'Contenu hors sujet',
                        'fraudulent_content': 'Informations trompeuses',
                        'spam': 'Spam',
                        'discriminatory_content': 'Discriminatoire',
                        'other': 'Autre',
                      },
                      onChanged: (v) {
                        setState(() => _reportReason = v);
                        _loadReports();
                      },
                    ),
                  );
                } else {
                  controls.addAll([
                    dropdown<String>(
                      value: _ratingBucket,
                      label: 'Catégorie de note',
                      items: const {
                        '': 'Toutes les notes',
                        'negative': 'Négatifs (1–2)',
                        'neutral': 'Neutres (3)',
                        'positive': 'Positifs (4–5)',
                      },
                      onChanged: (v) {
                        setState(() => _ratingBucket = v);
                        _loadReviews();
                      },
                    ),
                    dropdown<int?>(
                      value: _rating,
                      label: 'Note exacte',
                      items: const {
                        null: 'Toutes les notes',
                        1: '1 / 5',
                        2: '2 / 5',
                        3: '3 / 5',
                        4: '4 / 5',
                        5: '5 / 5',
                      },
                      onChanged: (v) {
                        setState(() => _rating = v);
                        _loadReviews();
                      },
                    ),
                    dropdown<String>(
                      value: _reported,
                      label: 'Signalement reçu',
                      items: const {
                        '': 'Tous les avis',
                        '1': 'Signalés',
                        '0': 'Non signalés',
                      },
                      onChanged: (v) {
                        setState(() => _reported = v);
                        _loadReviews();
                      },
                    ),
                    dropdown<String>(
                      value: _sortBy,
                      label: 'Trier par',
                      items: const {
                        'recent': 'Plus récents',
                        'oldest': 'Plus anciens',
                        'rating_asc': 'Note croissante',
                        'rating_desc': 'Note décroissante',
                      },
                      onChanged: (v) {
                        setState(() => _sortBy = v);
                        _loadReviews();
                      },
                    ),
                    dropdown<String>(
                      value: _period,
                      label: 'Période',
                      items: const {
                        '': 'Toutes les dates',
                        'today': 'Aujourd’hui',
                        'week': 'Cette semaine',
                        'month': 'Ce mois',
                        'custom': 'Personnalisée',
                      },
                      onChanged: (v) {
                        setState(() {
                          _period = v;
                          if (v != 'custom') {
                            _dateFrom.clear();
                            _dateTo.clear();
                          }
                        });
                        if (v == 'custom') {
                          _showDateRangeHint();
                        } else {
                          _loadReviews();
                        }
                      },
                    ),
                  ]);
                }

                controls.add(
                  SizedBox(
                    width: width,
                    child: TextField(
                      controller: _listingId,
                      keyboardType: TextInputType.number,
                      decoration: _filterDecoration('ID logement'),
                      onSubmitted: (_) =>
                          reports ? _loadReports() : _loadReviews(),
                    ),
                  ),
                );
                if (!reports) {
                  controls.add(
                    SizedBox(
                      width: width,
                      child: TextField(
                        controller: _ownerId,
                        keyboardType: TextInputType.number,
                        decoration: _filterDecoration('ID propriétaire'),
                        onSubmitted: (_) => _loadReviews(),
                      ),
                    ),
                  );
                }
                if (reports || _period == 'custom') {
                  controls.addAll([
                    _dateField(width, controller: _dateFrom, label: 'Du'),
                    _dateField(width, controller: _dateTo, label: 'Au'),
                  ]);
                }
                controls.add(
                  SizedBox(
                    width: width,
                    height: 48,
                    child: FilledButton.icon(
                      onPressed: () =>
                          reports ? _loadReports() : _loadReviews(),
                      icon: const Icon(Icons.filter_alt_rounded),
                      label: const Text('Appliquer'),
                    ),
                  ),
                );

                return Wrap(spacing: 10, runSpacing: 10, children: controls);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _filter<T>({
    required double width,
    required T value,
    required String label,
    required Map<T, String> items,
    required ValueChanged<T> onChanged,
  }) {
    return SizedBox(
      width: width,
      child: DropdownButtonFormField<T>(
        key: ValueKey('$label:$value'),
        initialValue: value,
        isExpanded: true,
        decoration: _filterDecoration(label),
        items: items.entries
            .map(
              (entry) => DropdownMenuItem<T>(
                value: entry.key,
                child: Text(entry.value, overflow: TextOverflow.ellipsis),
              ),
            )
            .toList(),
        onChanged: (next) {
          if (next != null) onChanged(next);
        },
      ),
    );
  }

  InputDecoration _filterDecoration(String label) => InputDecoration(
    labelText: label,
    prefixIcon: _filterIcon(label),
    prefixIconConstraints: const BoxConstraints(minWidth: 38),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(13),
      borderSide: const BorderSide(color: AppColors.border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(13),
      borderSide: const BorderSide(color: AppColors.border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(13),
      borderSide: const BorderSide(color: AppColors.accentPressed, width: 1.4),
    ),
    filled: true,
    fillColor: AppColors.surfaceMuted.withValues(alpha: 0.55),
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 11, vertical: 13),
  );

  Widget _dateField(
    double width, {
    required TextEditingController controller,
    required String label,
  }) => SizedBox(
    width: width,
    child: TextField(
      controller: controller,
      readOnly: true,
      onTap: () => _selectDate(controller),
      decoration: _filterDecoration(label).copyWith(
        hintText: 'AAAA-MM-JJ',
        suffixIcon: const Icon(Icons.calendar_today_outlined, size: 18),
      ),
    ),
  );

  Future<void> _selectDate(TextEditingController controller) async {
    final current = DateTime.tryParse(controller.text.trim());
    final selected = await showDatePicker(
      context: context,
      initialDate: current ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (selected == null || !mounted) return;
    setState(() {
      controller.text =
          '${selected.year.toString().padLeft(4, '0')}-'
          '${selected.month.toString().padLeft(2, '0')}-'
          '${selected.day.toString().padLeft(2, '0')}';
    });
  }

  void _showDateRangeHint() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Choisissez les dates de début et de fin.')),
    );
  }

  bool _validDateRange({bool requireBoth = false}) {
    final fromText = _dateFrom.text.trim();
    final toText = _dateTo.text.trim();
    if (requireBoth && (fromText.isEmpty || toText.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Renseignez les deux dates.')),
      );
      return false;
    }
    if (fromText.isEmpty && toText.isEmpty) return true;
    DateTime? parseDate(String value) {
      final date = DateTime.tryParse(value);
      if (date == null ||
          value !=
              '${date.year.toString().padLeft(4, '0')}-'
                  '${date.month.toString().padLeft(2, '0')}-'
                  '${date.day.toString().padLeft(2, '0')}') {
        return null;
      }
      return date;
    }

    final from = fromText.isEmpty ? null : parseDate(fromText);
    final to = toText.isEmpty ? null : parseDate(toText);
    if ((fromText.isNotEmpty && from == null) ||
        (toText.isNotEmpty && to == null)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Une date sélectionnée est invalide.')),
      );
      return false;
    }
    if (from != null && to != null && from.isAfter(to)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('La date de début doit précéder la date de fin.'),
        ),
      );
      return false;
    }
    return true;
  }

  bool _validIds({bool includeOwner = false}) {
    bool valid(String text, String label) {
      final value = int.tryParse(text.trim());
      if (text.trim().isEmpty || (value != null && value > 0)) {
        return true;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('L’identifiant $label doit être un nombre.')),
      );
      return false;
    }

    return valid(_listingId.text, 'du logement') &&
        (!includeOwner || valid(_ownerId.text, 'du propriétaire'));
  }

  void _clearFilters({required bool reports}) {
    setState(() {
      _search.clear();
      _listingId.clear();
      _dateFrom.clear();
      _dateTo.clear();
      if (reports) {
        _reportsStatus = '';
        _reportReason = '';
      } else {
        _publication = '';
        _reviewReportStatus = '';
        _ratingBucket = '';
        _sortBy = 'recent';
        _rating = null;
        _reported = '';
        _period = '';
        _ownerId.clear();
      }
    });
    reports ? _loadReports() : _loadReviews();
  }

  int _activeFilterCount({required bool reports}) {
    var count = 0;
    if (_search.text.trim().isNotEmpty) count++;
    if (_listingId.text.trim().isNotEmpty) count++;
    if (_dateFrom.text.trim().isNotEmpty) count++;
    if (_dateTo.text.trim().isNotEmpty) count++;
    if (reports) {
      if (_reportsStatus.isNotEmpty) count++;
      if (_reportReason.isNotEmpty) count++;
    } else {
      if (_publication.isNotEmpty) count++;
      if (_reviewReportStatus.isNotEmpty) count++;
      if (_ratingBucket.isNotEmpty) count++;
      if (_rating != null) count++;
      if (_reported.isNotEmpty) count++;
      if (_sortBy != 'recent') count++;
      if (_period.isNotEmpty) count++;
      if (_ownerId.text.trim().isNotEmpty) count++;
    }
    return count;
  }

  Icon _filterIcon(String label) {
    final icon = switch (label) {
      'Publication' => Icons.visibility_outlined,
      'Avis signalés' || 'État du signalement' => Icons.flag_outlined,
      'Motif' => Icons.report_gmailerrorred_outlined,
      'Catégorie de note' || 'Note exacte' => Icons.star_outline_rounded,
      'Signalement reçu' => Icons.fact_check_outlined,
      'Trier par' => Icons.sort_rounded,
      'Période' || 'Du' || 'Au' => Icons.calendar_today_outlined,
      'ID logement' => Icons.apartment_outlined,
      'ID propriétaire' => Icons.person_outline_rounded,
      _ => Icons.filter_alt_outlined,
    };
    return Icon(icon, size: 18, color: AppColors.textSecondary);
  }

  Widget _ratingBadge(int rating) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.accentSoft,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.star_rounded,
            size: 15,
            color: AppColors.accentPressed,
          ),
          const SizedBox(width: 3),
          Text(
            '$rating/5',
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }

  Widget _countBadge(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _reportPeople(AdminListingReviewReportModel report) {
    return Wrap(
      spacing: 7,
      runSpacing: 7,
      children: [
        _personTag(Icons.flag_outlined, report.reporterName ?? 'Utilisateur'),
        if (report.tenantName != null)
          _personTag(Icons.person_outline_rounded, report.tenantName!),
        if (report.ownerName != null)
          _personTag(Icons.real_estate_agent_outlined, report.ownerName!),
        if (report.neighborhood != null)
          _personTag(Icons.location_on_outlined, report.neighborhood!),
      ],
    );
  }

  Widget _personTag(IconData icon, String label) => Container(
    constraints: const BoxConstraints(maxWidth: 220),
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
    decoration: BoxDecoration(
      color: AppColors.surfaceMuted,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: AppColors.textSecondary),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    ),
  );

  String _decisionLabel(String action) => switch (action) {
    'start_review' => 'Examen commencé',
    'keep' => 'Avis maintenu',
    'hide' => 'Avis masqué',
    'dismiss' => 'Signalement rejeté',
    'escalate' => 'Signalement escaladé',
    _ => action,
  };

  String _date(DateTime? date) {
    if (date == null) return 'Date inconnue';
    final local = date.toLocal();
    return '${local.day.toString().padLeft(2, '0')}/'
        '${local.month.toString().padLeft(2, '0')}/'
        '${local.year} à '
        '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}';
  }

  BoxDecoration _surfaceDecoration() => BoxDecoration(
    color: Theme.of(context).colorScheme.surface,
    borderRadius: BorderRadius.circular(18),
    border: Border.all(color: AppColors.border.withValues(alpha: 0.85)),
    boxShadow: AppColors.softShadow,
  );

  Widget _emptyState({
    required IconData icon,
    required String title,
    required String message,
  }) => Padding(
    padding: const EdgeInsets.fromLTRB(24, 32, 24, 36),
    child: Column(
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: const BoxDecoration(
            color: AppColors.accentSoft,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 28, color: AppColors.black),
        ),
        const SizedBox(height: 12),
        Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.textSecondary),
        ),
      ],
    ),
  );

  Widget _reviewCard(AdminListingReviewModel review) {
    final canOpen =
        _can('admin.listing_reviews.view_details') || _can('moderate-review');
    return Container(
      key: ValueKey('review-${review.id}'),
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      decoration: _surfaceDecoration(),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: canOpen
              ? () async {
                  await Navigator.of(context).pushNamed(
                    AppRoutes.adminListingReviewDetail,
                    arguments: {'review_id': review.id},
                  );
                  if (!mounted) return;
                  _loadReviews(context.read<AdminListingReviewProvider>().page);
                }
              : null,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.accentSoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.apartment_rounded,
                        color: AppColors.black,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            review.listingTitle ??
                                'Logement #${review.listingId}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${review.neighborhood ?? 'Quartier non renseigné'} • ${_date(review.createdAt)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 10,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    _status(review.publicationStatus),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _ratingBadge(review.rating),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        review.tenantName ?? 'Locataire',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (review.reportsCount > 0)
                      _countBadge(
                        Icons.flag_outlined,
                        '${review.reportsCount} signalement${review.reportsCount == 1 ? '' : 's'}',
                        AppColors.danger,
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  review.content,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, height: 1.45),
                ),
                if (canOpen) ...[
                  const SizedBox(height: 10),
                  const Divider(height: 1),
                  const SizedBox(height: 7),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        'Consulter le détail',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(width: 4),
                      Icon(
                        Icons.arrow_forward_rounded,
                        size: 15,
                        color: AppColors.textSecondary,
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _reportCard(AdminListingReviewReportModel report) {
    final canModerate =
        _can('admin.listing_reviews.moderate') || _can('moderate-review');
    return Container(
      key: ValueKey('review-report-${report.id}'),
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      padding: const EdgeInsets.all(14),
      decoration: _surfaceDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.dangerSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.flag_rounded,
                  size: 19,
                  color: AppColors.danger,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      report.listingTitle ?? 'Avis #${report.reviewId ?? '—'}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Signalement #${report.id} • ${_date(report.createdAt)}',
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _status(report.status),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.dangerSoft.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.report_gmailerrorred_outlined,
                  size: 17,
                  color: AppColors.danger,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    _reasonLabel(report.reason),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.danger,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if ((report.details ?? '').isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              report.details!,
              style: const TextStyle(fontSize: 12, height: 1.4),
            ),
          ],
          if ((report.reviewExcerpt ?? '').isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: AppColors.surfaceMuted,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'AVIS CONCERNÉ',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    report.reviewExcerpt!,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, height: 1.4),
                  ),
                  const SizedBox(height: 6),
                  _ratingBadge(report.reviewRating ?? 0),
                ],
              ),
            ),
          ],
          const SizedBox(height: 10),
          _reportPeople(report),
          if (report.decisionAction != null ||
              report.resolutionNote?.isNotEmpty == true) ...[
            const SizedBox(height: 10),
            const Divider(height: 1),
            const SizedBox(height: 9),
            if (report.decisionAction != null)
              Text(
                'Décision : ${_decisionLabel(report.decisionAction!)} • Agent : ${report.agentName ?? '—'}',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            if (report.resolutionNote?.isNotEmpty == true)
              Padding(
                padding: const EdgeInsets.only(top: 5),
                child: Text(
                  'Note : ${report.resolutionNote}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
          ],
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed:
                    report.reviewId == null ||
                        (!_can('admin.listing_reviews.view_details') &&
                            !_can('moderate-review'))
                    ? null
                    : () => Navigator.of(context).pushNamed(
                        AppRoutes.adminListingReviewDetail,
                        arguments: {'review_id': report.reviewId},
                      ),
                icon: const Icon(Icons.open_in_new_rounded, size: 16),
                label: const Text('Consulter l’avis'),
              ),
              if (canModerate &&
                  ['open', 'under_review', 'escalated'].contains(report.status))
                FilledButton.icon(
                  onPressed: () => _resolveReport(report),
                  icon: const Icon(Icons.fact_check_outlined, size: 17),
                  label: const Text('Traiter'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _resolveReport(AdminListingReviewReportModel report) async {
    final decision = await _decisionDialog(report);
    if (decision == null || !mounted) return;
    final ok = await context.read<AdminListingReviewProvider>().resolveReport(
      report.id,
      decision: decision['decision']!,
      reasonCode: decision['reason_code']!,
      adminNote: decision['admin_note']!,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Signalement traité.'
              : context.read<AdminListingReviewProvider>().error ??
                    'Échec du traitement.',
        ),
      ),
    );
  }

  Future<Map<String, String>?> _decisionDialog(
    AdminListingReviewReportModel report,
  ) async {
    String decision = 'start_review';
    String reason = 'other';
    final note = TextEditingController();
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Traiter le signalement'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: decision,
                  decoration: const InputDecoration(labelText: 'Décision'),
                  items: [
                    const DropdownMenuItem(
                      value: 'start_review',
                      child: Text('Commencer l’examen'),
                    ),
                    if (report.reviewStatus != 'hidden' ||
                        _can('admin.listing_reviews.restore') ||
                        _can('moderate-review'))
                      const DropdownMenuItem(
                        value: 'keep',
                        child: Text('Maintenir / publier ou rétablir'),
                      ),
                    if (_can('admin.listing_reviews.hide') ||
                        _can('moderate-review'))
                      const DropdownMenuItem(
                        value: 'hide',
                        child: Text('Masquer l’avis'),
                      ),
                    const DropdownMenuItem(
                      value: 'dismiss',
                      child: Text('Rejeter le signalement'),
                    ),
                    const DropdownMenuItem(
                      value: 'escalate',
                      child: Text('Escalader'),
                    ),
                  ],
                  onChanged: (v) =>
                      setDialogState(() => decision = v ?? decision),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: reason,
                  decoration: const InputDecoration(
                    labelText: 'Motif de décision',
                  ),
                  items: _reasonOptions.entries
                      .map(
                        (e) => DropdownMenuItem(
                          value: e.key,
                          child: Text(e.value),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setDialogState(() => reason = v ?? reason),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: note,
                  minLines: 3,
                  maxLines: 5,
                  decoration: const InputDecoration(
                    labelText: 'Note administrative obligatoire',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () {
                if (note.text.trim().length < 5) return;
                Navigator.pop(dialogContext, {
                  'decision': decision,
                  'reason_code': reason,
                  'admin_note': note.text.trim(),
                });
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

  Widget _pagination(
    int page,
    int lastPage,
    int totalCount,
    int visibleCount,
    ValueChanged<int> onPage,
  ) {
    final firstItem = totalCount == 0 ? 0 : (page - 1) * 20 + 1;
    final lastItem = (firstItem + visibleCount - 1).clamp(0, totalCount);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: _surfaceDecoration(),
        child: Row(
          children: [
            Expanded(
              child: Text(
                '$firstItem–$lastItem sur $totalCount',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            IconButton.filledTonal(
              visualDensity: VisualDensity.compact,
              tooltip: 'Page précédente',
              onPressed: page > 1 ? () => onPage(page - 1) : null,
              icon: const Icon(Icons.chevron_left),
            ),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 7),
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.surfaceMuted,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Text(
                '$page / $lastPage',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            IconButton.filledTonal(
              visualDensity: VisualDensity.compact,
              tooltip: 'Page suivante',
              onPressed: page < lastPage ? () => onPage(page + 1) : null,
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
      ),
    );
  }

  Widget _status(String status) {
    final label = switch (status) {
      'published' => 'Publié',
      'hidden' => 'Masqué',
      'pending' => 'En attente',
      'open' => 'Nouveau',
      'under_review' => 'En examen',
      'resolved' => 'Résolu',
      'dismissed' => 'Rejeté',
      'escalated' => 'Escaladé',
      _ => status,
    };
    final color = switch (status) {
      'published' || 'resolved' => const Color(0xFF167D54),
      'open' || 'pending' || 'under_review' => AppColors.accentPressed,
      'hidden' || 'dismissed' => AppColors.textSecondary,
      'escalated' => AppColors.danger,
      _ => AppColors.textMuted,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        maxLines: 1,
        style: TextStyle(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  String _reasonLabel(String reason) => _reasonOptions[reason] ?? reason;

  bool _can(String permission) {
    final user = context.read<AuthProvider>().user;
    return user?.isAdmin == true ||
        (user?.permissions.contains(permission) ?? false);
  }

  Widget _error(String message, VoidCallback retry) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: retry, child: const Text('Réessayer')),
        ],
      ),
    ),
  );

  static const Map<String, String> _reasonOptions = {
    'fake_review': 'Avis inventé',
    'insulting_content': 'Propos insultants',
    'harassment': 'Harcèlement ou menaces',
    'personal_information': 'Données personnelles',
    'irrelevant_content': 'Contenu hors sujet',
    'unrelated_content': 'Contenu hors sujet',
    'misleading_information': 'Informations trompeuses',
    'fraudulent_content': 'Informations trompeuses',
    'spam': 'Spam',
    'discriminatory_content': 'Propos discriminatoires',
    'no_policy_violation': 'Aucune violation constatée',
    'other': 'Autre motif',
  };
}
