import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_state_widgets.dart';
import '../../../../routes/app_routes.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../../shared/widgets/navigation/logefacile_drawer.dart';
import '../../../../shared/widgets/navigation/logefacile_bottom_navigation.dart';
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

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<ListingFavoriteProvider>().loadFavorites();
    });
  }

  List<Listing> _filteredFavorites(List<Listing> favorites) {
    final filtered = switch (_selectedFilter) {
      'available' => favorites.where((listing) => listing.isAvailable).toList(),
      'rented' => favorites.where((listing) => listing.isRented).toList(),
      _ => List<Listing>.of(favorites),
    };

    switch (_currentSort) {
      case 'rent_asc':
        filtered.sort((a, b) => a.monthlyRent.compareTo(b.monthlyRent));
      case 'rent_desc':
        filtered.sort((a, b) => b.monthlyRent.compareTo(a.monthlyRent));
    }
    return filtered;
  }

  Future<void> _confirmClearFavorites(ListingFavoriteProvider provider) async {
    final shouldClear = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Vider les favoris ?'),
        content: Text(
          'Tous vos logements favoris seront retirés de votre liste.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Annuler'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.error),
            onPressed: () => Navigator.pop(context, true),
            child: Text('Vider'),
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
      backgroundColor: Theme.of(context).colorScheme.surface,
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
                  color: Theme.of(context).colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Trier les logements',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              _sortOption(context, 'recent', 'Plus récents'),
              _sortOption(context, 'rent_asc', 'Loyer croissant'),
              _sortOption(context, 'rent_desc', 'Loyer décroissant'),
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
          ? Icon(Icons.check_circle, color: Theme.of(context).colorScheme.primary)
          : Icon(Icons.circle_outlined, color: Theme.of(context).colorScheme.onSurfaceVariant),
      onTap: () => Navigator.pop(context, value),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider?>();
    final showGlobalNavigation = auth?.isOwner == true || auth?.isTenant == true;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      drawer: showGlobalNavigation ? const LogeFacileDrawer() : null,
      bottomNavigationBar: showGlobalNavigation ? const LogeFacileBottomNavigation() : null,
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: showGlobalNavigation
            ? Builder(
                builder: (drawerContext) => IconButton(
                  tooltip: 'Ouvrir le menu',
                  onPressed: () => Scaffold.of(drawerContext).openDrawer(),
                  icon: Icon(Icons.menu_rounded, size: 23),
                ),
              )
            : IconButton(
                tooltip: 'Retour',
                onPressed: () => Navigator.of(context).maybePop(),
                icon: Icon(Icons.arrow_back_ios_new, size: 20),
              ),
        title: Consumer<ListingFavoriteProvider>(
          builder: (context, provider, _) => Text(
            provider.favorites.isEmpty
                ? 'Favoris'
                : 'Favoris (${provider.favorites.length})',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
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
                    icon: Icon(
                      Icons.delete_outline,
                      color: Theme.of(context).colorScheme.error,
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
          final rentedCount = provider.favorites.length - availableCount;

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
                      color: Theme.of(context).colorScheme.secondary,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    _filterChip(
                      key: const ValueKey('filter-rented'),
                      label: 'Loués',
                      count: rentedCount,
                      value: 'rented',
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ],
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
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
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
                          color: Theme.of(context).colorScheme.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.sort,
                              size: 15,
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Text(
                              _sortLabel,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Theme.of(context).colorScheme.onSurfaceVariant,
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
                  color: Theme.of(context).colorScheme.onSurface,
                  onRefresh: provider.loadFavorites,
                  child: favorites.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: [
                            const SizedBox(height: 100),
                            const AppEmptyState(
                              title: 'Aucun logement dans ce filtre',
                              message:
                                  'Choisissez un autre statut pour afficher vos favoris.',
                            ),
                            Center(
                              child: TextButton(
                                onPressed: () =>
                                    setState(() => _selectedFilter = 'all'),
                                child: Text('Effacer le filtre'),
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
                              onTap: () => Navigator.of(context).pushNamed(
                                AppRoutes.listingDetail,
                                arguments: {'listingId': listing.id},
                              ),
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
    'rent_asc' => 'Loyer ↑',
    'rent_desc' => 'Loyer ↓',
    _ => 'Récents',
  };

  Widget _filterChip({
    required Key key,
    required String label,
    required int count,
    required String value,
    Color? color,
  }) {
    final chipColor = color ?? Theme.of(context).colorScheme.primary;
    final isSelected = _selectedFilter == value;
    return ChoiceChip(
      key: key,
      selected: isSelected,
      showCheckmark: false,
      onSelected: (_) => setState(() => _selectedFilter = value),
      selectedColor: chipColor,
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
      side: BorderSide(color: isSelected ? chipColor : Theme.of(context).colorScheme.outlineVariant),
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label),
          const SizedBox(width: AppSpacing.xs),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            decoration: BoxDecoration(
              color: isSelected
                  ? Theme.of(context).colorScheme.onPrimary.withValues(alpha: 0.16)
                  : Theme.of(context).colorScheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text('$count', style: TextStyle(fontSize: 10)),
          ),
        ],
      ),
      labelStyle: TextStyle(
        color: isSelected ? Theme.of(context).colorScheme.onPrimary : Theme.of(context).colorScheme.onSurface,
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
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.45),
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
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      '${listing.propertyTypeLabel} · ${listing.neighborhood}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      listing.monthlyRent > 0
                          ? '${listing.monthlyRent.toStringAsFixed(0)} ${listing.currency} / mois'
                          : 'Loyer à compléter',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Row(
                      children: [
                        Icon(
                          Icons.circle,
                          size: 7,
                          color: listing.isAvailable
                              ? (Theme.of(context).brightness == Brightness.dark
                                  ? const Color(0xFF75D5A7)
                                  : Theme.of(context).colorScheme.secondary)
                              : Theme.of(context).colorScheme.onSurfaceVariant,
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
                                ? (Theme.of(context).brightness == Brightness.dark
                                    ? const Color(0xFF75D5A7)
                                    : Theme.of(context).colorScheme.secondary)
                                : Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Icon(
                          Icons.bed_outlined,
                          size: 12,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Text(
                          '${listing.bedrooms == null ? 'À compléter' : '${listing.bedrooms} ch.'}',
                          style: TextStyle(
                            fontSize: 10,
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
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
                  backgroundColor: Theme.of(context).colorScheme.errorContainer.withValues(alpha: 0.65),
                  foregroundColor: Theme.of(context).colorScheme.error,
                ),
                icon: Icon(Icons.delete_outline, size: 19),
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
            ? _placeholder(context)
            : Image.network(
                photoUrl!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _placeholder(context),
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

  Widget _placeholder(BuildContext context) {
    return ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerHigh,
      child: Icon(Icons.home_work_outlined, color: Theme.of(context).colorScheme.primary, size: 34),
    );
  }
}
