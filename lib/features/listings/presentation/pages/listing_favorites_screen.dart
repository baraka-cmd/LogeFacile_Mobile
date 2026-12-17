import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_state_widgets.dart';
import '../../../../routes/app_routes.dart';
import '../../domain/entities/listing.dart';
import '../providers/listing_favorite_provider.dart';

class ListingFavoritesScreen extends StatefulWidget {
  const ListingFavoritesScreen({super.key});

  @override
  State<ListingFavoritesScreen> createState() => _ListingFavoritesScreenState();
}

class _ListingFavoritesScreenState extends State<ListingFavoritesScreen> {
  String _selectedFilter = 'all';
  String _currentSort = 'recent';
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<ListingFavoriteProvider>().loadFavorites();
    });
  }

  List<Listing> _filteredFavorites(List<Listing> favorites) {
    final normalizedQuery = _searchQuery.trim().toLowerCase();
    final filtered = switch (_selectedFilter) {
      'available' => favorites.where((listing) => listing.isAvailable).toList(),
      'rented' => favorites.where((listing) => listing.isRented).toList(),
      _ => List<Listing>.of(favorites),
    }.where((listing) {
      if (normalizedQuery.isEmpty) return true;
      return listing.title.toLowerCase().contains(normalizedQuery) ||
          listing.neighborhood.toLowerCase().contains(normalizedQuery) ||
          listing.propertyTypeLabel.toLowerCase().contains(normalizedQuery);
    }).toList();

    // USD and CDF amounts are not directly comparable. Group by currency
    // first, then compare rents only inside the same currency.
    switch (_currentSort) {
      case 'rent_asc':
        filtered.sort((a, b) {
          final currencyOrder = a.currency.compareTo(b.currency);
          return currencyOrder != 0
              ? currencyOrder
              : a.monthlyRent.compareTo(b.monthlyRent);
        });
      case 'rent_desc':
        filtered.sort((a, b) {
          final currencyOrder = a.currency.compareTo(b.currency);
          return currencyOrder != 0
              ? currencyOrder
              : b.monthlyRent.compareTo(a.monthlyRent);
        });
      default:
        filtered.sort(
          (a, b) => (b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0))
              .compareTo(a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0)),
        );
    }
    return filtered;
  }

  Future<void> _confirmClearFavorites(ListingFavoriteProvider provider) async {
    final shouldClear = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Vider les favoris ?'),
        content: const Text(
          'Tous vos logements favoris seront retirés de votre liste.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Vider'),
          ),
        ],
      ),
    );
    if (shouldClear != true || !mounted) return;

    final success = await provider.clearFavorites();
    if (!mounted) return;
    if (!success && provider.error != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(provider.error!)));
    }
  }

  Future<void> _removeFavorite(
    ListingFavoriteProvider provider,
    Listing listing,
  ) async {
    final success = await provider.removeFavorite(listing.id);
    if (!mounted) return;
    if (!success && provider.error != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(provider.error!)));
    }
  }

  Future<void> _showSortOptions() async {
    final selectedSort = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.borderColor,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              const Text(
                'Trier les logements',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              _sortOption(context, 'recent', 'Plus récents'),
              _sortOption(context, 'rent_asc', 'Loyer croissant (par devise)'),
              _sortOption(context, 'rent_desc', 'Loyer décroissant (par devise)'),
            ],
          ),
        ),
      ),
    );

    if (selectedSort != null && mounted) {
      setState(() => _currentSort = selectedSort);
    }
  }

  Widget _sortOption(BuildContext context, String value, String label) {
    return ListTile(
      title: Text(label),
      trailing: _currentSort == value
          ? const Icon(Icons.check_circle, color: AppColors.primary)
          : const Icon(Icons.circle_outlined, color: AppColors.textTertiary),
      onTap: () => Navigator.pop(context, value),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          tooltip: 'Retour',
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back_ios_new, size: 20),
        ),
        title: Consumer<ListingFavoriteProvider>(
          builder: (context, provider, _) => Text(
            provider.favorites.isEmpty
                ? 'Favoris'
                : 'Favoris (${provider.favorites.length})',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
        ),
        actions: [
          Consumer<ListingFavoriteProvider>(
            builder: (context, provider, _) => provider.favorites.isEmpty
                ? const SizedBox(width: 12)
                : IconButton(
                    tooltip: 'Vider les favoris',
                    onPressed: provider.updating || provider.loading
                        ? null
                        : () => _confirmClearFavorites(provider),
                    icon: const Icon(
                      Icons.delete_outline,
                      color: AppColors.error,
                    ),
                  ),
          ),
        ],
      ),
      body: Consumer<ListingFavoriteProvider>(
        builder: (context, provider, _) {
          if (provider.loading && provider.favorites.isEmpty) {
            return const AppLoadingState(
              message: 'Chargement de vos logements favoris…',
            );
          }
          if (provider.error != null && provider.favorites.isEmpty) {
            return AppErrorState(
              message: provider.error!,
              onRetry: provider.loadFavorites,
            );
          }
          if (provider.favorites.isEmpty) {
            return AppEmptyState(
              title: 'Aucun favori',
              message:
                  'Ajoutez des logements à vos favoris depuis leurs détails.',
              actionLabel: 'Rechercher un logement',
              onAction: () =>
                  Navigator.of(context).pushNamed(AppRoutes.listingList),
            );
          }

          final favorites = _filteredFavorites(provider.favorites);
          final availableCount = provider.favorites
              .where((listing) => listing.isAvailable)
              .length;
          final rentedCount = provider.favorites
              .where((listing) => listing.isRented)
              .length;

          return Column(
            children: [
              SizedBox(
                height: 52,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.xs,
                  ),
                  children: [
                    _filterChip(
                      key: const ValueKey('filter-all'),
                      label: 'Tous',
                      count: provider.favorites.length,
                      value: 'all',
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    _filterChip(
                      key: const ValueKey('filter-available'),
                      label: 'Disponibles',
                      count: availableCount,
                      value: 'available',
                      color: AppColors.success,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    _filterChip(
                      key: const ValueKey('filter-rented'),
                      label: 'Loués',
                      count: rentedCount,
                      value: 'rented',
                      color: AppColors.textSecondary,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  AppSpacing.xs,
                ),
                child: TextField(
                  key: const ValueKey('favorites-search'),
                  controller: _searchController,
                  onChanged: (value) => setState(() => _searchQuery = value),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Rechercher par logement ou quartier',
                    prefixIcon: const Icon(Icons.search, size: 20),
                    suffixIcon: _searchQuery.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Effacer la recherche',
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                            icon: const Icon(Icons.close, size: 18),
                          ),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AppColors.borderColor),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AppColors.borderColor),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AppColors.primary),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.sm,
                ),
                child: Row(
                  children: [
                    Text(
                      '${favorites.length} logement${favorites.length == 1 ? '' : 's'}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const Spacer(),
                    InkWell(
                      key: const ValueKey('favorites-sort'),
                      borderRadius: BorderRadius.circular(10),
                      onTap: _showSortOptions,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.borderColor),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.sort,
                              size: 15,
                              color: AppColors.textSecondary,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Text(
                              _sortLabel,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: provider.loadFavorites,
                  child: favorites.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: [
                            const SizedBox(height: 100),
                            AppEmptyState(
                              title: _searchQuery.isNotEmpty
                                  ? 'Aucun résultat'
                                  : 'Aucun logement dans ce filtre',
                              message: _searchQuery.isNotEmpty
                                  ? 'Aucun logement ne correspond à votre recherche.'
                                  : 'Choisissez un autre statut pour afficher vos favoris.',
                            ),
                            Center(
                              child: TextButton(
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() {
                                    _searchQuery = '';
                                    _selectedFilter = 'all';
                                  });
                                },
                                child: Text(
                                  _searchQuery.isNotEmpty || _selectedFilter != 'all'
                                      ? 'Effacer la recherche et le filtre'
                                      : 'Rechercher un logement',
                                ),
                              ),
                            ),
                          ],
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.lg,
                            AppSpacing.sm,
                            AppSpacing.lg,
                            AppSpacing.xl,
                          ),
                          itemCount: favorites.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: AppSpacing.md),
                          itemBuilder: (context, index) {
                            final listing = favorites[index];
                            return _FavoriteListingCard(
                              key: ValueKey('favorite-${listing.id}'),
                              listing: listing,
                              onTap: () {
                                if (!listing.isAvailable) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Ce logement n’est plus disponible à la location.',
                                      ),
                                    ),
                                  );
                                  return;
                                }
                                Navigator.of(context).pushNamed(
                                  AppRoutes.listingDetail,
                                  arguments: {'listingId': listing.id},
                                );
                              },
                              onRemove: provider.updating
                                  ? null
                                  : () => _removeFavorite(provider, listing),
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

  String get _sortLabel => switch (_currentSort) {
    'rent_asc' => 'Loyer ↑ / devise',
    'rent_desc' => 'Loyer ↓ / devise',
    _ => 'Récents',
  };

  Widget _filterChip({
    required Key key,
    required String label,
    required int count,
    required String value,
    Color color = AppColors.primary,
  }) {
    final isSelected = _selectedFilter == value;
    return ChoiceChip(
      key: key,
      selected: isSelected,
      showCheckmark: false,
      onSelected: (_) => setState(() => _selectedFilter = value),
      selectedColor: color,
      backgroundColor: Colors.white,
      side: BorderSide(color: isSelected ? color : AppColors.borderColor),
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label),
          const SizedBox(width: AppSpacing.xs),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            decoration: BoxDecoration(
              color: isSelected
                  ? Colors.white.withValues(alpha: 0.25)
                  : AppColors.surface,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text('$count', style: const TextStyle(fontSize: 10)),
          ),
        ],
      ),
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : AppColors.textPrimary,
        fontSize: 12,
        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
      ),
    );
  }
}

class _FavoriteListingCard extends StatelessWidget {
  const _FavoriteListingCard({
    super.key,
    required this.listing,
    required this.onTap,
    required this.onRemove,
  });

  final Listing listing;
  final VoidCallback onTap;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: AppColors.borderColor.withValues(alpha: 0.45),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.035),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              _FavoriteListingImage(photoUrl: listing.photoUrl),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      listing.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      '${listing.propertyTypeLabel} · ${listing.neighborhood}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      '${listing.monthlyRent.toStringAsFixed(0)} ${listing.currency} / mois',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Row(
                      children: [
                        Icon(
                          Icons.circle,
                          size: 7,
                          color: listing.isAvailable
                              ? AppColors.success
                              : AppColors.textTertiary,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Text(
                          listing.isAvailable
                              ? 'Disponible'
                              : listing.isRented
                              ? 'Loué'
                              : 'Indisponible',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: listing.isAvailable
                                ? AppColors.success
                                : AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        const Icon(
                          Icons.bed_outlined,
                          size: 12,
                          color: AppColors.textTertiary,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Text(
                          '${listing.bedrooms} ch.',
                          style: const TextStyle(
                            fontSize: 10,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              IconButton(
                tooltip: 'Retirer des favoris',
                onPressed: onRemove,
                visualDensity: VisualDensity.compact,
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.errorLight.withValues(alpha: 0.65),
                  foregroundColor: AppColors.error,
                ),
                icon: const Icon(Icons.delete_outline, size: 19),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FavoriteListingImage extends StatelessWidget {
  const _FavoriteListingImage({required this.photoUrl});

  final String? photoUrl;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(13),
      child: SizedBox(
        width: 80,
        height: 80,
        child: photoUrl == null || photoUrl!.isEmpty
            ? _placeholder()
            : Image.network(
                photoUrl!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _placeholder(),
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;
                  return const Center(
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  );
                },
              ),
      ),
    );
  }

  Widget _placeholder() {
    return const ColoredBox(
      color: AppColors.surface,
      child: Icon(Icons.home_work_outlined, color: AppColors.primary, size: 34),
    );
  }
}
