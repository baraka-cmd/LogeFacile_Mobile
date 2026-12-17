import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/app_state_widgets.dart';
import '../../../../routes/app_routes.dart';
import '../../../auth/domain/entities/user_role.dart';
import '../../../navigation/presentation/widgets/role_based_drawer.dart';
import '../../../navigation/presentation/widgets/role_based_navigation.dart';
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
  int? _selectedListingId;
  String _selectedSort = 'newest';
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();

  List<(String, String)> get _filters => [
    ('all', 'Toutes'),
    ('pending', widget.ownerMode ? 'Nouvelles demandes' : 'En attente'),
    ('awaiting_tenant_confirmation', widget.ownerMode ? 'À confirmer par le locataire' : 'À confirmer'),
    ('reschedule_pending', 'Proposition reçue'),
    ('confirmed', 'Confirmées'),
    ('today', 'Aujourd’hui'),
    ('upcoming', 'À venir'),
    ('completed', 'Terminées'),
    ('no_show', 'Non honorées'),
    ('cancelled', 'Annulées'),
    ('rejected', 'Refusées'),
    ('expired', 'Expirées'),
  ];

  @override
  void initState() {
    super.initState();
    _selectedListingId = widget.listingId;
    _scrollController.addListener(_handleScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        final provider = context.read<VisitProvider>();
        if (widget.ownerMode && widget.listingId == null) {
          provider.loadOwnerListings();
        }
        provider.loadVisits(
          ownerMode: widget.ownerMode,
          refresh: true,
          listingId: _selectedListingId,
          sort: _selectedSort,
        );
      }
    });
  }

  void _handleScroll() {
    if (!_scrollController.hasClients) return;
    if (_scrollController.position.extentAfter < 320) {
      context.read<VisitProvider>().loadMoreVisits();
    }
  }

  void _selectFilter(String filter) {
    setState(() => _selectedFilter = filter);
    final status = [
      'pending',
      'awaiting_tenant_confirmation',
      'reschedule_pending',
      'confirmed',
      'completed',
      'no_show',
      'cancelled',
      'rejected',
      'expired',
    ].contains(filter) ? filter : null;
    final period = filter == 'today' || filter == 'upcoming'
        ? filter
        : null;
    context.read<VisitProvider>().loadVisits(
      ownerMode: widget.ownerMode,
      refresh: true,
      listingId: _selectedListingId,
      status: status,
      period: period,
      search: _searchController.text,
      sort: _selectedSort,
    );
  }

  Future<void> _loadCurrent(VisitProvider provider) {
    final filter = _selectedFilter;
    final status = [
      'pending',
      'awaiting_tenant_confirmation',
      'reschedule_pending',
      'confirmed',
      'completed',
      'no_show',
      'cancelled',
      'rejected',
      'expired',
    ].contains(filter) ? filter : null;
    return provider.loadVisits(
      ownerMode: widget.ownerMode,
      refresh: true,
      listingId: widget.listingId,
      status: status,
      period: filter == 'today' || filter == 'upcoming' ? filter : null,
      search: _searchController.text,
      sort: _selectedSort,
    );
  }

  int _countFor(VisitProvider provider, String filter) {
    if (filter == 'all') return provider.totalCount;
    if (filter == 'today') return provider.todayCount;
    if (filter == 'upcoming') return provider.upcomingCount;
    if (filter == 'completed') return provider.completedCount;
    if (filter == 'reschedule_pending') return provider.proposalsReceivedCount;
    return provider.statusCounts[filter] ?? 0;
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_handleScroll)
      ..dispose();
    _searchController.dispose();
    super.dispose();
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
                    : '${provider.totalCount} demande(s) envoyée(s)',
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
            onPressed: () => _loadCurrent(context.read<VisitProvider>()),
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
              onRetry: () => _loadCurrent(provider),
            );
          }

          final visits = provider.visits;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: TextField(
                  controller: _searchController,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _loadCurrent(provider),
                  decoration: InputDecoration(
                    hintText: widget.ownerMode
                        ? 'Rechercher une référence ou un locataire'
                        : 'Rechercher une référence ou un logement',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _searchController.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Effacer',
                            onPressed: () {
                              _searchController.clear();
                              _loadCurrent(provider);
                            },
                            icon: const Icon(Icons.close_rounded),
                          ),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: AppColors.borderColor),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: AppColors.borderColor),
                    ),
                  ),
                ),
              ),
              if (widget.ownerMode && widget.listingId == null &&
                  (provider.ownerListings.isNotEmpty || provider.isLoadingOwnerListings))
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: DropdownButtonFormField<int?>(
                    value: _selectedListingId,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: 'Filtrer par logement',
                      prefixIcon: const Icon(Icons.home_work_outlined),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: AppColors.borderColor),
                      ),
                    ),
                    items: [
                      const DropdownMenuItem<int?>(
                        value: null,
                        child: Text('Tous mes logements'),
                      ),
                      for (final listing in provider.ownerListings)
                        DropdownMenuItem<int?>(
                          value: listing.id,
                          child: Text(
                            listing.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: provider.isLoadingOwnerListings
                        ? null
                        : (listingId) {
                            setState(() => _selectedListingId = listingId);
                            _loadCurrent(provider);
                          },
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                child: DropdownButtonFormField<String>(
                  value: _selectedSort,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'Trier les visites',
                    prefixIcon: const Icon(Icons.sort_rounded),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: AppColors.borderColor),
                    ),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'newest', child: Text('Demandes récentes')),
                    DropdownMenuItem(value: 'oldest', child: Text('Demandes anciennes')),
                    DropdownMenuItem(value: 'appointment_asc', child: Text('Rendez-vous les plus proches')),
                    DropdownMenuItem(value: 'appointment_desc', child: Text('Rendez-vous les plus éloignés')),
                  ],
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() => _selectedSort = value);
                    _loadCurrent(provider);
                  },
                ),
              ),
              _buildSummary(provider),
              _buildFilters(provider),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () => _loadCurrent(provider),
                  color: AppColors.primary,
                  child: visits.isEmpty
                      ? _buildEmptyState()
                      : ListView.separated(
                          controller: _scrollController,
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                          itemCount: visits.length + (provider.hasMore ? 1 : 0),
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            if (index >= visits.length) {
                              return Padding(
                                padding: const EdgeInsets.symmetric(vertical: 18),
                                child: Center(
                                  child: provider.isLoadingMore
                                      ? const CircularProgressIndicator(
                                          color: AppColors.primary,
                                        )
                                      : TextButton(
                                          onPressed: provider.loadMoreVisits,
                                          child: const Text('Charger plus'),
                                        ),
                                ),
                              );
                            }
                            final visit = visits[index];
                            return VisitCard(
                              visit: visit,
                              ownerMode: widget.ownerMode,
                              onTap: () => Navigator.of(context).pushNamed(
                                AppRoutes.visitDetail,
                                arguments: {
                                  'visit_id': visit.id,
                                  'owner_mode': widget.ownerMode,
                                },
                              ),
                            );
                          },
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
            label: widget.ownerMode ? 'À traiter' : 'À confirmer',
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
                count: _countFor(provider, filter),
                selected: _selectedFilter == filter,
                onTap: () => _selectFilter(filter),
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
