// ============================================
// ÉCRAN D'ACCUEIL LOGEFACILE
// ============================================
// Assemble les espaces de découverte immobilière :
// - Recherche globale de logements
// - Bannières éditoriales
// - Catégories de logements
// - Propriétaires à découvrir
// - Annonces récentes, populaires et accessibles
// - Favoris et navigation locataire
// ============================================

// ============================================
// IMPORTS
// ============================================

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../../routes/app_routes.dart';
import '../../../../../routes/app_route_observer.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../notifications/presentation/providers/notification_provider.dart';
import '../../../listings/domain/entities/listing.dart';
import '../../../listings/domain/entities/listing_category.dart';
import '../../../../locataire/listings/presentation/providers/listing_favorite_provider.dart';
import '../../../../locataire/listings/presentation/providers/public_listing_provider.dart';
import '../../../listings/presentation/widgets/listing_card.dart';
import '../../../listings/presentation/widgets/listing_favorite_button.dart';
import '../../../../proprietaire/dashboard/presentation/pages/owner_dashboard_screen.dart';
import '../../../../admin/presentation/pages/logefacile_admin_dashboard_screen.dart';
import '../../../../locataire/owners/presentation/providers/public_owner_provider.dart';
import '../../../../locataire/owners/presentation/widgets/featured_owners_section.dart';
import '../../../../../shared/widgets/navigation/logefacile_drawer.dart';
import '../../../../../shared/widgets/navigation/logefacile_bottom_navigation.dart';
import '../providers/banner_provider.dart';
import '../widgets/home_appbar.dart';
import '../widgets/banner_carousel.dart';
import '../widgets/category_grid.dart';

// ============================================
// ÉCRAN PRINCIPAL
// ============================================

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

// ============================================
// STATE
// ============================================

class _HomeScreenState extends State<HomeScreen> with RouteAware {
  // ============================================
  // INIT
  // ============================================

  String? _lastHomeIdentity;
  ModalRoute<dynamic>? _observedRoute;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final route = ModalRoute.of(context);
    if (route != null && route != _observedRoute) {
      if (_observedRoute != null) {
        logeFacileRouteObserver.unsubscribe(this);
      }
      _observedRoute = route;
      logeFacileRouteObserver.subscribe(this, route);
    }

    // Le contenu personnel est rechargé lorsqu'on passe de visiteur à
    // utilisateur connecté, ou lorsqu'on change de compte/rôle.
    final authProvider = Provider.of<AuthProvider>(context);
    final identity =
        '${authProvider.isAuthenticated}:${authProvider.isTenant}:${authProvider.isClient}:${authProvider.isOwner}:${authProvider.user?.id ?? 'guest'}';
    if (identity == _lastHomeIdentity) return;
    _lastHomeIdentity = identity;

    // Aucun état personnel ne doit survivre au changement de compte.
    context.read<ListingFavoriteProvider>().clear();
    context.read<NotificationProvider>().clearSessionState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadAllData();
    });
  }

  @override
  void didPopNext() {
    // The catalogue may become reachable only after the first home request
    // failed (for example while the API was starting). Reload its sections
    // when the user returns so the dashboard catches up with the catalogue.
    unawaited(_refreshHome());
  }

  @override
  void dispose() {
    logeFacileRouteObserver.unsubscribe(this);
    super.dispose();
  }

  // ============================================
  // CHARGEMENT DES DONNÉES
  // ============================================

  Future<void> _loadAllData() async {
    final authProvider = context.read<AuthProvider>();
    final isTenant = authProvider.isTenant || authProvider.isClient;

    // Les comptes hérités vendeur/livreur et les espaces de gestion
    // n'appellent jamais les anciens services commerciaux LogeFacile.
    if (authProvider.isOwner ||
        authProvider.isAdmin ||
        (authProvider.user?.isAdminStaff ?? false) ||
        authProvider.isSeller ||
        authProvider.isDeliveryDriver) {
      return;
    }

    await Future.wait<void>([
      context.read<BannerProvider>().loadBanners(
        audience: isTenant ? 'tenant' : 'all',
      ),
      context.read<PublicListingProvider>().loadHomeSections(),
      context.read<PublicOwnerProvider>().loadOwners(refresh: true),
      if (authProvider.isAuthenticated && isTenant)
        context.read<ListingFavoriteProvider>().loadFavorites(),
    ]);
  }

  Future<void> _refreshHome() async {
    await _loadAllData();
  }

  // ============================================
  // NAVIGATION PRINCIPALE
  // ============================================

  // ============================================
  // BUILD
  // ============================================

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();

    if (authProvider.isAdmin) {
      return const LogeFacileAdminDashboardScreen();
    }
    if (authProvider.user?.isAdminStaff == true) {
      final hasAdminPermission = authProvider.user!.permissions.any(
        (permission) => permission.startsWith('admin.'),
      );
      return hasAdminPermission
          ? const LogeFacileAdminDashboardScreen()
          : _buildAdminAccessNotice(context);
    }
    if (authProvider.isOwner) {
      return const OwnerDashboardScreen();
    }
    if (authProvider.isSeller || authProvider.isDeliveryDriver) {
      return _buildLegacyRoleNotice(context);
    }

    final isTenant = authProvider.isTenant || authProvider.isClient;
    final bannerProvider = context.watch<BannerProvider>();

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      drawer: const LogeFacileDrawer(),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: RefreshIndicator(
                onRefresh: _refreshHome,
                color: Theme.of(context).colorScheme.primary,
                backgroundColor: Theme.of(context).colorScheme.surface,
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverToBoxAdapter(
                      child: HomeAppBar(
                        userName: authProvider.isAuthenticated
                            ? authProvider.user?.fullName ?? 'Mon espace'
                            : 'Découvrez les logements',
                        isTenant: isTenant || !authProvider.isAuthenticated,
                        isOwner: false,
                        isHousingCatalog: true,
                        isAuthenticated: authProvider.isAuthenticated,
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: _buildTenantContent(
                        context,
                        context.watch<PublicListingProvider>(),
                        bannerProvider,
                      ),
                    ),
                    const SliverToBoxAdapter(child: SizedBox(height: 100)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const LogeFacileBottomNavigation(),
    );
  }

  Widget _buildAdminAccessNotice(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Accès administratif')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.admin_panel_settings_outlined,
                size: 48,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 16),
              const Text(
                'Aucune permission administrative active n’est associée '
                'à ce compte. Contactez l’administrateur de LogeFacile.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () =>
                    Navigator.of(context).pushNamed(AppRoutes.support),
                child: const Text('Contacter l’assistance'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLegacyRoleNotice(BuildContext context) {
    final roleLabel = context.read<AuthProvider>().isSeller
        ? 'vendeur'
        : 'livreur';

    return Scaffold(
      appBar: AppBar(title: const Text('Compte à convertir')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.sync_problem_outlined,
                size: 48,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 16),
              Text(
                'Ce compte utilise encore un ancien rôle $roleLabel. '
                'Les anciens espaces commerciaux ne sont plus disponibles '
                'dans LogeFacile. Contactez l’administrateur pour convertir '
                'ce compte vers le rôle propriétaire ou locataire approprié.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () =>
                    Navigator.of(context).pushNamed(AppRoutes.support),
                child: const Text('Contacter l’assistance'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTenantContent(
    BuildContext context,
    PublicListingProvider listingProvider,
    BannerProvider bannerProvider,
  ) {
    final categories = _propertyCategories(listingProvider.categories);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),

        if (bannerProvider.homeTopBanners.isNotEmpty)
          BannerCarousel(
            banners: bannerProvider.homeTopBanners,
            height: 170,
            onBannerTap: _handleBannerTap,
          )
        else if (bannerProvider.hasError &&
            bannerProvider.homeMiddleBanners.isEmpty &&
            bannerProvider.homeBottomBanners.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: TextButton.icon(
              onPressed: () => bannerProvider.loadBanners(
                audience:
                    (context.read<AuthProvider>().isTenant ||
                        context.read<AuthProvider>().isClient)
                    ? 'tenant'
                    : 'all',
              ),
              icon: const Icon(Icons.refresh),
              label: Text('Recharger les bannières'),
            ),
          ),

        if (listingProvider.categoriesLoading && categories.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 18),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (listingProvider.categoriesError != null && categories.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Les types de logements ne sont pas disponibles pour le moment.',
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: listingProvider.loadHomeCategories,
                  child: Text('Réessayer'),
                ),
              ],
            ),
          )
        else if (categories.isNotEmpty)
          CategoryGrid(
            categories: categories,
            onCategoryTap: (category) => Navigator.of(context).pushNamed(
              AppRoutes.listingList,
              arguments: {
                if (category.slug.isNotEmpty && category.slug != 'all')
                  'propertyType': category.slug,
              },
            ),
          ),

        const FeaturedOwnersSection(),

        _buildHomeSectionFeedback(
          loading: listingProvider.recentLoading,
          error: listingProvider.recentError,
          hasData: listingProvider.recentListings.isNotEmpty,
          onRetry: () => listingProvider.loadHomeSection('recent'),
        ),
        if (listingProvider.recentListings.isNotEmpty)
          _buildListingCarouselSection(
            context,
            title: 'Nouveaux logements',
            subtitle: 'Les annonces récemment publiées',
            icon: Icons.new_releases_outlined,
            listings: listingProvider.recentListings,
            sort: 'recent',
          ),

        _buildHomeSectionFeedback(
          loading: listingProvider.popularLoading,
          error: listingProvider.popularError,
          hasData: listingProvider.popularListings.isNotEmpty,
          onRetry: () => listingProvider.loadHomeSection('popular'),
        ),
        if (listingProvider.popularListings.isNotEmpty)
          _buildListingCarouselSection(
            context,
            title: 'Logements populaires',
            subtitle: 'Les annonces les plus enregistrées',
            icon: Icons.local_fire_department_outlined,
            listings: listingProvider.popularListings,
            sort: 'popular',
          ),

        if (bannerProvider.homeMiddleBanners.isNotEmpty) ...[
          const SizedBox(height: 12),
          BannerCarousel(
            banners: bannerProvider.homeMiddleBanners,
            height: 130,
            onBannerTap: _handleBannerTap,
          ),
        ],

        _buildHomeSectionFeedback(
          loading: listingProvider.affordableLoading,
          error: listingProvider.affordableError,
          hasData: listingProvider.affordableListings.isNotEmpty,
          onRetry: () => listingProvider.loadHomeSection('rent_asc'),
        ),
        if (listingProvider.affordableListings.isNotEmpty)
          _buildListingGridSection(
            context,
            title: 'Logements accessibles en USD',
            subtitle: 'Les loyers mensuels les plus bas en dollars',
            icon: Icons.payments_outlined,
            listings: listingProvider.affordableListings,
            sort: 'rent_asc',
          ),

        if (listingProvider.recentListings.isEmpty &&
            listingProvider.popularListings.isEmpty &&
            listingProvider.affordableListings.isEmpty &&
            !listingProvider.recentLoading &&
            !listingProvider.popularLoading &&
            !listingProvider.affordableLoading &&
            listingProvider.recentError == null &&
            listingProvider.popularError == null &&
            listingProvider.affordableError == null)
          Padding(
            padding: const EdgeInsets.all(24),
            child: Center(
              child: Column(
                children: [
                  Text(
                    'Aucun logement disponible pour le moment.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () =>
                        Navigator.of(context).pushNamed(AppRoutes.listingList),
                    child: Text('Modifier ma recherche'),
                  ),
                ],
              ),
            ),
          ),

        if (bannerProvider.homeBottomBanners.isNotEmpty) ...[
          const SizedBox(height: 12),
          BannerCarousel(
            banners: bannerProvider.homeBottomBanners,
            height: 130,
            onBannerTap: _handleBannerTap,
          ),
        ],

        const SizedBox(height: 24),
      ],
    );
  }

  List<ListingCategory> _propertyCategories(List<Map<String, dynamic>> source) {
    return source
        .map((item) {
          final slug = item['slug']?.toString() ?? '';
          final id = item['id'];
          final count = item['listings_count'];
          return ListingCategory(
            id: id is num ? id.toInt() : 0,
            name: item['name']?.toString() ?? 'Logement',
            slug: slug,
            icon: item['icon']?.toString() ?? 'home_work',
            listingsCount: count is num ? count.toInt() : 0,
            isFeatured: true,
            position: id is num ? id.toInt() : 0,
          );
        })
        .toList(growable: false);
  }

  Widget _buildHomeSectionFeedback({
    required bool loading,
    required String? error,
    required bool hasData,
    required VoidCallback onRetry,
  }) {
    if (hasData) return const SizedBox.shrink();
    if (loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (error != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            Expanded(
              child: Text(
                'Cette sélection est momentanément indisponible.',
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            TextButton(onPressed: onRetry, child: Text('Réessayer')),
          ],
        ),
      );
    }
    return const SizedBox.shrink();
  }

  Widget _buildListingCarouselSection(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required List<Listing> listings,
    required String sort,
  }) {
    if (listings.isEmpty) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 6),
                Text(
                  title,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => Navigator.of(context).pushNamed(
                    AppRoutes.listingList,
                    arguments: {'sort': sort, 'title': title},
                  ),
                  child: Text('Voir tout'),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              subtitle,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 11,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 270,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: listings.length > 6 ? 6 : listings.length,
              itemBuilder: (context, index) {
                final listing = listings[index];
                return SizedBox(
                  width: 176,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ListingCard(
                      listing: listing,
                      compact: true,
                      trailing: ListingFavoriteButton(listingId: listing.id),
                      onTap: () => _openListing(context, listing),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildListingGridSection(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required List<Listing> listings,
    required String sort,
  }) {
    if (listings.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Row(
            children: [
              Icon(
                icon,
                size: 20,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(width: 6),
              Text(
                title,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: () => Navigator.of(context).pushNamed(
                  AppRoutes.listingList,
                  arguments: {'sort': sort, 'title': title},
                ),
                child: Text('Voir tout'),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            subtitle,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 11,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 0.64,
          ),
          itemCount: listings.length > 4 ? 4 : listings.length,
          itemBuilder: (context, index) {
            final listing = listings[index];
            return ListingCard(
              listing: listing,
              compact: true,
              trailing: ListingFavoriteButton(listingId: listing.id),
              onTap: () => _openListing(context, listing),
            );
          },
        ),
      ],
    );
  }

  void _openListing(BuildContext context, Listing listing) {
    Navigator.of(
      context,
    ).pushNamed(AppRoutes.listingDetail, arguments: {'listingId': listing.id});
  }
  // ============================================
  // NAVIGATION
  // ============================================

  Future<void> _handleBannerTap(dynamic banner) async {
    switch (banner.targetType) {
      case 'internal_route':
        switch (banner.targetKey) {
          case 'owner_registration':
            Navigator.of(context).pushNamed(AppRoutes.registerOwner);
            break;
          case 'owner_dashboard':
            Navigator.of(context).pushNamed(AppRoutes.ownerDashboard);
            break;
          case 'listings':
            Navigator.of(context).pushNamed(AppRoutes.listingList);
            break;
          case 'safety_guidelines':
            Navigator.of(context).pushNamed(AppRoutes.support);
            break;
        }
        break;
      case 'external_url':
        final url = Uri.tryParse(banner.externalUrl?.toString() ?? '');
        if (url == null || url.scheme != 'https' || url.host.isEmpty) {
          _showBannerLaunchError();
          break;
        }
        try {
          final opened = await launchUrl(
            url,
            mode: LaunchMode.externalApplication,
          );
          if (!opened) _showBannerLaunchError();
        } on PlatformException {
          _showBannerLaunchError();
        }
        break;
    }
  }

  void _showBannerLaunchError() {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Impossible d’ouvrir ce lien.')));
  }
}
