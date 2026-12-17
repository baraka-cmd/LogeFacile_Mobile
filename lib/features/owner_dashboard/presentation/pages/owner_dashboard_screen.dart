import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/widgets/app_state_widgets.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../routes/app_routes.dart';
import '../../../auth/domain/entities/user_role.dart';
import '../../../listings/presentation/pages/listing_detail_screen.dart';
import '../../../navigation/presentation/widgets/role_based_navigation.dart';
import '../../../navigation/presentation/widgets/role_based_drawer.dart';
import '../providers/owner_dashboard_provider.dart';
import '../widgets/owner_dashboard_components.dart';

class OwnerDashboardScreen extends StatefulWidget {
  final bool showOnboarding;

  const OwnerDashboardScreen({super.key, this.showOnboarding = false});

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
            return const OwnerDashboardSkeleton();
          }
          if (provider.error != null && provider.dashboard == null) {
            if (provider.status == OwnerDashboardStatus.unauthorized ||
                provider.status == OwnerDashboardStatus.forbidden) {
              final unauthorized =
                  provider.status == OwnerDashboardStatus.unauthorized;
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        unauthorized
                            ? Icons.lock_clock_outlined
                            : Icons.no_accounts_outlined,
                        size: 42,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(height: 14),
                      Text(
                        unauthorized
                            ? 'Votre session a expiré.'
                            : 'Cet espace est réservé aux propriétaires.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        unauthorized
                            ? 'Reconnectez-vous pour retrouver vos annonces et vos visites.'
                            : 'Le compte connecté ne possède pas les autorisations nécessaires.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 18),
                      FilledButton(
                        onPressed: () => Navigator.pushNamed(
                          context,
                          unauthorized ? AppRoutes.login : AppRoutes.home,
                        ),
                        child: Text(
                          unauthorized ? 'Se connecter' : 'Retour à l’accueil',
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }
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
                if (provider.error != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.errorContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Actualisation impossible. Les dernières données chargées sont conservées.',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context).colorScheme.onErrorContainer,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () => provider.load(refresh: true),
                          child: const Text('Réessayer'),
                        ),
                      ],
                    ),
                  ),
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
                        child: dashboard.ownerAvatarUrl != null &&
                                dashboard.ownerAvatarUrl!.trim().isNotEmpty
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(14),
                                child: Image.network(
                                  dashboard.ownerAvatarUrl!,
                                  width: 48,
                                  height: 48,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => const Icon(
                                    Icons.home_work_outlined,
                                    color: Colors.white,
                                    size: 26,
                                  ),
                                ),
                              )
                            : const Icon(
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
                OwnerDashboardKpiGrid(
                  cards: [
                    OwnerDashboardStatCard(
                      label: 'Demandes en attente',
                      value: dashboard.statistics.pendingVisits,
                      icon: Icons.pending_actions_outlined,
                      color: AppColors.warning,
                    ),
                    OwnerDashboardStatCard(
                      label: 'Visites aujourd’hui',
                      value: dashboard.statistics.todayVisits,
                      icon: Icons.event_available_outlined,
                      color: AppColors.primary,
                    ),
                    OwnerDashboardStatCard(
                      label: 'Logements disponibles',
                      value: dashboard.statistics.availableListings,
                      icon: Icons.home_outlined,
                      color: AppColors.success,
                    ),
                    OwnerDashboardStatCard(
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
                    OwnerDashboardCountChip(label: 'Annonces', value: dashboard.statistics.totalListings),
                    OwnerDashboardCountChip(label: 'Loués', value: dashboard.statistics.rentedListings),
                    OwnerDashboardCountChip(label: 'Brouillons', value: dashboard.statistics.draftListings),
                    OwnerDashboardCountChip(label: 'À corriger', value: dashboard.statistics.listingsNeedingAttention),
                    OwnerDashboardCountChip(label: 'À venir', value: dashboard.statistics.upcomingVisits),
                    OwnerDashboardCountChip(label: 'Avis reçus', value: dashboard.statistics.totalReviews),
                    OwnerDashboardCountChip(label: 'Avis sans réponse', value: dashboard.statistics.unansweredReviews),
                  ],
                ),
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
                              'owner_profile' || 'owner_email_verification' =>
                                AppRoutes.profile,
                              'owner_listings_attention' || 'owner_listings_drafts' =>
                                AppRoutes.myListings,
                              _ => AppRoutes.ownerVisits,
                            };
                            final arguments = switch (alert.action) {
                              'owner_listings_attention' => {'initialFilter': 'flagged'},
                              'owner_listings_drafts' => {'initialFilter': 'draft'},
                              _ => null,
                            };
                            Navigator.pushNamed(context, route, arguments: arguments);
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
                if (dashboard.visitTrend.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  OwnerDashboardVisitTrendChart(points: dashboard.visitTrend),
                ],
                Text(
                  'Demandes à examiner',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                if (dashboard.pendingVisits.isEmpty)
                  const OwnerDashboardInlineEmpty(
                    icon: Icons.pending_actions_outlined,
                    title: 'Aucune demande en attente',
                    message: 'Les nouvelles demandes à traiter apparaîtront ici.',
                  )
                else
                  ...dashboard.pendingVisits
                      .take(3)
                      .map((visit) => OwnerDashboardVisitTile(visit: visit)),
                const SizedBox(height: 20),
                Text(
                  'Visites du jour',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                if (dashboard.todayVisits.isEmpty)
                  const OwnerDashboardInlineEmpty(
                    icon: Icons.today_outlined,
                    title: 'Aucune visite aujourd’hui',
                    message: 'Vos rendez-vous confirmés du jour apparaîtront ici.',
                  )
                else
                  ...dashboard.todayVisits
                      .take(3)
                      .map((visit) => OwnerDashboardVisitTile(visit: visit)),
                const SizedBox(height: 20),
                Text(
                  'Activité récente',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                if (dashboard.recentVisits.isEmpty)
                  const OwnerDashboardInlineEmpty(
                    icon: Icons.history_outlined,
                    title: 'Aucune activité récente',
                    message: 'Les visites terminées ou passées apparaîtront ici.',
                  )
                else
                  ...dashboard.recentVisits
                      .take(3)
                      .map((visit) => OwnerDashboardVisitTile(visit: visit)),
                const SizedBox(height: 20),
                Text(
                  'Prochaines visites',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                if (dashboard.upcomingVisits.isEmpty)
                  const OwnerDashboardInlineEmpty(
                    icon: Icons.calendar_today_outlined,
                    title: 'Aucune visite programmée',
                    message: 'Les visites confirmées seront listées ici.',
                  )
                else
                  ...dashboard.upcomingVisits
                      .take(3)
                      .map((visit) => OwnerDashboardVisitTile(visit: visit)),
                const SizedBox(height: 20),
                Text(
                  'Avis récents',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                if (dashboard.recentReviews.isEmpty)
                  const OwnerDashboardInlineEmpty(
                    icon: Icons.reviews_outlined,
                    title: 'Aucun avis pour le moment',
                    message:
                        'Les avis publiés sur vos logements apparaîtront ici.',
                  )
                else
                  ...dashboard.recentReviews
                      .take(3)
                      .map((review) => OwnerDashboardReviewTile(review: review)),
                const SizedBox(height: 24),
                Text(
                  'Actions rapides',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                OwnerDashboardQuickActionGrid(
                  actions: [
                    OwnerDashboardActionButton(
                      label: 'Ajouter un logement',
                      icon: Icons.add_home_outlined,
                      onTap: () =>
                          Navigator.pushNamed(context, AppRoutes.listingForm),
                    ),
                    OwnerDashboardActionButton(
                      label: 'Mes annonces',
                      icon: Icons.list_alt_outlined,
                      onTap: () =>
                          Navigator.pushNamed(context, AppRoutes.myListings),
                    ),
                    OwnerDashboardActionButton(
                      label: 'Disponibles',
                      icon: Icons.home_outlined,
                      onTap: () => Navigator.pushNamed(
                        context,
                        AppRoutes.myListings,
                        arguments: {'availabilityStatus': 'available'},
                      ),
                    ),
                    OwnerDashboardActionButton(
                      label: 'Loués',
                      icon: Icons.key_outlined,
                      onTap: () => Navigator.pushNamed(
                        context,
                        AppRoutes.myListings,
                        arguments: {'availabilityStatus': 'rented'},
                      ),
                    ),
                    OwnerDashboardActionButton(
                      label: 'Visites reçues',
                      icon: Icons.event_note_outlined,
                      onTap: () =>
                          Navigator.pushNamed(context, AppRoutes.ownerVisits),
                    ),
                    OwnerDashboardActionButton(
                      label: 'Avis reçus',
                      icon: Icons.star_outline_rounded,
                      onTap: () =>
                          Navigator.pushNamed(context, AppRoutes.ownerReviews),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                if (widget.showOnboarding || (!dashboard.onboarding.dismissed && dashboard.onboarding.completedCount < dashboard.onboarding.totalCount)) ...[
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
                              onPressed: widget.showOnboarding
                                  ? () => Navigator.of(context).pop()
                                  : () async {
                                      if (!mounted) return;
                                      final messenger = ScaffoldMessenger.of(context);
                                      final provider = context.read<OwnerDashboardProvider>();
                                      final success = await provider.dismissOnboarding();
                                      if (!mounted) return;
                                      if (success) {
                                        messenger.showSnackBar(
                                          const SnackBar(content: Text('Checklist masquée')),
                                        );
                                      }
                                    },
                              child: Text(widget.showOnboarding ? 'Fermer' : 'Masquer'),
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
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Mes dernières annonces',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pushNamed(context, AppRoutes.myListings),
                      child: const Text('Voir tout'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (dashboard.recentListings.isEmpty)
                  OwnerDashboardListingsEmpty(
                    onAction: () =>
                        Navigator.pushNamed(context, AppRoutes.listingForm),
                  )
                else
                  ...dashboard.recentListings.map(
                    (listing) => OwnerDashboardListingTile(listing: listing),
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
      'owner_profile' || 'owner_email_verification' => AppRoutes.profile,
      'create_listing' => AppRoutes.listingForm,
      'manage_listings' => AppRoutes.myListings,
      'owner_visits_pending' || 'owner_visits_today' => AppRoutes.ownerVisits,
      'owner_reviews' => AppRoutes.ownerReviews,
      _ => null,
    };
  }
}