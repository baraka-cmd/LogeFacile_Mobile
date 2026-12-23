import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../../routes/app_routes.dart';
import '../../../../../../shared/widgets/navigation/logefacile_app_bar.dart';
import '../../../../../../shared/widgets/navigation/logefacile_bottom_navigation.dart';
import '../../../../../../shared/widgets/navigation/logefacile_drawer.dart';
import '../../../../../shared/listings/domain/entities/listing.dart';
import '../../../../../shared/listings/domain/entities/listing_category.dart';
import '../../../../listings/presentation/providers/public_listing_provider.dart';
import '../widgets/listing_category_card.dart';
import '../widgets/listing_category_skeleton.dart';

class CategoryListScreen extends StatefulWidget {
  const CategoryListScreen({super.key});

  @override
  State<CategoryListScreen> createState() => _CategoryListScreenState();
}

class _CategoryListScreenState extends State<CategoryListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<PublicListingProvider>();
      provider.loadCategoryCounts();
    });
  }

  Future<void> _refresh(PublicListingProvider provider) async {
    await provider.loadCategoryCounts();
  }

  List<ListingCategory> _fallbackCategories(PublicListingProvider provider) => [
    ListingCategory(
      id: 0,
      name: 'Tous les logements',
      slug: 'all',
      icon: 'home_work',
      listingsCount: provider.totalAvailableListings,
    ),
    for (var index = 0; index < Listing.propertyTypes.length; index++)
      ListingCategory(
        id: index + 1,
        name: Listing.propertyTypeName(Listing.propertyTypes[index]),
        slug: Listing.propertyTypes[index],
        icon: _iconFor(Listing.propertyTypes[index]),
        listingsCount:
            provider.categoryCounts[Listing.propertyTypes[index]] ?? 0,
        position: index + 1,
      ),
  ];

  void _openCategory(ListingCategory category) {
    Navigator.of(context).pushNamed(
      AppRoutes.listingList,
      arguments: {if (category.slug != 'all') 'propertyType': category.slug},
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      drawer: const LogeFacileDrawer(),
      bottomNavigationBar: const LogeFacileBottomNavigation(),
      appBar: const LogeFacileAppBar(title: 'Explorer les logements'),
      body: SafeArea(
        child: Consumer<PublicListingProvider>(
          builder: (context, provider, _) {
            if (provider.categoriesLoading && provider.categories.isEmpty) {
              return const ListingCategorySkeleton();
            }

            final categories = provider.categories.isEmpty
                ? _fallbackCategories(provider)
                : provider.categories
                      .map(ListingCategory.fromJson)
                      .toList(growable: false);
            final popular =
                categories
                    .where(
                      (category) =>
                          category.slug != 'all' && category.listingsCount > 0,
                    )
                    .toList()
                  ..sort(
                    (left, right) =>
                        right.listingsCount.compareTo(left.listingsCount),
                  );

            return RefreshIndicator(
              onRefresh: () => _refresh(provider),
              color: Theme.of(context).colorScheme.primary,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(child: _buildHeader(context)),
                  SliverToBoxAdapter(child: _buildSearchEntry(context)),
                  if (provider.categoriesError != null)
                    SliverToBoxAdapter(
                      child: _buildErrorBanner(
                        context,
                        provider.categoriesError!,
                        provider.loadCategoryCounts,
                      ),
                    ),
                  SliverToBoxAdapter(
                    child: _buildSectionHeader(
                      context,
                      icon: Icons.home_work_outlined,
                      title: 'Types de logements',
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: 140,
                      child: ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        scrollDirection: Axis.horizontal,
                        itemCount: categories.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 10),
                        itemBuilder: (context, index) => SizedBox(
                          width: 160,
                          child: ListingCategoryCard(
                            category: categories[index],
                            onTap: () => _openCategory(categories[index]),
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (popular.isNotEmpty) ...[
                    SliverToBoxAdapter(
                      child: _buildSectionHeader(
                        context,
                        icon: Icons.star_outline,
                        title: 'Types populaires',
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
                        delegate: SliverChildBuilderDelegate(
                          (context, index) => ListingCategoryCard(
                            category: popular[index],
                            onTap: () => _openCategory(popular[index]),
                          ),
                          childCount: popular.length,
                        ),
                      ),
                    ),
                  ],
                  SliverToBoxAdapter(
                    child: _buildSectionHeader(
                      context,
                      icon: Icons.grid_view_outlined,
                      title: 'Tous les logements',
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    sliver: SliverList.separated(
                      itemCount: categories.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) => _buildCategoryRow(
                        context,
                        categories[index],
                        () => _openCategory(categories[index]),
                      ),
                    ),
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 100)),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Explorer',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            'Découvrez le logement qui vous correspond',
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

  Widget _buildSearchEntry(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.of(context).pushNamed(AppRoutes.listingList),
        child: Container(
          height: 45,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
          child: Row(
            children: [
              Icon(
                Icons.search,
                size: 20,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 10),
              Text(
                'Rechercher un logement...',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(
    BuildContext context, {
    required IconData icon,
    required String title,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
      child: Row(
        children: [
          Icon(icon, size: 16, color: Theme.of(context).colorScheme.primary),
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

  Widget _buildCategoryRow(
    BuildContext context,
    ListingCategory category,
    VoidCallback onTap,
  ) {
    return Material(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 45,
                height: 45,
                decoration: BoxDecoration(
                  color: Theme.of(
                    context,
                  ).colorScheme.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  _iconDataFor(category.slug),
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
                    if (category.listingsCount > 0) ...[
                      const SizedBox(height: 2),
                      Text(
                        '${category.listingsCount} annonces',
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
      ),
    );
  }

  Widget _buildErrorBanner(
    BuildContext context,
    String message,
    VoidCallback onRetry,
  ) {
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

  static String _iconFor(String propertyType) => switch (propertyType) {
    'apartment' => 'apartment',
    'house' => 'home',
    'studio' => 'studio',
    'villa' => 'villa',
    _ => 'home_work',
  };

  static IconData _iconDataFor(String propertyType) => switch (propertyType) {
    'apartment' => Icons.apartment,
    'house' => Icons.home,
    'studio' => Icons.single_bed,
    'villa' => Icons.villa,
    _ => Icons.home_work,
  };
}
