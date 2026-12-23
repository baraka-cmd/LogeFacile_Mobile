import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../../../core/widgets/app_state_widgets.dart';
import '../../../../../routes/app_routes.dart';
import '../../../../../shared/widgets/navigation/logefacile_drawer.dart';
import '../../../../../shared/widgets/navigation/logefacile_app_bar.dart';
import '../../../../../shared/widgets/navigation/logefacile_bottom_navigation.dart';
import '../../domain/entities/visit.dart';
import '../providers/visit_provider.dart';
import '../widgets/visit_card.dart';

class VisitListScreen extends StatefulWidget {
  const VisitListScreen({
    super.key,
    required this.ownerMode,
    this.listingId,
    this.listingTitle,
  });

  final bool ownerMode;
  final int? listingId;
  final String? listingTitle;

  @override
  State<VisitListScreen> createState() => _VisitListScreenState();
}

class _VisitListScreenState extends State<VisitListScreen> {
  String _selectedFilter = 'all';
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;

  static const _filters = [
    ('all', 'Toutes'),
    ('pending', 'À traiter'),
    ('confirmed', 'Confirmées'),
    ('today', 'Aujourd’hui'),
    ('upcoming', 'À venir'),
    ('completed', 'Terminées'),
    ('history', 'Historique'),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<VisitProvider>().loadVisits(
          ownerMode: widget.ownerMode,
          listingId: widget.listingId,
          category: _categoryForFilter(_selectedFilter),
        );
      }
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  String? _categoryForFilter(String filter) => switch (filter) {
    'pending' => widget.ownerMode ? 'action_required' : 'pending',
    'confirmed' => 'confirmed',
    'today' => 'today',
    'upcoming' => 'upcoming',
    'completed' => 'completed',
    'history' => 'history',
    _ => null,
  };

  void _loadSelectedFilter({bool refresh = true, String? search}) {
    context.read<VisitProvider>().loadVisits(
      ownerMode: widget.ownerMode,
      refresh: refresh,
      listingId: widget.listingId,
      search: search ?? _searchController.text,
      category: _categoryForFilter(_selectedFilter),
    );
  }

  List<Visit> _filteredVisits(List<Visit> visits) => visits;

  int _countFor(VisitProvider provider, String filter) {
    final summary = provider.summary;
    return switch (filter) {
      'all' => provider.total,
      'pending' => provider.pendingCount,
      'confirmed' => summary['confirmed'] ?? 0,
      'today' => summary['today'] ?? 0,
      'upcoming' => summary['upcoming'] ?? 0,
      'completed' => summary['completed'] ?? 0,
      'history' =>
        (summary['cancelled'] ?? 0) +
            (summary['rejected'] ?? 0) +
            (summary['expired'] ?? 0) +
            (summary['completed'] ?? 0) +
            (summary['no_show'] ?? 0),
      _ => 0,
    };
  }

  Widget _buildSearchField(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 5),
      child: TextField(
        controller: _searchController,
        textInputAction: TextInputAction.search,
        onChanged: (value) {
          setState(() {});
          _searchDebounce?.cancel();
          _searchDebounce = Timer(const Duration(milliseconds: 400), () {
            if (mounted) _loadSelectedFilter(search: value);
          });
        },
        decoration: InputDecoration(
          hintText: 'Référence, locataire, logement ou quartier',
          prefixIcon: const Icon(Icons.search_rounded),
          suffixIcon: _searchController.text.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Effacer la recherche',
                  onPressed: () {
                    _searchController.clear();
                    _loadSelectedFilter();
                    setState(() {});
                  },
                  icon: const Icon(Icons.close_rounded),
                ),
          filled: true,
          fillColor: theme.colorScheme.surface,
          contentPadding: const EdgeInsets.symmetric(vertical: 15),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(17),
            borderSide: BorderSide(color: theme.colorScheme.outlineVariant),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(17),
            borderSide: BorderSide(
              color: theme.colorScheme.outlineVariant.withValues(alpha: .8),
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(17),
            borderSide: const BorderSide(
              color: AppColors.accentPressed,
              width: 1.5,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: widget.listingId == null ? const LogeFacileDrawer() : null,
      bottomNavigationBar: widget.listingId == null
          ? const LogeFacileBottomNavigation()
          : null,
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerLowest,
      appBar: widget.listingId == null
          ? LogeFacileAppBar(
              title: widget.ownerMode ? 'Visites reçues' : 'Mes visites',
              actions: [
                IconButton(
                  tooltip: 'Actualiser',
                  onPressed: () => _loadSelectedFilter(),
                  icon: const Icon(Icons.refresh_rounded),
                ),
              ],
            )
          : AppBar(
              title: Text('Visites · ${widget.listingTitle ?? 'logement'}'),
              leading: IconButton(
                tooltip: 'Retour',
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.arrow_back),
              ),
              actions: [
                IconButton(
                  tooltip: 'Actualiser',
                  onPressed: () => _loadSelectedFilter(),
                  icon: const Icon(Icons.refresh_rounded),
                ),
              ],
            ),
      body: Consumer<VisitProvider>(
        builder: (context, provider, _) {
          if (provider.isLoading && provider.visits.isEmpty) {
            return Center(
              child: CircularProgressIndicator(
                color: Theme.of(context).colorScheme.primary,
              ),
            );
          }
          if (provider.errorMessage != null && provider.visits.isEmpty) {
            return AppErrorState(
              message: provider.errorMessage!,
              onRetry: () => _loadSelectedFilter(),
            );
          }

          final visits = _filteredVisits(provider.visits);
          return Column(
            children: [
              _buildSummary(context, provider),
              _buildSearchField(context),
              _buildFilters(context, provider),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () async => _loadSelectedFilter(),
                  color: Theme.of(context).colorScheme.primary,
                  child: visits.isEmpty
                      ? _buildEmptyState(context)
                      : NotificationListener<ScrollNotification>(
                          onNotification: (notification) {
                            if (notification.metrics.extentAfter < 320 &&
                                provider.hasMore &&
                                !provider.isLoadingMore) {
                              provider.loadMore();
                            }
                            return false;
                          },
                          child: ListView.builder(
                            key: const ValueKey('owner-visits-list'),
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                            itemCount:
                                visits.length +
                                (provider.isLoadingMore ? 1 : 0),
                            itemBuilder: (context, index) {
                              if (index >= visits.length) {
                                return Padding(
                                  padding: EdgeInsets.all(18),
                                  child: Center(
                                    child: CircularProgressIndicator(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.primary,
                                    ),
                                  ),
                                );
                              }
                              final visit = visits[index];
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: VisitCard(
                                  visit: visit,
                                  ownerMode: widget.ownerMode,
                                  onTap: () => Navigator.of(context).pushNamed(
                                    AppRoutes.visitDetail,
                                    arguments: {
                                      'visit_id': visit.id,
                                      'owner_mode': widget.ownerMode,
                                    },
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSummary(BuildContext context, VisitProvider provider) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 14, 16, 2),
      child: Row(
        children: [
          _SummaryItem(
            label: widget.ownerMode ? 'À traiter' : 'En attente',
            value: provider.pendingCount,
            color: AppColors.accentPressed,
            surfaceColor: AppColors.accentSoft,
            icon: Icons.hourglass_top_rounded,
          ),
          const SizedBox(width: 8),
          _SummaryItem(
            label: 'Confirmées',
            value: provider.confirmedCount,
            color: theme.colorScheme.secondary,
            surfaceColor: theme.colorScheme.surface,
            icon: Icons.check_circle_outline_rounded,
          ),
          const SizedBox(width: 8),
          _SummaryItem(
            label: 'Aujourd’hui',
            value: provider.todayCount,
            color: AppColors.textSecondary,
            surfaceColor: theme.colorScheme.surface,
            icon: Icons.today_outlined,
          ),
        ],
      ),
    );
  }

  Widget _buildFilters(BuildContext context, VisitProvider provider) {
    return SizedBox(
      height: 58,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        children: [
          for (final (filter, label) in _filters)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: _FilterChip(
                label: filter == 'pending' && !widget.ownerMode
                    ? 'En attente'
                    : label,
                count: _countFor(provider, filter),
                selected: _selectedFilter == filter,
                onTap: () {
                  setState(() => _selectedFilter = filter);
                  _loadSelectedFilter();
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final title = _selectedFilter == 'all'
        ? 'Aucune visite pour le moment'
        : 'Aucune visite dans cette catégorie';
    final message = _selectedFilter == 'all'
        ? widget.ownerMode
              ? 'Les demandes de visite de vos logements apparaîtront ici.'
              : 'Vos demandes et leurs mises à jour apparaîtront ici.'
        : 'Essayez un autre filtre pour consulter vos visites.';
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: 95),
        Icon(
          Icons.event_busy_outlined,
          size: 52,
          color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.55),
        ),
        const SizedBox(height: 12),
        Text(
          title,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 5),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 36),
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 12,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}

class _SummaryItem extends StatelessWidget {
  const _SummaryItem({
    required this.label,
    required this.value,
    required this.color,
    required this.surfaceColor,
    required this.icon,
  });

  final String label;
  final int value;
  final Color color;
  final Color surfaceColor;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: color.withValues(alpha: .18)),
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 15, color: color),
                const SizedBox(width: 6),
                Text(
                  '$value',
                  key: ValueKey('visit-summary-value-$label'),
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 9,
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected
          ? AppColors.accent
          : Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: selected
                  ? AppColors.accentPressed
                  : Theme.of(
                      context,
                    ).colorScheme.outlineVariant.withValues(alpha: 0.75),
            ),
          ),
          child: Row(
            children: [
              Text(
                label,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: selected
                      ? AppColors.black
                      : Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              if (count > 0) ...[
                const SizedBox(width: 6),
                Text(
                  '$count',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: selected
                        ? AppColors.black.withValues(alpha: .75)
                        : AppColors.accentPressed,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
