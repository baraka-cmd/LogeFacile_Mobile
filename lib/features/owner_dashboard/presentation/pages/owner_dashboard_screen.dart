import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';

import '../../../../core/widgets/app_state_widgets.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../routes/app_routes.dart';
import '../../../auth/domain/entities/user_role.dart';
import '../../../listings/domain/entities/listing.dart';
import '../../../listings/presentation/pages/listing_detail_screen.dart';
import '../../../navigation/presentation/widgets/role_based_navigation.dart';
import '../../../navigation/presentation/widgets/role_based_drawer.dart';
import '../providers/owner_dashboard_provider.dart';
import '../../domain/entities/owner_dashboard.dart';

class OwnerDashboardScreen extends StatefulWidget {
  const OwnerDashboardScreen({super.key});

  @override
  State<OwnerDashboardScreen> createState() => _OwnerDashboardScreenState();
}

class _OwnerDashboardScreenState extends State<OwnerDashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<OwnerDashboardProvider>().load();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      drawer: const RoleBasedDrawer(),
      appBar: AppBar(
        title: const Text('Mon espace'),
        titleSpacing: 4,
        titleTextStyle: Theme.of(
          context,
        ).appBarTheme.titleTextStyle?.copyWith(fontSize: 16, letterSpacing: 0),
        actions: [
          IconButton(
            tooltip: 'Notifications',
            onPressed: () =>
                Navigator.pushNamed(context, AppRoutes.notifications),
            icon: const Icon(Icons.notifications_none),
          ),
          IconButton(
            tooltip: 'Mon profil',
            onPressed: () => Navigator.pushNamed(context, AppRoutes.profile),
            icon: const Icon(Icons.person_outline),
          ),
        ],
      ),
      bottomNavigationBar: RoleBasedNavigation(
        roleItems: {UserRole.owner: RoleNavigationItems.ownerItems},
      ),
      body: Consumer<OwnerDashboardProvider>(
        builder: (context, provider, _) {
          if (provider.loading && provider.dashboard == null) {
            return const _DashboardSkeleton();
          }
          if (provider.error != null && provider.dashboard == null) {
            return AppErrorState(
              message: provider.error!,
              onRetry: () => provider.load(),
            );
          }
          final dashboard = provider.dashboard;
          if (dashboard == null) {
            return const SizedBox.shrink();
          }

          return RefreshIndicator(
            color: Theme.of(context).colorScheme.primary,
            onRefresh: () => provider.load(refresh: true),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.primary, AppColors.successDark],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.18),
                        blurRadius: 16,
                        offset: const Offset(0, 7),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.home_work_outlined,
                          color: Colors.white,
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Bonjour ${dashboard.ownerName.isEmpty ? 'propriétaire' : dashboard.ownerName}',
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                    height: 1.2,
                                  ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              'Voici l’activité de vos logements. Gérez vos annonces et vos visites au même endroit.',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: Colors.white.withValues(alpha: 0.88),
                                    height: 1.35,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FilledButton.icon(
                    onPressed: () => Navigator.pushNamed(context, AppRoutes.listingForm),
                    icon: const Icon(Icons.add_home_outlined),
                    label: const Text('Ajouter un logement'),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Vue d’ensemble',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                _OwnerKpiGrid(
                  cards: [
                    _StatCard(
                      label: 'Demandes en attente',
                      value: dashboard.statistics.pendingVisits,
                      icon: Icons.pending_actions_outlined,
                      color: AppColors.warning,
                    ),
                    _StatCard(
                      label: 'Visites aujourd’hui',
                      value: dashboard.statistics.todayVisits,
                      icon: Icons.event_available_outlined,
                      color: AppColors.primary,
                    ),
                    _StatCard(
                      label: 'Logements disponibles',
                      value: dashboard.statistics.availableListings,
                      icon: Icons.home_outlined,
                      color: AppColors.success,
                    ),
                    _StatCard(
                      label: dashboard.statistics.publishedReviews == 0
                          ? 'Note moyenne'
                          : 'Note moyenne · ${dashboard.statistics.publishedReviews} avis',
                      value: dashboard.statistics.averageRating,
                      icon: Icons.star_outline,
                      color: AppColors.warning,
                      suffix: dashboard.statistics.publishedReviews == 0 ? null : '/5',
                      emptyValueLabel: dashboard.statistics.publishedReviews == 0
                          ? 'Pas encore d’avis'
                          : null,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _DashboardCountChip(label: 'Annonces', value: dashboard.statistics.totalListings),
                    _DashboardCountChip(label: 'Loués', value: dashboard.statistics.rentedListings),
                    _DashboardCountChip(label: 'Brouillons', value: dashboard.statistics.draftListings),
                    _DashboardCountChip(label: 'À corriger', value: dashboard.statistics.listingsNeedingAttention),
                    _DashboardCountChip(label: 'À venir', value: dashboard.statistics.upcomingVisits),
                    _DashboardCountChip(label: 'Avis sans réponse', value: dashboard.statistics.unansweredReviews),
                  ],
                ),
                if (!dashboard.onboarding.dismissed && dashboard.onboarding.completedCount < dashboard.onboarding.totalCount) ...[
                  const SizedBox(height: 24),
                  Card(
                    color: Theme.of(context).cardTheme.color,
                    elevation: Theme.of(context).brightness == Brightness.dark
                        ? 1
                        : 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: BorderSide(
                        color: Theme.of(context).dividerColor.withValues(
                          alpha: Theme.of(context).brightness == Brightness.dark
                              ? 0.6
                              : 0.8,
                        ),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Préparez votre espace propriétaire',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 8),
                          LinearProgressIndicator(
                            value: dashboard.onboarding.progress,
                            minHeight: 8,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            '${dashboard.onboarding.completedCount}/${dashboard.onboarding.totalCount} étapes terminées',
                          ),
                          const SizedBox(height: 10),
                          ...dashboard.onboarding.steps.map((step) {
                            final colors = Theme.of(context).colorScheme;
                            return InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () {
                                if (step.action == 'listing_detail' &&
                                    step.listingId != null) {
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => ListingDetailScreen(
                                        listingId: step.listingId!,
                                        ownerPreview: true,
                                      ),
                                    ),
                                  );
                                  return;
                                }
                                final route = _routeForOnboardingAction(step.action);
                                if (route != null) {
                                  Navigator.pushNamed(context, route);
                                }
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 9,
                                  horizontal: 4,
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 24,
                                      height: 24,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: step.completed
                                            ? colors.primary
                                            : Colors.transparent,
                                        border: Border.all(
                                          color: step.completed
                                              ? colors.primary
                                              : colors.outline,
                                          width: 1.6,
                                        ),
                                      ),
                                      child: step.completed
                                          ? const Icon(
                                              Icons.check,
                                              size: 15,
                                              color: Colors.white,
                                            )
                                          : null,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        step.title,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.w500,
                                            ),
                                      ),
                                    ),
                                    Icon(
                                      Icons.chevron_right,
                                      color: colors.onSurfaceVariant,
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: () async {
                                if (!mounted) return;
                                final messenger = ScaffoldMessenger.of(context);
                                final provider = context
                                    .read<OwnerDashboardProvider>();
                                final success = await provider
                                    .dismissOnboarding();
                                if (!mounted) return;
                                if (success) {
                                  messenger.showSnackBar(
                                    const SnackBar(
                                      content: Text('Checklist masquée'),
                                    ),
                                  );
                                }
                              },
                              child: const Text('Masquer'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ] else if (dashboard.onboarding.dismissed && dashboard.onboarding.completedCount < dashboard.onboarding.totalCount) ...[
                  const SizedBox(height: 16),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final provider = context.read<OwnerDashboardProvider>();
                        final messenger = ScaffoldMessenger.of(context);
                        final success = await provider.reopenOnboarding();
                        if (!mounted || !success) return;
                        messenger.showSnackBar(
                          const SnackBar(content: Text('Checklist réouverte')),
                        );
                      },
                      icon: const Icon(Icons.visibility_outlined),
                      label: const Text('Afficher la checklist'),
                    ),
                  ),
                ],
                if (dashboard.alerts.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Text(
                    'Alertes importantes',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ...dashboard.alerts.map(
                    (alert) => Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: Material(
                        color: Theme.of(context).cardTheme.color,
                        borderRadius: BorderRadius.circular(14),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () {
                            final route = switch (alert.action) {
                              'owner_reviews' => AppRoutes.ownerReviews,
                              'owner_listings_attention' => AppRoutes.myListings,
                              _ => AppRoutes.ownerVisits,
                            };
                            Navigator.pushNamed(context, route);
                          },
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: Theme.of(
                                  context,
                                ).colorScheme.outlineVariant,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.secondaryContainer,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(
                                    Icons.notifications_active_outlined,
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSecondaryContainer,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        alert.title,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleSmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                      Text(
                                        alert.message,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(
                                              color: Theme.of(
                                                context,
                                              ).colorScheme.onSurfaceVariant,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(
                                  Icons.chevron_right,
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                Text(
                  'Demandes à examiner',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                if (dashboard.pendingVisits.isEmpty)
                  const _OwnerInlineEmpty(
                    icon: Icons.pending_actions_outlined,
                    title: 'Aucune demande en attente',
                    message: 'Les nouvelles demandes à traiter apparaîtront ici.',
                  )
                else
                  ...dashboard.pendingVisits
                      .take(3)
                      .map((visit) => _OwnerVisitTile(visit: visit)),
                const SizedBox(height: 20),
                Text(
                  'Visites du jour',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                if (dashboard.todayVisits.isEmpty)
                  const _OwnerInlineEmpty(
                    icon: Icons.today_outlined,
                    title: 'Aucune visite aujourd’hui',
                    message: 'Vos rendez-vous confirmés du jour apparaîtront ici.',
                  )
                else
                  ...dashboard.todayVisits
                      .take(3)
                      .map((visit) => _OwnerVisitTile(visit: visit)),
                const SizedBox(height: 20),
                Text(
                  'Activité récente',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                if (dashboard.recentVisits.isEmpty)
                  const _OwnerInlineEmpty(
                    icon: Icons.history_outlined,
                    title: 'Aucune activité récente',
                    message: 'Les visites terminées ou passées apparaîtront ici.',
                  )
                else
                  ...dashboard.recentVisits
                      .take(3)
                      .map((visit) => _OwnerVisitTile(visit: visit)),
                const SizedBox(height: 20),
                Text(
                  'Prochaines visites',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                if (dashboard.upcomingVisits.isEmpty)
                  const _OwnerInlineEmpty(
                    icon: Icons.calendar_today_outlined,
                    title: 'Aucune visite programmée',
                    message: 'Les visites confirmées seront listées ici.',
                  )
                else
                  ...dashboard.upcomingVisits
                      .take(3)
                      .map((visit) => _OwnerVisitTile(visit: visit)),
                const SizedBox(height: 20),
                Text(
                  'Avis récents',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                if (dashboard.recentReviews.isEmpty)
                  const _OwnerInlineEmpty(
                    icon: Icons.reviews_outlined,
                    title: 'Aucun avis pour le moment',
                    message:
                        'Les avis publiés sur vos logements apparaîtront ici.',
                  )
                else
                  ...dashboard.recentReviews
                      .take(3)
                      .map((review) => _OwnerReviewTile(review: review)),
                const SizedBox(height: 24),
                Text(
                  'Actions rapides',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                _OwnerQuickActionGrid(
                  actions: [
                    _ActionButton(
                      label: 'Ajouter un logement',
                      icon: Icons.add_home_outlined,
                      onTap: () =>
                          Navigator.pushNamed(context, AppRoutes.listingForm),
                    ),
                    _ActionButton(
                      label: 'Mes annonces',
                      icon: Icons.list_alt_outlined,
                      onTap: () =>
                          Navigator.pushNamed(context, AppRoutes.myListings),
                    ),
                    _ActionButton(
                      label: 'Disponibles',
                      icon: Icons.home_outlined,
                      onTap: () => Navigator.pushNamed(
                        context,
                        AppRoutes.myListings,
                        arguments: {'availabilityStatus': 'available'},
                      ),
                    ),
                    _ActionButton(
                      label: 'Loués',
                      icon: Icons.key_outlined,
                      onTap: () => Navigator.pushNamed(
                        context,
                        AppRoutes.myListings,
                        arguments: {'availabilityStatus': 'rented'},
                      ),
                    ),
                    _ActionButton(
                      label: 'Visites reçues',
                      icon: Icons.event_note_outlined,
                      onTap: () =>
                          Navigator.pushNamed(context, AppRoutes.ownerVisits),
                    ),
                    _ActionButton(
                      label: 'Avis reçus',
                      icon: Icons.star_outline_rounded,
                      onTap: () =>
                          Navigator.pushNamed(context, AppRoutes.ownerReviews),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Text(
                  'Dernières annonces publiées',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                if (dashboard.recentListings.isEmpty)
                  _OwnerListingsEmpty(
                    onAction: () =>
                        Navigator.pushNamed(context, AppRoutes.listingForm),
                  )
                else
                  ...dashboard.recentListings.map(
                    (listing) => _ListingTile(listing: listing),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  String? _routeForOnboardingAction(String action) {
    return switch (action) {
      'owner_profile' || 'owner_verification' => AppRoutes.profile,
      'create_listing' => AppRoutes.listingForm,
      'manage_listings' || 'listing_detail' => AppRoutes.myListings,
      _ => null,
    };
  }
}

class _DashboardCountChip extends StatelessWidget {
  final String label;
  final int value;

  const _DashboardCountChip({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Chip(
      label: Text('$label · $value'),
      visualDensity: VisualDensity.compact,
      side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
    );
  }
}

class _ListingStatusBadge extends StatelessWidget {
  final String label;

  const _ListingStatusBadge({required this.label});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: colors.secondaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: colors.onSecondaryContainer,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final num value;
  final IconData icon;
  final Color color;
  final String? suffix;
  final String? emptyValueLabel;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    this.color = AppColors.primary,
    this.suffix,
    this.emptyValueLabel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final displayValue = emptyValueLabel ?? (value is double
        ? value.toStringAsFixed(value == 0 ? 0 : 1)
        : value.toString());
    return Container(
      constraints: const BoxConstraints(minHeight: 118),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.cardTheme.color ?? colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.035),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 8),
          Text(
            '$displayValue${suffix ?? ''}',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              height: 1,
              color: colors.onSurface,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _OwnerKpiGrid extends StatelessWidget {
  final List<Widget> cards;

  const _OwnerKpiGrid({required this.cards});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - 12) / 2;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: cards
              .map((card) => SizedBox(width: width, child: card))
              .toList(),
        );
      },
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const _ActionButton({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Material(
      color: theme.cardTheme.color ?? colors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 58),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: colors.outlineVariant),
          ),
          child: Row(
            children: [
              Icon(icon, size: 20, color: colors.primary),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: colors.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Icon(
                Icons.chevron_right,
                size: 18,
                color: colors.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OwnerQuickActionGrid extends StatelessWidget {
  final List<Widget> actions;

  const _OwnerQuickActionGrid({required this.actions});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - 10) / 2;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: actions
              .map((action) => SizedBox(width: width, child: action))
              .toList(),
        );
      },
    );
  }
}

class _ListingTile extends StatelessWidget {
  final Listing listing;

  const _ListingTile({required this.listing});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Theme.of(context).cardTheme.color,
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(9),
          child: listing.galleryUrls.isNotEmpty
              ? Image.network(
                  listing.galleryUrls.first,
                  width: 54,
                  height: 54,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const SizedBox(
                    width: 54,
                    height: 54,
                    child: Icon(Icons.home_work_outlined),
                  ),
                )
              : const SizedBox(
                  width: 54,
                  height: 54,
                  child: Icon(Icons.home_work_outlined),
                ),
        ),
        title: Text(listing.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(
          '${listing.neighborhood} • ${listing.monthlyRent.toStringAsFixed(0)} ${listing.currency}',
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _ListingStatusBadge(
              label: listing.isRented
                  ? 'Loué'
                  : listing.moderationStatus == 'flagged'
                      ? 'À corriger'
                      : listing.isAvailable
                          ? 'Disponible'
                          : listing.status,
            ),
            const Icon(Icons.chevron_right),
          ],
        ),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => ListingDetailScreen(
              listingId: listing.id,
              ownerPreview: true,
            ),
          ),
        ),
      ),
    );
  }
}

class _OwnerVisitTile extends StatelessWidget {
  final OwnerRecentVisit visit;

  const _OwnerVisitTile({required this.visit});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final date = visit.scheduledAt?.toLocal();
    final dateLabel = date == null
        ? visit.status
        : '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')} à ${date.hour.toString().padLeft(2, '0')}h${date.minute.toString().padLeft(2, '0')}';
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: theme.cardTheme.color ?? theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.event_outlined, color: AppColors.primary),
        ),
        title: Text(
          visit.listingTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: theme.colorScheme.onSurface,
          ),
        ),
        subtitle: Text(
          '${visit.tenantName} • $dateLabel',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        trailing: Icon(
          Icons.chevron_right,
          color: theme.colorScheme.onSurfaceVariant,
        ),
        onTap: () => Navigator.pushNamed(
          context,
          AppRoutes.visitDetail,
          arguments: {'visit_id': visit.id, 'owner_mode': true},
        ),
      ),
    );
  }
}

class _OwnerReviewTile extends StatelessWidget {
  final OwnerRecentReview review;

  const _OwnerReviewTile({required this.review});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: theme.cardTheme.color ?? theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: AppColors.warning.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.star, color: AppColors.warning),
        ),
        title: Text(
          '${review.rating}/5 • ${review.listingTitle}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: theme.colorScheme.onSurface,
          ),
        ),
        subtitle: Text(
          review.content?.trim().isNotEmpty == true
              ? review.content!.trim()
              : 'Avis publié par ${review.tenantName}',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        trailing: Icon(
          Icons.chevron_right,
          color: theme.colorScheme.onSurfaceVariant,
        ),
        onTap: () => Navigator.pushNamed(
          context,
          AppRoutes.ownerReviews,
          arguments: {'listing_id': review.listingId},
        ),
      ),
    );
  }
}

class _OwnerInlineEmpty extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;

  const _OwnerInlineEmpty({
    required this.icon,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardTheme.color ?? colors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Row(
        children: [
          Icon(icon, color: colors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colors.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  message,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OwnerListingsEmpty extends StatelessWidget {
  final VoidCallback onAction;

  const _OwnerListingsEmpty({required this.onAction});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.cardTheme.color ?? colors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: colors.primaryContainer,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(
              Icons.home_work_outlined,
              size: 30,
              color: colors.onPrimaryContainer,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Aucune annonce pour le moment',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              color: colors.onSurface,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'Publiez votre premier logement pour commencer à recevoir des demandes de visite.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: onAction,
            icon: const Icon(Icons.add_home_outlined),
            label: const Text('Ajouter un logement'),
          ),
        ],
      ),
    );
  }
}

class _DashboardSkeleton extends StatelessWidget {
  const _DashboardSkeleton();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Shimmer.fromColors(
      baseColor: isDark ? const Color(0xFF1D2621) : const Color(0xFFE5E7EB),
      highlightColor: isDark
          ? const Color(0xFF35423A)
          : const Color(0xFFF9FAFB),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: List.generate(
          6,
          (_) => Container(
            height: 72,
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: Theme.of(context).cardTheme.color ?? Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ),
    );
  }
}
