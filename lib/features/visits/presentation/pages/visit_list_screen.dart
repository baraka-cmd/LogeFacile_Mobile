import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/app_state_widgets.dart';
import '../../../../routes/app_routes.dart';
import '../../../auth/domain/entities/user_role.dart';
import '../../../navigation/presentation/widgets/role_based_drawer.dart';
import '../../../navigation/presentation/widgets/role_based_navigation.dart';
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
    'pending' => 'action_required',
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
      'history' => (summary['cancelled'] ?? 0) +
          (summary['rejected'] ?? 0) +
          (summary['expired'] ?? 0) +
          (summary['completed'] ?? 0) +
          (summary['no_show'] ?? 0),
      _ => 0,
    };
  }

  Widget _buildSearchField() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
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
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: AppColors.borderColor.withValues(alpha: 0.7)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: AppColors.borderColor.withValues(alpha: 0.7)),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: widget.ownerMode && widget.listingId == null
          ? const RoleBasedDrawer()
          : null,
      bottomNavigationBar: widget.ownerMode && widget.listingId == null
          ? RoleBasedNavigation(
              roleItems: {UserRole.owner: RoleNavigationItems.ownerItems},
            )
          : null,
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Consumer<VisitProvider>(
          builder: (context, provider, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.listingId != null
                    ? 'Visites · ${widget.listingTitle ?? 'logement'}'
                    : widget.ownerMode
                    ? 'Visites reçues'
                    : 'Mes visites',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                widget.ownerMode
                    ? '${provider.pendingCount} demande(s) à traiter'
                    : '${provider.visits.length} demande(s) envoyée(s)',
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 10,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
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
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }
          if (provider.errorMessage != null && provider.visits.isEmpty) {
            return AppErrorState(
              message: provider.errorMessage!,
              onRetry: () => provider.loadVisits(
                ownerMode: widget.ownerMode,
                refresh: true,
                listingId: widget.listingId,
              ),
            );
          }

          final visits = _filteredVisits(provider.visits);
          return Column(
            children: [
              _buildSummary(provider),
              _buildSearchField(),
              _buildFilters(provider),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () async => _loadSelectedFilter(),
                  color: AppColors.primary,
                  child: visits.isEmpty
                      ? _buildEmptyState()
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
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                            itemCount: visits.length + (provider.isLoadingMore ? 1 : 0),
                            itemBuilder: (context, index) {
                              if (index >= visits.length) {
                                return const Padding(
                                  padding: EdgeInsets.all(18),
                                  child: Center(child: CircularProgressIndicator(color: AppColors.primary)),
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

  Widget _buildSummary(VisitProvider provider) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 14, 16, 4),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderColor.withValues(alpha: 0.6)),
      ),
      child: Row(
        children: [
          _SummaryItem(
            label: widget.ownerMode ? 'À traiter' : 'En attente',
            value: provider.pendingCount,
            color: AppColors.warning,
            icon: Icons.hourglass_top_rounded,
          ),
          _SummaryItem(
            label: 'Confirmées',
            value: provider.confirmedCount,
            color: AppColors.success,
            icon: Icons.check_circle_outline_rounded,
          ),
          _SummaryItem(
            label: 'Aujourd’hui',
            value: provider.todayCount,
            color: AppColors.info,
            icon: Icons.today_outlined,
          ),
        ],
      ),
    );
  }

  Widget _buildFilters(VisitProvider provider) {
    return SizedBox(
      height: 54,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        children: [
          for (final (filter, label) in _filters)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: _FilterChip(
                label: label,
                count: _countFor(provider.visits, filter),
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

  Widget _buildEmptyState() {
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
          color: AppColors.primary.withValues(alpha: 0.55),
        ),
        const SizedBox(height: 12),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 5),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 36),
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 12,
              color: AppColors.textSecondary,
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
    required this.icon,
  });

  final String label;
  final int value;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, size: 17, color: color),
          const SizedBox(height: 4),
          Text(
            '$value',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 9,
              color: AppColors.textSecondary,
            ),
          ),
        ],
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
      color: selected ? AppColors.primary : Colors.white,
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
                  ? AppColors.primary
                  : AppColors.borderColor.withValues(alpha: 0.75),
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
                  color: selected ? Colors.white : AppColors.textSecondary,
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
                        ? Colors.white.withValues(alpha: 0.9)
                        : AppColors.primary,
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
