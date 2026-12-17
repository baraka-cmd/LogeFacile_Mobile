import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_state_widgets.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../search/presentation/widgets/search_history.dart';
import '../../../search/presentation/widgets/search_bar.dart' as shop_search;
import '../../../../routes/app_routes.dart';
import '../../domain/entities/listing.dart';
import '../providers/public_listing_provider.dart';
import '../widgets/listing_card.dart';
import '../widgets/listing_favorite_button.dart';

class ListingSearchScreen extends StatefulWidget {
  const ListingSearchScreen({
    super.key,
    this.initialPropertyType,
    this.initialSort = 'recent',
    this.sectionTitle,
  });

  final String? initialPropertyType;
  final String initialSort;
  final String? sectionTitle;

  @override
  State<ListingSearchScreen> createState() => _ListingSearchScreenState();
}

class _ListingSearchScreenState extends State<ListingSearchScreen> {
  final _formKey = GlobalKey<FormState>();
  final _searchQuery = TextEditingController();
  final _neighborhood = TextEditingController();
  final _province = TextEditingController();
  final _city = TextEditingController();
  final _territory = TextEditingController();
  final _commune = TextEditingController();
  final _minRent = TextEditingController();
  final _maxRent = TextEditingController();
  final _bedrooms = TextEditingController();
  final _scrollController = ScrollController();
  String? _selectedPropertyType;
  String _selectedCurrency = 'USD';
  bool _currencyChanged = false;
  bool _searchSubmitted = false;
  String? _ignoreNextSearchChange;

  @override
  void initState() {
    super.initState();
    _selectedPropertyType = widget.initialPropertyType;
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<PublicListingProvider>().search(
        propertyType: _selectedPropertyType,
        sort: widget.initialSort,
      );
    });
  }

  @override
  void dispose() {
    _searchQuery.dispose();
    _neighborhood.dispose();
    _province.dispose();
    _city.dispose();
    _territory.dispose();
    _commune.dispose();
    _minRent.dispose();
    _maxRent.dispose();
    _bedrooms.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final provider = context.read<PublicListingProvider>();
    if (_scrollController.position.pixels <
        _scrollController.position.maxScrollExtent - 240) {
      return;
    }
    provider.loadMore();
  }

  Future<void> _search() {
    return context.read<PublicListingProvider>().search(
      query: _searchQuery.text.trim(),
      neighborhood: _neighborhood.text.trim(),
      province: _province.text.trim(),
      city: _city.text.trim(),
      territory: _territory.text.trim(),
      commune: _commune.text.trim(),
      minRent: double.tryParse(_minRent.text.trim()),
      currency: _currencyChanged ? _selectedCurrency : null,
      maxRent: double.tryParse(_maxRent.text.trim()),
      bedrooms: int.tryParse(_bedrooms.text.trim()),
      propertyType: _selectedPropertyType,
      sort: widget.initialSort,
    );
  }

  void _onQueryChanged(String query) {
    if (_ignoreNextSearchChange == query) {
      _ignoreNextSearchChange = null;
      return;
    }
    setState(() => _searchSubmitted = false);
    if (query.trim().isEmpty) {
      _search();
    } else {
      context.read<PublicListingProvider>().search(
        query: query,
        neighborhood: _neighborhood.text.trim(),
        province: _province.text.trim(),
        city: _city.text.trim(),
        territory: _territory.text.trim(),
        commune: _commune.text.trim(),
        minRent: double.tryParse(_minRent.text.trim()),
        currency: _currencyChanged ? _selectedCurrency : null,
        maxRent: double.tryParse(_maxRent.text.trim()),
        bedrooms: int.tryParse(_bedrooms.text.trim()),
        propertyType: _selectedPropertyType,
        sort: widget.initialSort,
      );
    }
  }

  Future<void> _submitSearch(String query) async {
    final normalized = query.trim();
    if (normalized.isEmpty) return;
    _ignoreNextSearchChange = normalized;
    _searchQuery.value = TextEditingValue(
      text: normalized,
      selection: TextSelection.collapsed(offset: normalized.length),
    );
    setState(() => _searchSubmitted = true);
    await SearchHistory.addToHistory(normalized);
    await _search();
  }

  void _clearSearch() {
    _ignoreNextSearchChange = '';
    _searchQuery.clear();
    setState(() => _searchSubmitted = false);
    _search();
  }

  void _selectSearchHistory(String query) {
    _ignoreNextSearchChange = query;
    _searchQuery.value = TextEditingValue(
      text: query,
      selection: TextSelection.collapsed(offset: query.length),
    );
    _submitSearch(query);
  }

  Future<void> _applyFilters() async {
    if (!_formKey.currentState!.validate()) return;
    final minimum = double.tryParse(_minRent.text.trim());
    final maximum = double.tryParse(_maxRent.text.trim());
    if (minimum != null && maximum != null && minimum > maximum) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Le loyer minimum ne peut pas dépasser le maximum.'),
        ),
      );
      return;
    }
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
    await _search();
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _resetFilters() async {
    _searchQuery.clear();
    _neighborhood.clear();
    _province.clear();
    _city.clear();
    _territory.clear();
    _commune.clear();
    _minRent.clear();
    _maxRent.clear();
    _bedrooms.clear();
    setState(() {
      _selectedPropertyType = null;
      _selectedCurrency = 'USD';
      _currencyChanged = false;
      _searchSubmitted = false;
    });
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
    await context.read<PublicListingProvider>().search(
      sort: widget.initialSort,
    );
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _openFilters() {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg,
          MediaQuery.viewInsetsOf(context).bottom + AppSpacing.lg,
        ),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.borderColor,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                const Text(
                  'Filtres',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  controller: _province,
                  label: 'Province',
                  prefixIcon: Icons.map_outlined,
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: AppTextField(
                        controller: _city,
                        label: 'Ville',
                        prefixIcon: Icons.location_city_outlined,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: AppTextField(
                        controller: _territory,
                        label: 'Territoire',
                        prefixIcon: Icons.public_outlined,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                AppTextField(
                  controller: _commune,
                  label: 'Commune',
                  prefixIcon: Icons.place_outlined,
                ),
                const SizedBox(height: AppSpacing.sm),
                AppTextField(
                  controller: _neighborhood,
                  label: 'Quartier',
                  prefixIcon: Icons.location_on_outlined,
                ),
                const SizedBox(height: AppSpacing.sm),
                DropdownButtonFormField<String>(
                  key: ValueKey(_selectedCurrency),
                  initialValue: _selectedCurrency,
                  decoration: const InputDecoration(
                    labelText: 'Devise du loyer',
                  ),
                  items: const [
                    DropdownMenuItem(value: 'USD', child: Text('Dollar américain (USD)')),
                    DropdownMenuItem(value: 'CDF', child: Text('Franc congolais (CDF)')),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        _selectedCurrency = value;
                        _currencyChanged = true;
                      });
                    }
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: AppTextField(
                        controller: _minRent,
                        label: 'Loyer minimum',
                        keyboardType: TextInputType.number,
                        prefixIcon: Icons.payments_outlined,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return null;
                          }
                          final rent = double.tryParse(value.trim());
                          return rent == null || rent <= 0
                              ? 'Loyer invalide'
                              : null;
                        },
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: AppTextField(
                        controller: _maxRent,
                        label: 'Loyer maximum',
                        keyboardType: TextInputType.number,
                        prefixIcon: Icons.payments_outlined,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return null;
                          }
                          final rent = double.tryParse(value.trim());
                          return rent == null || rent <= 0
                              ? 'Loyer invalide'
                              : null;
                        },
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: AppTextField(
                        controller: _bedrooms,
                        label: 'Chambres',
                        keyboardType: TextInputType.number,
                        prefixIcon: Icons.bed_outlined,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return null;
                          }
                          final bedrooms = int.tryParse(value.trim());
                          return bedrooms == null || bedrooms < 1
                              ? 'Nombre invalide'
                              : null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: [
                    Expanded(
                      child: AppButton(
                        label: 'Appliquer',
                        icon: Icons.search,
                        onPressed: _applyFilters,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: AppButton(
                        label: 'Réinitialiser',
                        icon: Icons.clear,
                        isOutlined: true,
                        onPressed: _resetFilters,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceAlt,
      appBar: AppBar(
        backgroundColor: AppColors.surfaceAlt,
        elevation: 0,
        title: Text(
          widget.sectionTitle ?? 'Explorer les logements',
          style: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Mes favoris',
            onPressed: () =>
                Navigator.pushNamed(context, AppRoutes.listingFavorites),
            icon: const Icon(
              Icons.favorite_outline,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
      body: Consumer<PublicListingProvider>(
        builder: (context, provider, _) {
          if (provider.loading && provider.listings.isEmpty) {
            return const AppLoadingState(message: 'Recherche des logements…');
          }
          if (provider.error != null && provider.listings.isEmpty) {
            return AppErrorState(
              message: provider.error!,
              onRetry: provider.refresh,
            );
          }

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.sm,
                  AppSpacing.xs,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: shop_search.CustomSearchBar(
                        controller: _searchQuery,
                        autoFocus: false,
                        hintText: 'Ville, quartier ou type de logement',
                        onChanged: _onQueryChanged,
                        onSubmitted: _submitSearch,
                        onClear: _clearSearch,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    IconButton(
                      tooltip: 'Filtres',
                      onPressed: _openFilters,
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.primarySoft,
                        foregroundColor: AppColors.primaryDark,
                        minimumSize: const Size(46, 46),
                      ),
                      icon: const Icon(Icons.tune),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 48,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: 6,
                  ),
                  children: [
                    _buildTypeChip(
                      label: 'Tous',
                      type: null,
                      onSelected: () => _selectType(null),
                    ),
                    ...Listing.propertyTypes.map(
                      (type) => Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: _buildTypeChip(
                          label: Listing.propertyTypeName(type),
                          type: type,
                          onSelected: () => _selectType(type),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (widget.sectionTitle != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.xs,
                    AppSpacing.lg,
                    AppSpacing.xs,
                  ),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      widget.sectionTitle!,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ),
              if (_searchQuery.text.trim().isEmpty)
                SearchHistory(onSearchSelected: _selectSearchHistory)
              else if (!_searchSubmitted)
                _buildListingSuggestions(provider),
              if (provider.error != null)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                  ),
                  child: Text(
                    provider.error!,
                    style: const TextStyle(color: AppColors.error),
                  ),
                ),
              if (provider.listings.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.xs,
                    AppSpacing.lg,
                    AppSpacing.xs,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.home_work_outlined,
                        color: AppColors.primary,
                        size: 17,
                      ),
                      const SizedBox(width: 7),
                      Text(
                        '${provider.listings.length} logement${provider.listings.length == 1 ? '' : 's'} trouvé${provider.listings.length == 1 ? '' : 's'}',
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const Spacer(),
                      if (provider.hasActiveFilters)
                        TextButton(
                          onPressed: _resetFilters,
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                          ),
                          child: const Text('Effacer les filtres'),
                        ),
                    ],
                  ),
                ),
              Expanded(
                child: provider.listings.isEmpty
                    ? AppEmptyState(
                        title: 'Aucun logement trouvé',
                        message: provider.hasActiveFilters
                            ? 'Aucun logement ne correspond à ces critères. Modifiez la localisation ou augmentez votre budget.'
                            : 'Aucun logement disponible pour le moment. Réessayez plus tard.',
                        actionLabel: provider.hasActiveFilters
                            ? 'Réinitialiser les filtres'
                            : null,
                        onAction: provider.hasActiveFilters
                            ? _resetFilters
                            : null,
                      )
                    : RefreshIndicator(
                        onRefresh: provider.refresh,
                        child: GridView.builder(
                          controller: _scrollController,
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.lg,
                            AppSpacing.sm,
                            AppSpacing.lg,
                            AppSpacing.xl,
                          ),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                mainAxisSpacing: 12,
                                crossAxisSpacing: 12,
                                childAspectRatio: 0.64,
                              ),
                          itemCount:
                              provider.listings.length +
                              (provider.loadingMore ? 1 : 0),
                          itemBuilder: (context, index) {
                            if (index == provider.listings.length) {
                              return const Center(
                                child: CircularProgressIndicator(),
                              );
                            }
                            final listing = provider.listings[index];
                            return ListingCard(
                              listing: listing,
                              compact: true,
                              trailing: ListingFavoriteButton(
                                listingId: listing.id,
                              ),
                              onTap: () => Navigator.pushNamed(
                                context,
                                AppRoutes.listingDetail,
                                arguments: {'listingId': listing.id},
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

  Widget _buildListingSuggestions(PublicListingProvider provider) {
    if (provider.loading && provider.listings.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Center(
          child: SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }
    if (provider.listings.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xs,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(bottom: 4),
            child: Text(
              'LOGEMENTS SUGGÉRÉS',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.7,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          ...provider.listings
              .take(3)
              .map(
                (listing) => ListTile(
                  dense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                  leading: const CircleAvatar(
                    backgroundColor: AppColors.primarySoft,
                    child: Icon(
                      Icons.home_work_outlined,
                      color: AppColors.primary,
                      size: 19,
                    ),
                  ),
                  title: Text(
                    listing.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  subtitle: Text(
                    '${listing.neighborhood} · ${listing.monthlyRent.toStringAsFixed(0)} ${listing.currency}/mois',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  trailing: const Icon(
                    Icons.north_west,
                    size: 15,
                    color: AppColors.textSecondary,
                  ),
                  onTap: () => Navigator.pushNamed(
                    context,
                    AppRoutes.listingDetail,
                    arguments: {'listingId': listing.id},
                  ),
                ),
              ),
        ],
      ),
    );
  }

  Widget _buildTypeChip({
    required String label,
    required String? type,
    required VoidCallback onSelected,
  }) {
    final selected = _selectedPropertyType == type;
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: selected ? Colors.white : AppColors.textPrimary,
        ),
      ),
      selected: _selectedPropertyType == type,
      selectedColor: AppColors.primary,
      backgroundColor: AppColors.surfaceAlt,
      side: BorderSide(
        color: selected ? AppColors.primary : AppColors.borderColor,
      ),
      showCheckmark: false,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      onSelected: (_) => onSelected(),
    );
  }

  Future<void> _selectType(String? type) async {
    setState(() => _selectedPropertyType = type);
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
    await _search();
  }
}
