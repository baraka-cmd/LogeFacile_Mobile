// ============================================
// ÉCRAN EXPLORER - VERSION PREMIUM
// ============================================
// Affiche les catégories avec tendances,
// catégories populaires et groupes organisés.
// Design conforme à la vision ShopPro.
// ============================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../routes/app_routes.dart';
import '../../../../shared/widgets/navigation/logefacile_drawer.dart';
import '../../../../shared/widgets/navigation/logefacile_bottom_navigation.dart';
import '../../../../shared/widgets/navigation/logefacile_app_bar.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../listings/domain/entities/listing.dart';
import '../../../listings/presentation/providers/public_listing_provider.dart';
import '../../../products/domain/entities/category.dart';
import '../../../products/presentation/providers/category_provider.dart';
import '../widgets/category_card.dart';
import '../widgets/category_skeleton.dart';

class CategoryListScreen extends StatefulWidget {
  const CategoryListScreen({super.key});

  @override
  State<CategoryListScreen> createState() => _CategoryListScreenState();
}

class _CategoryListScreenState extends State<CategoryListScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.read<AuthProvider>().isTenant) {
        final provider = context.read<PublicListingProvider>();
        provider.search();
        provider.loadCategoryCounts();
      } else {
        _loadCategories();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // ============================================
  // CHARGEMENT
  // ============================================

  Future<void> _loadCategories() async {
    final provider = context.read<CategoryProvider>();
    await provider.loadCategories();
  }

  // ============================================
  // FILTRAGE
  // ============================================

  List<Category> _filterCategories(List<Category> categories) {
    if (_searchQuery.isEmpty) return categories;

    return categories.where((category) {
      return category.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          category.slug.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          (category.description?.toLowerCase().contains(
                _searchQuery.toLowerCase(),
              ) ??
              false);
    }).toList();
  }

  // ============================================
  // BUILD
  // ============================================

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final isTenant = authProvider.isTenant || authProvider.isOwner || !authProvider.isAuthenticated;
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      drawer: isTenant ? const LogeFacileDrawer() : null,
      bottomNavigationBar: isTenant ? const LogeFacileBottomNavigation() : null,
      appBar: isTenant ? const LogeFacileAppBar(title: 'Explorer les logements') : null,
      body: SafeArea(
        child: isTenant
            ? Consumer<PublicListingProvider>(
                builder: (context, provider, _) =>
                    _buildListingExplorer(context, provider),
              )
            : Consumer<CategoryProvider>(
                builder: (context, provider, child) {
                  // Chargement
                  if (provider.isLoading && provider.categories.isEmpty) {
                    return const CategorySkeleton();
                  }

                  // Erreur
                  if (provider.hasError && provider.categories.isEmpty) {
                    return _buildErrorState(provider.errorMessage);
                  }

                  // Vide
                  if (provider.categories.isEmpty) {
                    return _buildEmptyState();
                  }

                  final filteredCategories = _filterCategories(
                    provider.categories,
                  );
                  final rootCategories = filteredCategories
                      .where((c) => c.isRoot)
                      .toList();
                  final featuredCategories = rootCategories
                      .where((c) => c.isFeatured)
                      .toList();
                  final popularCategories =
                      rootCategories
                          .where((c) => c.effectiveProductsCount > 0)
                          .toList()
                        ..sort(
                          (a, b) => b.effectiveProductsCount.compareTo(
                            a.effectiveProductsCount,
                          ),
                        );

                  return RefreshIndicator(
                    onRefresh: _loadCategories,
                    color: Theme.of(context).colorScheme.primary,
                    child: CustomScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      slivers: [
                        // ============================================
                        // HEADER
                        // ============================================
                        SliverToBoxAdapter(child: _buildHeader()),

                        // ============================================
                        // BARRE DE RECHERCHE
                        // ============================================
                        SliverToBoxAdapter(child: _buildSearchBar()),

                        // ============================================
                        // TENDANCES
                        // ============================================
                        if (featuredCategories.isNotEmpty) ...[
                          SliverToBoxAdapter(
                            child: _buildSectionHeader(
                              icon: Icons.local_fire_department,
                              title: 'Tendances',
                              iconColor: Theme.of(context).colorScheme.error,
                            ),
                          ),
                          SliverToBoxAdapter(
                            child: _buildHorizontalList(featuredCategories),
                          ),
                        ],

                        // ============================================
                        // CATÉGORIES POPULAIRES
                        // ============================================
                        if (popularCategories.isNotEmpty) ...[
                          SliverToBoxAdapter(
                            child: _buildSectionHeader(
                              icon: Icons.star,
                              title: 'Catégories populaires',
                              iconColor: Theme.of(context).colorScheme.primaryContainer,
                            ),
                          ),
                          SliverPadding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            sliver: SliverGrid(
                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 2,
                                    mainAxisSpacing: 12,
                                    crossAxisSpacing: 12,
                                    childAspectRatio: 1.3,
                                  ),
                              delegate: SliverChildBuilderDelegate((
                                context,
                                index,
                              ) {
                                final category = popularCategories[index];
                                return CategoryCard(
                                  category: category,
                                  onTap: () => _navigateToCategory(category),
                                );
                              }, childCount: popularCategories.length),
                            ),
                          ),
                        ],

                        // ============================================
                        // TOUTES LES CATÉGORIES
                        // ============================================
                        if (rootCategories.isNotEmpty) ...[
                          SliverToBoxAdapter(
                            child: _buildSectionHeader(
                              icon: Icons.grid_view,
                              title: 'Toutes les catégories',
                              iconColor: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                          SliverPadding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            sliver: SliverList(
                              delegate: SliverChildBuilderDelegate((
                                context,
                                index,
                              ) {
                                final category = rootCategories[index];
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: _buildListTile(category),
                                );
                              }, childCount: rootCategories.length),
                            ),
                          ),
                        ],

                        const SliverToBoxAdapter(child: SizedBox(height: 100)),
                      ],
                    ),
                  );
                },
              ),
      ),
    );
  }

  Future<void> _refreshListingExplorer(
    PublicListingProvider provider,
  ) async {
    await Future.wait([
      provider.refresh(),
      provider.loadCategoryCounts(),
    ]);
  }

  Widget _buildListingExplorer(
    BuildContext context,
    PublicListingProvider provider,
  ) {
    final listings = provider.listings;
    final categories = <Category>[
      Category(
        id: 0,
        name: 'Tous les logements',
        slug: 'all',
        icon: 'home_work',
        productsCount: provider.totalAvailableListings,
        isFeatured: false,
        position: 0,
      ),
      for (var index = 0; index < Listing.propertyTypes.length; index++)
        Category(
          id: index + 1,
          name: Listing.propertyTypeName(Listing.propertyTypes[index]),
          slug: Listing.propertyTypes[index],
          icon: switch (Listing.propertyTypes[index]) {
            'apartment' => 'apartment',
            'house' => 'home',
            'studio' => 'studio',
            'villa' => 'villa',
            _ => 'home_work',
          },
          productsCount:
              provider.categoryCounts[Listing.propertyTypes[index]] ?? 0,
          isFeatured: false,
          position: index + 1,
        ),
    ];
    final filteredCategories = _filterCategories(categories);
    final popularCategories =
        filteredCategories
            .where(
              (category) =>
                  category.slug != 'all' && category.effectiveProductsCount > 0,
            )
            .toList()
          ..sort(
            (a, b) =>
                b.effectiveProductsCount.compareTo(a.effectiveProductsCount),
          );

    return RefreshIndicator(
      onRefresh: () => _refreshListingExplorer(provider),
      color: Theme.of(context).colorScheme.primary,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(child: _buildHeader()),
          SliverToBoxAdapter(
            child: _buildSearchBar(
              hintText: 'Rechercher un logement...',
              readOnly: true,
              onTap: () {
                Navigator.of(context).pushNamed(AppRoutes.listingList);
              },
            ),
          ),
          if (provider.categoriesError != null)
            SliverToBoxAdapter(
              child: _buildErrorBanner(
                provider.categoriesError!,
                () {
                  provider.loadCategoryCounts();
                },
              ),
            ),
          if (provider.error != null && listings.isEmpty)
            SliverToBoxAdapter(
              child: _buildErrorBanner(provider.error!, provider.refresh),
            ),
          if (provider.loading && listings.isEmpty)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Center(child: CircularProgressIndicator()),
              ),
            ),
          if (filteredCategories.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: _buildSectionHeader(
                icon: Icons.local_fire_department,
                title: 'Types de logements',
                iconColor: Theme.of(context).colorScheme.error,
              ),
            ),
            SliverToBoxAdapter(
              child: _buildHorizontalList(
                filteredCategories,
                countLabel: 'annonces',
                isListingCategory: true,
              ),
            ),
          ],
          if (popularCategories.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: _buildSectionHeader(
                icon: Icons.star,
                title: 'Types populaires',
                iconColor: Theme.of(context).colorScheme.primaryContainer,
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.3,
                ),
                delegate: SliverChildBuilderDelegate((context, index) {
                  final category = popularCategories[index];
                  return CategoryCard(
                    category: category,
                    countLabel: 'annonces',
                    onTap: () => _navigateToListingCategory(category),
                  );
                }, childCount: popularCategories.length),
              ),
            ),
          ],
          if (filteredCategories.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: _buildSectionHeader(
                icon: Icons.grid_view,
                title: 'Tous les logements',
                iconColor: Theme.of(context).colorScheme.primary,
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _buildListTile(
                      filteredCategories[index],
                      countLabel: 'annonces',
                      onTap: () =>
                          _navigateToListingCategory(filteredCategories[index]),
                    ),
                  ),
                  childCount: filteredCategories.length,
                ),
              ),
            ),
          ],
          const SliverToBoxAdapter(child: SizedBox(height: 100)),
        ],
      ),
    );
  }

  // ============================================
  // HEADER
  // ============================================

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Explorer',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 3),
          const Text(
            'Découvrez ce qui vous correspond',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 13,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================
  // BARRE DE RECHERCHE
  // ============================================

  Widget _buildSearchBar({
    String hintText = 'Rechercher une catégorie...',
    bool readOnly = false,
    VoidCallback? onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        height: 45,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        ),
        child: Row(
          children: [
            Icon(Icons.search, size: 20, color: Theme.of(context).colorScheme.onSurfaceVariant),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _searchController,
                readOnly: readOnly,
                onTap: onTap,
                onChanged: readOnly
                    ? null
                    : (value) {
                        setState(() => _searchQuery = value.trim());
                      },
                decoration: InputDecoration(
                  hintText: hintText,
                  hintStyle: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 13,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  border: InputBorder.none,
                  isDense: true,
                ),
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ),
            if (_searchQuery.isNotEmpty)
              GestureDetector(
                onTap: () {
                  _searchController.clear();
                  setState(() {
                    _searchQuery = '';
                  });
                },
                child: Icon(
                  Icons.close,
                  size: 18,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ============================================
  // EN-TÊTE DE SECTION
  // ============================================

  Widget _buildSectionHeader({
    required IconData icon,
    required String title,
    required Color iconColor,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
      child: Row(
        children: [
          Icon(icon, size: 16, color: iconColor),
          const SizedBox(width: 6),
          Text(
            title,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.onSurface,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================
  // LISTE HORIZONTALE
  // ============================================

  Widget _buildHorizontalList(
    List<Category> categories, {
    String countLabel = 'produits',
    bool isListingCategory = false,
  }) {
    return SizedBox(
      height: 140,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: categories.length,
        itemBuilder: (context, index) {
          final category = categories[index];
          return Padding(
            padding: const EdgeInsets.only(right: 10),
            child: SizedBox(
              width: 160,
              child: CategoryCard(
                category: category,
                countLabel: countLabel,
                onTap: () => isListingCategory
                    ? _navigateToListingCategory(category)
                    : _navigateToCategory(category),
              ),
            ),
          );
        },
      ),
    );
  }

  // ============================================
  // TUILE DE CATÉGORIE EN LISTE
  // ============================================

  Widget _buildListTile(
    Category category, {
    String countLabel = 'produits',
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap ?? () => _navigateToCategory(category),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.5),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 45,
              height: 45,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                _getCategoryIcon(category.icon),
                size: 20,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    category.name,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  if (category.effectiveProductsCount > 0) ...[
                    const SizedBox(height: 2),
                    Text(
                      '${category.effectiveProductsCount} $countLabel',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 11,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Icon(
              Icons.chevron_right,
              size: 18,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }

  // ============================================
  // ICÔNE DE CATÉGORIE
  // ============================================

  IconData _getCategoryIcon(String? iconName) {
    switch (iconName) {
      case 'devices':
      case 'phone_android':
        return Icons.phone_android;
      case 'checkroom':
      case 'fashion':
        return Icons.checkroom;
      case 'home':
        return Icons.home;
      case 'restaurant':
        return Icons.restaurant;
      case 'sports':
        return Icons.sports;
      case 'beauty':
        return Icons.face;
      default:
        return Icons.category;
    }
  }

  // ============================================
  // NAVIGATION
  // ============================================

  void _navigateToCategory(Category category) {
    Navigator.of(context).pushNamed(
      AppRoutes.categoryDetail,
      arguments: {'category_id': category.id, 'category_name': category.name},
    );
  }

  void _navigateToListingCategory(Category category) {
    Navigator.of(context).pushNamed(
      AppRoutes.listingList,
      arguments: {if (category.slug != 'all') 'propertyType': category.slug},
    );
  }

  Widget _buildErrorBanner(String message, VoidCallback onRetry) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12,
                color: Theme.of(context).colorScheme.error,
              ),
            ),
          ),
          TextButton(onPressed: onRetry, child: const Text('Réessayer')),
        ],
      ),
    );
  }

  // ============================================
  // ÉTATS
  // ============================================

  Widget _buildErrorState(String? message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.error.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.error_outline,
                size: 40,
                color: Theme.of(context).colorScheme.error,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              message ?? 'Erreur de chargement',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 14,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _loadCategories,
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 30,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'RÉESSAYER',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 70,
            height: 70,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHigh,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.category_outlined,
              size: 35,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 15),
          const Text(
            'Aucune catégorie',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'Les catégories apparaîtront ici',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 13,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
