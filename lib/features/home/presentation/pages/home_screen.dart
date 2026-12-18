// ============================================
// ÉCRAN D'ACCUEIL - VERSION FINALE PRO
// ============================================
// Assemble toutes les sections :
// - HomeAppBar (salutation + recherche + badges)
// - BannerCarousel (hero auto-play)
// - CategoryGrid (navigation rapide)
// - FlashSaleSection (urgence avec timer)
// - BestSellersSection (confiance)
// - RecommendedSection (personnalisation)
// - BlogSection (inspiration)
// - AdBanner (publicités intégrées)
// - Bottom Navigation flottante
// ============================================

// ============================================
// IMPORTS
// ============================================

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../routes/app_routes.dart';
import '../../../auth/domain/entities/user_role.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../products/domain/entities/category.dart';
import '../../../products/domain/entities/product.dart';
import '../../../products/presentation/providers/product_provider.dart';
import '../../../products/presentation/providers/category_provider.dart';
import '../../../stores/presentation/providers/store_provider.dart';
import '../../../cart/presentation/providers/cart_provider.dart';
import '../../../favorites/presentation/providers/favorite_provider.dart';
import '../../../favorites/domain/entities/favorite.dart';
import '../../../notifications/presentation/providers/notification_provider.dart';
import '../../../listings/domain/entities/listing.dart';
import '../../../listings/presentation/providers/listing_favorite_provider.dart';
import '../../../listings/presentation/providers/public_listing_provider.dart';
import '../../../listings/presentation/widgets/listing_card.dart';
import '../../../listings/presentation/widgets/listing_favorite_button.dart';
import '../../../owner_dashboard/presentation/pages/owner_dashboard_screen.dart';
import '../../../admin/presentation/pages/logefacile_admin_dashboard_screen.dart';
import '../../../owners/presentation/providers/public_owner_provider.dart';
import '../../../owners/presentation/widgets/featured_owners_section.dart';
import '../../../navigation/presentation/widgets/role_based_navigation.dart';
import '../../../navigation/presentation/widgets/role_based_drawer.dart';
import '../../../../shared/widgets/navigation/logefacile_drawer.dart';
import '../../../../shared/widgets/navigation/logefacile_bottom_navigation.dart';
import '../providers/banner_provider.dart';
import '../widgets/home_appbar.dart';
import '../widgets/banner_carousel.dart';
import '../widgets/category_grid.dart';
import '../../../stores/presentation/widgets/featured_stores_section.dart';
import '../widgets/flash_sale_section.dart';
import '../widgets/best_sellers_section.dart';
import '../widgets/recommended_section.dart';
import '../widgets/blog_section.dart';
import '../widgets/ad_banner.dart';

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

class _HomeScreenState extends State<HomeScreen> {
  // ============================================
  // INIT
  // ============================================

  String? _lastHomeIdentity;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    // Le contenu personnel est rechargé lorsqu'on passe de visiteur à
    // utilisateur connecté, ou lorsqu'on change de compte/rôle.
    final authProvider = Provider.of<AuthProvider>(context);
    final identity =
        '${authProvider.isAuthenticated}:${authProvider.isTenant}:${authProvider.user?.id ?? 'guest'}';
    if (identity == _lastHomeIdentity) return;
    _lastHomeIdentity = identity;

    // Aucun état personnel ne doit survivre au changement de compte.
    context.read<ListingFavoriteProvider>().clear();
    context.read<NotificationProvider>().clearSessionState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadAllData();
    });
  }

  // ============================================
  // CHARGEMENT DES DONNÉES
  // ============================================

  Future<void> _loadAllData() async {
    final authProvider = context.read<AuthProvider>();
    if (authProvider.isOwner ||
        authProvider.isAdmin ||
        (authProvider.user?.isAdminStaff ?? false)) {
      return;
    }
    if (authProvider.isTenant || authProvider.isOwner || authProvider.isSeller || !authProvider.isAuthenticated) {
      await Future.wait<void>([
        context.read<BannerProvider>().loadBanners(
          audience: authProvider.isOwner ? 'owner' : authProvider.isTenant ? 'tenant' : 'all',
        ),
        context.read<PublicListingProvider>().loadHomeSections(),
        context.read<PublicOwnerProvider>().loadOwners(refresh: true),
        if (authProvider.isAuthenticated && authProvider.isTenant)
          context.read<ListingFavoriteProvider>().loadFavorites().then<void>((_) {}),
        if (authProvider.isAuthenticated && (authProvider.isTenant || authProvider.isOwner))
          context.read<NotificationProvider>().loadNotifications(),
      ]);
      return;
    }

    // Charger en parallèle pour plus de rapidité
    await Future.wait([
      context.read<BannerProvider>().loadBanners(audience: 'owner', position: null),
      context.read<ProductProvider>().loadFeaturedProducts(),
      context.read<ProductProvider>().loadPopularProducts(),
      context.read<ProductProvider>().loadOnSaleProducts(),
      context.read<CategoryProvider>().loadCategories(),
      context.read<StoreProvider>().loadStores(refresh: true),
      context.read<CartProvider>().loadCart(),
      context.read<FavoriteProvider>().loadFavorites(),
      context.read<NotificationProvider>().loadNotifications(),
    ]);
  }

  // ============================================
  // REFRESH (PULL-TO-REFRESH)
  // ============================================

  Future<void> _refreshHome() async {
    await _loadAllData();
  }

  // ============================================
  // NAVIGATION PRINCIPALE
  // ============================================

  void _onNavItemSelected(int index) {
    switch (index) {
      case 0: // Accueil
        // Déjà sur l'accueil, ne rien faire
        break;
      case 1: // Explorer
        Navigator.of(context).pushNamed(AppRoutes.categoryList);
        break;
      case 2: // Favoris
        Navigator.of(context).pushNamed(AppRoutes.favorites);
        break;
      case 3: // Panier
        Navigator.of(context).pushNamed(AppRoutes.cart);
        break;
      case 4: // Profil
        Navigator.of(context).pushNamed(AppRoutes.profile);
        break;
    }
  }

  // ============================================
  // BUILD
  // ============================================

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    if (authProvider.isAdmin) {
      return const LogeFacileAdminDashboardScreen();
    }
    if (authProvider.isOwner &&
        !authProvider.isAdmin &&
        !(authProvider.user?.isAdminStaff ?? false)) {
      return const OwnerDashboardScreen();
    }
    final productProvider = context.watch<ProductProvider>();
    final categoryProvider = context.watch<CategoryProvider>();
    final bannerProvider = context.watch<BannerProvider>();
    final favoriteProvider = context.watch<FavoriteProvider>();
    final isLogeFacileCustomer =
        authProvider.isTenant || !authProvider.isAuthenticated;

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      drawer: authProvider.isSeller && !authProvider.isOwner
          ? const RoleBasedDrawer()
          : const LogeFacileDrawer(),
      body: SafeArea(
        child: Column(
          children: [
            // ============================================
            // CONTENU PRINCIPAL (SCROLLABLE)
            // ============================================
            Expanded(
              child: RefreshIndicator(
                onRefresh: _refreshHome,
                color: Theme.of(context).colorScheme.primary,
                backgroundColor: Theme.of(context).colorScheme.surface,
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    // ============================================
                    // APP BAR (STICKY)
                    // ============================================
                    SliverToBoxAdapter(
                      child: HomeAppBar(
                        userName: authProvider.isAuthenticated
                            ? authProvider.user?.fullName ?? 'Mon espace'
                            : 'Découvrez les logements',
                        isTenant: authProvider.isTenant || !authProvider.isAuthenticated,
          isOwner: authProvider.isOwner,
          isHousingCatalog: isLogeFacileCustomer,
                        isAuthenticated: authProvider.isAuthenticated,
                      ),
                    ),

                    // ============================================
                    // CONTENU PRINCIPAL
                    // ============================================
                    SliverToBoxAdapter(
                      child: isLogeFacileCustomer
                          ? _buildTenantContent(
                              context,
                              context.watch<PublicListingProvider>(),
                              bannerProvider,
                            )
                          : _buildContent(
                              productProvider,
                              categoryProvider,
                              bannerProvider,
                              favoriteProvider,
                            ),
                    ),

                    // ============================================
                    // ESPACE EN BAS (pour la barre flottante)
                    // ============================================
                    const SliverToBoxAdapter(child: SizedBox(height: 100)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),

      // ============================================
      // BOTTOM NAVIGATION FLOTTANTE
      // ============================================
      bottomNavigationBar: _buildBottomNavigation(context),
    );
  }

  // ============================================
  // BOTTOM NAVIGATION
  // ============================================

  Widget _buildBottomNavigation(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    if (authProvider.isSeller && !authProvider.isOwner) {
      return RoleBasedNavigation(
        roleItems: {UserRole.seller: RoleNavigationItems.sellerItems},
      );
    }
    return const LogeFacileBottomNavigation();
  }

  Widget _buildContent(
    ProductProvider productProvider,
    CategoryProvider categoryProvider,
    BannerProvider bannerProvider,
    FavoriteProvider favoriteProvider,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),

        // ============================================
        // 1. BANNER CAROUSEL (HERO)
        // ============================================
        if (bannerProvider.banners.isNotEmpty)
          BannerCarousel(
            banners: bannerProvider.banners,
            height: 170,
            onBannerTap: (banner) {
              _handleBannerTap(banner);
            },
          ),

        const SizedBox(height: 15),

        // ============================================
        // 2. CATEGORY GRID
        // ============================================
        if (categoryProvider.categories.isNotEmpty)
          CategoryGrid(
            categories: categoryProvider.categories.take(8).toList(),
            onCategoryTap: (category) {
              Navigator.of(context).pushNamed(
                AppRoutes.categoryDetail,
                arguments: {
                  'category_id': category.id,
                  'category_name': category.name,
                },
              );
            },
          ),

        const SizedBox(height: 15),

        // ============================================
        // 3. BOUTIQUES PUBLIQUES
        // ============================================
        const FeaturedStoresSection(),

        const SizedBox(height: 15),

        // ============================================
        // 4. FLASH SALE
        // ============================================
        if (productProvider.onSaleProducts.isNotEmpty)
          FlashSaleSection(
            products: productProvider.onSaleProducts.take(6).toList(),
            endTime: DateTime.now().add(const Duration(hours: 5)),
            onSeeAllTap: () {
              Navigator.of(context).pushNamed(
                AppRoutes.productList,
                arguments: {'title': 'Ventes Flash', 'on_sale': true},
              );
            },
            onProductTap: _navigateToProduct,
          ),

        const SizedBox(height: 15),

        // ============================================
        // 5. MEILLEURES VENTES
        // ============================================
        if (productProvider.popularProducts.isNotEmpty)
          BestSellersSection(
            products: productProvider.popularProducts.take(6).toList(),
            onSeeAllTap: () {
              Navigator.of(context).pushNamed(
                AppRoutes.productList,
                arguments: {'title': 'Meilleures ventes'},
              );
            },
            onProductTap: _navigateToProduct,
            onToggleFavorite: (product) => _toggleFavorite(product),
            isFavorite: (product) =>
                favoriteProvider.isFavoriteSync(product.id),
          ),

        const SizedBox(height: 15),

        // ============================================
        // 6. BANNIÈRE PUBLICITAIRE
        // ============================================

        const SizedBox(height: 15),

        // ============================================
        // 7. RECOMMANDÉS
        // ============================================
        if (productProvider.featuredProducts.isNotEmpty)
          RecommendedSection(
            products: productProvider.featuredProducts.take(4).toList(),
            contextMessage: 'Sélection personnalisée pour vous',
            onSeeAllTap: () {
              Navigator.of(context).pushNamed(
                AppRoutes.productList,
                arguments: {'title': 'Pour vous'},
              );
            },
            onProductTap: _navigateToProduct,
            onToggleFavorite: (product) => _toggleFavorite(product),
            isFavorite: (product) =>
                favoriteProvider.isFavoriteSync(product.id),
          ),

        const SizedBox(height: 15),

        // ============================================
        // 8. BLOG
        // ============================================
        BlogSection(
          articles: const [
            {
              'title': 'Comment choisir la meilleure montre connectée ?',
              'category': 'Conseils',
              'author': 'Équipe ShopPro',
              'readTime': 5,
            },
            {
              'title': 'Les tendances mode 2026 à ne pas manquer',
              'category': 'Tendances',
              'author': 'Équipe ShopPro',
              'readTime': 4,
            },
            {
              'title': '5 astuces pour économiser sur vos achats',
              'category': 'Astuces',
              'author': 'Équipe ShopPro',
              'readTime': 3,
            },
          ],
        ),
      ],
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
              onPressed: () =>
                  bannerProvider.loadBanners(
                    audience: context.read<AuthProvider>().isOwner
                        ? 'owner'
                        : context.read<AuthProvider>().isTenant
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

  List<Category> _propertyCategories(
    List<Map<String, dynamic>> source,
  ) {
    return source.map((item) {
      final slug = item['slug']?.toString() ?? '';
      final id = item['id'];
      final count = item['listings_count'];
      return Category(
        id: id is num ? id.toInt() : 0,
        name: item['name']?.toString() ?? 'Logement',
        slug: slug,
        icon: item['icon']?.toString() ?? 'home_work',
        productsCount: count is num ? count.toInt() : 0,
        isFeatured: true,
        position: id is num ? id.toInt() : 0,
      );
    }).toList(growable: false);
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
                style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
              ),
            ),
            TextButton(
              onPressed: onRetry,
              child: Text('Réessayer'),
            ),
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
                Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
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
              Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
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

  void _navigateToProduct(Product product) {
    Navigator.of(context).pushNamed(
      AppRoutes.productDetail,
      arguments: {'product_id': product.id, 'product': product},
    );
  }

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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Impossible d’ouvrir ce lien.')),
    );
  }

  Future<void> _toggleFavorite(dynamic product) async {
    final favoriteProvider = context.read<FavoriteProvider>();

    // Vérifier si le produit est déjà en favori
    final isFav = await favoriteProvider.isFavorite(product.id);

    if (isFav) {
      // Retirer des favoris
      final success = await favoriteProvider.removeByProductId(product.id);

      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Retiré des favoris',
              style: TextStyle(fontFamily: 'Poppins', fontSize: 13),
            ),
            backgroundColor: Theme.of(context).colorScheme.error,
            behavior: SnackBarBehavior.floating,
            margin: EdgeInsets.all(20),
            duration: Duration(seconds: 2),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(12)),
            ),
          ),
        );
      }
    } else {
      // Ajouter aux favoris
      final favorite = Favorite(
        id: DateTime.now().millisecondsSinceEpoch,
        productId: product.id,
        productName: product.name,
        productImage: product.fullImageUrl.isNotEmpty
            ? product.fullImageUrl
            : product.mainImage,
        productSku: product.sku ?? '',
        productPrice: product.price,
        productDiscountPrice: product.hasDiscount
            ? product.discountPrice
            : null,
        isInStock: product.isInStock,
        stock: product.stock,
        averageRating: product.averageRating,
        addedAt: DateTime.now(),
        seller: product.seller,
        sellerIdentityKnown: true,
      );

      final success = await favoriteProvider.addFavorite(favorite);

      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Ajouté aux favoris !',
              style: TextStyle(fontFamily: 'Poppins', fontSize: 13),
            ),
            backgroundColor: Theme.of(context).colorScheme.secondary,
            behavior: SnackBarBehavior.floating,
            margin: EdgeInsets.all(20),
            duration: Duration(seconds: 2),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(12)),
            ),
          ),
        );
      }
    }
  }
}
