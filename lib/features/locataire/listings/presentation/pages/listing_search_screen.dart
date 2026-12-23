import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/app_state_widgets.dart';
import '../../../../../core/widgets/app_text_field.dart';
import '../../../discovery/search/presentation/widgets/search_history.dart';
import '../../../discovery/search/presentation/widgets/search_bar.dart'
    as shop_search;
import '../../../../../routes/app_routes.dart';
import '../../../../../shared/widgets/navigation/logefacile_drawer.dart';
import '../../../../../shared/widgets/navigation/logefacile_bottom_navigation.dart';
import '../../../../../shared/widgets/navigation/logefacile_app_bar.dart';
import '../../../../shared/auth/presentation/providers/auth_provider.dart';
import '../../../../shared/listings/domain/entities/listing.dart';
import '../../../../shared/listings/data/listing_api.dart';
import '../providers/public_listing_provider.dart';
import '../../../../shared/listings/presentation/widgets/listing_card.dart';
import '../../../../shared/listings/presentation/widgets/listing_favorite_button.dart';

class ListingSearchScreen extends StatefulWidget {
  const ListingSearchScreen({
    super.key,
    this.initialPropertyType,
    this.initialSort = 'recent',
    this.sectionTitle,
    this.initialQuery,
    this.api,
  });

  final String? initialPropertyType;
  final String initialSort;
  final String? sectionTitle;
  final String? initialQuery;
  final ListingApi? api;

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
  Timer? _searchDebounce;
  String? _selectedPropertyType;
  String? _selectedCurrency;
  late String _sort;
  bool _isGridView = true;
  bool _searchSubmitted = false;
  String? _ignoreNextSearchChange;
  String? _selectedNeighborhood;
  String _bedroomsMode = 'exact';
  late final ListingApi _suggestionsApi;
  List<Map<String, dynamic>> _neighborhoodSuggestions = [];
  List<Map<String, dynamic>> _propertyTypeSuggestions = [];
  List<Map<String, dynamic>> _catalogListingSuggestions = [];
  List<Map<String, dynamic>> _popularSearches = [];
  int _suggestionRevision = 0;

  @override
  void initState() {
    super.initState();
    _suggestionsApi = widget.api ?? ListingApi();
    _searchQuery.text = widget.initialQuery ?? '';
    _selectedPropertyType = widget.initialPropertyType;
    _sort = widget.initialSort;
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<PublicListingProvider>().search(
        query: widget.initialQuery,
        propertyType: _selectedPropertyType,
        sort: _sort,
      );
      _loadCatalogSuggestions(widget.initialQuery ?? '');
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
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
      neighborhood: _neighborhood.text.trim().isNotEmpty
          ? _neighborhood.text.trim()
          : _selectedNeighborhood,
      province: _province.text.trim(),
      city: _city.text.trim(),
      territory: _territory.text.trim(),
      commune: _commune.text.trim(),
      minRent: double.tryParse(_minRent.text.trim()),
      maxRent: double.tryParse(_maxRent.text.trim()),
      currency: _selectedCurrency,
      bedrooms: int.tryParse(_bedrooms.text.trim()),
      bedroomsMode: _bedroomsMode,
      propertyType: _selectedPropertyType,
      sort: _sort,
    );
  }

  void _onQueryChanged(String query) {
    if (_ignoreNextSearchChange == query) {
      _ignoreNextSearchChange = null;
      return;
    }
    setState(() {
      _searchSubmitted = false;
      _selectedNeighborhood = null;
    });
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      _loadCatalogSuggestions(query);
      _search();
    });
  }

  Future<void> _submitSearch(String query) async {
    _searchDebounce?.cancel();
    final normalized = query.trim();
    if (normalized.isEmpty) return;
    _ignoreNextSearchChange = normalized;
    _selectedNeighborhood = null;
    _searchQuery.value = TextEditingValue(
      text: normalized,
      selection: TextSelection.collapsed(offset: normalized.length),
    );
    setState(() => _searchSubmitted = true);
    await SearchHistory.addToHistory(
      normalized,
      userScope: _searchHistoryScope,
    );
    await _loadCatalogSuggestions(normalized);
    await _search();
  }

  void _clearSearch() {
    _searchDebounce?.cancel();
    _ignoreNextSearchChange = '';
    _selectedNeighborhood = null;
    setState(() => _searchSubmitted = false);
    _loadCatalogSuggestions('');
    _search();
  }

  void _selectSearchHistory(String query) {
    _ignoreNextSearchChange = query;
    _selectedNeighborhood = null;
    _searchQuery.value = TextEditingValue(
      text: query,
      selection: TextSelection.collapsed(offset: query.length),
    );
    _submitSearch(query);
  }

  String get _searchHistoryScope {
    final auth = context.read<AuthProvider?>();
    if (auth == null || !auth.isAuthenticated) return 'guest';
    return auth.user?.id.toString() ?? 'guest';
  }

  Future<void> _applyFilters() async {
    _searchDebounce?.cancel();
    if (!_formKey.currentState!.validate()) return;
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
    await _search();
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _resetFilters({bool closeFilterSheet = false}) async {
    _searchDebounce?.cancel();
    _ignoreNextSearchChange = '';
    _searchQuery.clear();
    _neighborhood.clear();
    _province.clear();
    _city.clear();
    _territory.clear();
    _commune.clear();
    _minRent.clear();
    _maxRent.clear();
    _bedrooms.clear();
    _selectedNeighborhood = null;
    setState(() {
      _selectedPropertyType = null;
      _selectedCurrency = null;
      _bedroomsMode = 'exact';
      _sort = widget.initialSort;
      _searchSubmitted = false;
    });
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
    await context.read<PublicListingProvider>().search(sort: _sort);
    _loadCatalogSuggestions('');
    if (closeFilterSheet && mounted) Navigator.of(context).pop();
  }

  Future<void> _openFilters() {
    _searchDebounce?.cancel();
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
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
                      color: Theme.of(context).colorScheme.outlineVariant,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'Filtres',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: AppTextField(
                        controller: _minRent,
                        label: 'Loyer minimum',
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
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
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        prefixIcon: Icons.payments_outlined,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return null;
                          }
                          final rent = double.tryParse(value.trim());
                          if (rent == null || rent <= 0) {
                            return 'Loyer invalide';
                          }
                          final minimum = double.tryParse(_minRent.text.trim());
                          return minimum != null && rent < minimum
                              ? 'Inférieur au minimum'
                              : null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<String>(
                  key: const ValueKey('listing-currency-filter'),
                  initialValue: _selectedCurrency,
                  isExpanded: true,
                  hint: Text('Toutes les devises'),
                  decoration: const InputDecoration(
                    labelText: 'Devise du loyer',
                    prefixIcon: Icon(Icons.currency_exchange_outlined),
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem<String>(
                      value: null,
                      child: Text('Toutes les devises'),
                    ),
                    DropdownMenuItem<String>(value: 'USD', child: Text('USD')),
                    DropdownMenuItem<String>(value: 'CDF', child: Text('CDF')),
                  ],
                  validator: (value) {
                    final hasRentRange =
                        _minRent.text.trim().isNotEmpty ||
                        _maxRent.text.trim().isNotEmpty;
                    final sortsByRent =
                        _sort == 'rent_asc' || _sort == 'rent_desc';
                    return (hasRentRange || sortsByRent) && value == null
                        ? 'Choisissez USD ou CDF pour comparer les loyers'
                        : null;
                  },
                  onChanged: (value) =>
                      setState(() => _selectedCurrency = value),
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  fieldKey: const ValueKey('filter-bedrooms'),
                  controller: _bedrooms,
                  label: 'Nombre de chambres',
                  keyboardType: TextInputType.number,
                  prefixIcon: Icons.bed_outlined,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) return null;
                    final bedrooms = int.tryParse(value.trim());
                    return bedrooms == null || bedrooms < 1 || bedrooms > 100
                        ? 'Nombre invalide'
                        : null;
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<String>(
                  key: const ValueKey('listing-bedroom-mode-filter'),
                  initialValue: _bedroomsMode,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Filtre des chambres',
                    prefixIcon: Icon(Icons.bed_outlined),
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'exact',
                      child: Text('Exactement ce nombre'),
                    ),
                    DropdownMenuItem(
                      value: 'minimum',
                      child: Text('Au moins ce nombre'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _bedroomsMode = value);
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<String>(
                  key: const ValueKey('listing-property-type-filter'),
                  initialValue: _selectedPropertyType,
                  isExpanded: true,
                  hint: Text('Tous les types'),
                  decoration: const InputDecoration(
                    labelText: 'Type de logement',
                    prefixIcon: Icon(Icons.home_work_outlined),
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    const DropdownMenuItem<String>(
                      value: null,
                      child: Text('Tous les types'),
                    ),
                    ...Listing.propertyTypes.map(
                      (type) => DropdownMenuItem<String>(
                        value: type,
                        child: Text(Listing.propertyTypeName(type)),
                      ),
                    ),
                  ],
                  onChanged: (value) =>
                      setState(() => _selectedPropertyType = value),
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  fieldKey: const ValueKey('filter-province'),
                  controller: _province,
                  label: 'Province',
                  prefixIcon: Icons.map_outlined,
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: AppTextField(
                        fieldKey: const ValueKey('filter-city'),
                        controller: _city,
                        label: 'Ville',
                        prefixIcon: Icons.location_city_outlined,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: AppTextField(
                        fieldKey: const ValueKey('filter-territory'),
                        controller: _territory,
                        label: 'Territoire',
                        prefixIcon: Icons.public_outlined,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                AppTextField(
                  fieldKey: const ValueKey('filter-commune'),
                  controller: _commune,
                  label: 'Commune',
                  prefixIcon: Icons.place_outlined,
                ),
                const SizedBox(height: AppSpacing.sm),
                AppTextField(
                  fieldKey: const ValueKey('filter-neighborhood'),
                  controller: _neighborhood,
                  label: 'Quartier',
                  prefixIcon: Icons.location_on_outlined,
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
                        onPressed: () => _resetFilters(closeFilterSheet: true),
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
    final searchHistoryScope = context.select<AuthProvider?, String>((auth) {
      if (auth == null || !auth.isAuthenticated) return 'guest';
      return auth.user?.id.toString() ?? 'guest';
    });
    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: Theme.of(context).colorScheme.surface,
      drawer: const LogeFacileDrawer(),
      bottomNavigationBar: const LogeFacileBottomNavigation(),
      appBar: LogeFacileAppBar(
        title: widget.sectionTitle ?? 'Explorer les logements',
        actions: [
          IconButton(
            tooltip: 'Mes favoris',
            onPressed: () =>
                Navigator.pushNamed(context, AppRoutes.listingFavorites),
            icon: Icon(
              Icons.favorite_outline,
              color: Theme.of(context).colorScheme.onSurface,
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
              onRetry: _refreshResults,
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
                        debounceDuration: Duration.zero,
                        hintText: 'Titre, quartier ou type de logement...',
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
                        backgroundColor: Theme.of(
                          context,
                        ).colorScheme.primaryContainer,
                        foregroundColor: Theme.of(
                          context,
                        ).colorScheme.onPrimaryContainer,
                        minimumSize: const Size(46, 46),
                      ),
                      icon: Icon(Icons.tune),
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
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.xs,
                  AppSpacing.lg,
                  AppSpacing.xs,
                ),
                child: Row(
                  children: [
                    TextButton.icon(
                      onPressed: _openSort,
                      icon: Icon(Icons.sort, size: 18),
                      label: Text(_sortLabel),
                    ),
                    const Spacer(),
                    IconButton(
                      tooltip: _isGridView ? 'Vue liste' : 'Vue grille',
                      onPressed: () =>
                          setState(() => _isGridView = !_isGridView),
                      icon: Icon(
                        _isGridView
                            ? Icons.view_list_outlined
                            : Icons.grid_view,
                      ),
                    ),
                  ],
                ),
              ),
              if (provider.hasActiveFilters)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                  ),
                  child: _buildActiveFilterChips(),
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
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  ),
                ),
              if (_searchQuery.text.trim().isEmpty &&
                  !provider.hasActiveFilters)
                SearchHistory(
                  userScope: searchHistoryScope,
                  onSearchSelected: _selectSearchHistory,
                ),
              if (!_searchSubmitted &&
                  ((_searchQuery.text.trim().isEmpty &&
                          !provider.hasActiveFilters) ||
                      _searchQuery.text.trim().isNotEmpty))
                _buildCatalogSuggestions(),
              // Les annonces suggérées sont déjà fournies par le catalogue via
              // _buildCatalogSuggestions. Ne pas dupliquer les mêmes résultats
              // dans une seconde liste qui provoque un débordement sur mobile.
              if (provider.error != null)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                  ),
                  child: Text(
                    provider.error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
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
                      Icon(
                        Icons.home_work_outlined,
                        color: Theme.of(context).colorScheme.primary,
                        size: 17,
                      ),
                      const SizedBox(width: 7),
                      Text(
                        '${provider.totalResults} logement${provider.totalResults == 1 ? '' : 's'} trouvé${provider.totalResults == 1 ? '' : 's'}',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const Spacer(),
                      if (provider.hasActiveFilters)
                        TextButton(
                          onPressed: () => _resetFilters(),
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                          ),
                          child: Text('Effacer les filtres'),
                        ),
                    ],
                  ),
                ),
              Expanded(
                child: provider.listings.isEmpty
                    ? AppEmptyState(
                        title: 'Aucun logement trouvé',
                        message: provider.hasActiveFilters
                            ? 'Aucun logement ne correspond à ces critères. Modifiez votre recherche ou votre budget.'
                            : 'Aucun logement disponible pour le moment. Réessayez plus tard.',
                        actionLabel: provider.hasActiveFilters
                            ? 'Réinitialiser les filtres'
                            : null,
                        onAction: provider.hasActiveFilters
                            ? () => _resetFilters()
                            : null,
                      )
                    : RefreshIndicator(
                        onRefresh: _refreshResults,
                        child: _isGridView
                            ? GridView.builder(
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
                                    onTap: () => _openListing(listing.id),
                                  );
                                },
                              )
                            : ListView.builder(
                                controller: _scrollController,
                                padding: const EdgeInsets.fromLTRB(
                                  AppSpacing.lg,
                                  AppSpacing.sm,
                                  AppSpacing.lg,
                                  AppSpacing.xl,
                                ),
                                itemCount:
                                    provider.listings.length +
                                    (provider.loadingMore ? 1 : 0),
                                itemBuilder: (context, index) {
                                  if (index == provider.listings.length) {
                                    return const Padding(
                                      padding: EdgeInsets.all(20),
                                      child: Center(
                                        child: CircularProgressIndicator(),
                                      ),
                                    );
                                  }
                                  final listing = provider.listings[index];
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 10),
                                    child: ListingCard(
                                      listing: listing,
                                      compact: false,
                                      trailing: ListingFavoriteButton(
                                        listingId: listing.id,
                                      ),
                                      onTap: () => _openListing(listing.id),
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

  String get _sortLabel => switch (_sort) {
    'rent_asc' => 'Loyer croissant',
    'rent_desc' => 'Loyer décroissant',
    'popular' => 'Populaires',
    _ => 'Plus récents',
  };

  Future<void> _openSort() async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final option in const [
              ('recent', 'Plus récents'),
              ('rent_asc', 'Loyer le moins cher'),
              ('rent_desc', 'Loyer le plus élevé'),
              ('popular', 'Populaires'),
            ])
              ListTile(
                title: Text(option.$2),
                trailing: _sort == option.$1
                    ? Icon(
                        Icons.check,
                        color: Theme.of(context).colorScheme.primary,
                      )
                    : null,
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  if (_sort == option.$1) return;
                  final sortsByRent =
                      option.$1 == 'rent_asc' || option.$1 == 'rent_desc';
                  if (sortsByRent && _selectedCurrency == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Choisissez USD ou CDF dans les filtres avant de trier par loyer.',
                        ),
                      ),
                    );
                    return;
                  }
                  _searchDebounce?.cancel();
                  setState(() => _sort = option.$1);
                  _search();
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildActiveFilterChips() {
    final chips = <Widget>[];
    final query = _searchQuery.text.trim();
    if (query.isNotEmpty) {
      chips.add(
        _activeChip(query, () {
          _searchDebounce?.cancel();
          _ignoreNextSearchChange = '';
          _searchQuery.clear();
          setState(() => _searchSubmitted = false);
          _search();
        }),
      );
    }
    if (_minRent.text.trim().isNotEmpty) {
      chips.add(
        _activeChip('Min. ${_minRent.text} ${_selectedCurrency ?? ''}', () {
          _searchDebounce?.cancel();
          _minRent.clear();
          _search();
        }),
      );
    }
    if (_maxRent.text.trim().isNotEmpty) {
      chips.add(
        _activeChip('Max. ${_maxRent.text} ${_selectedCurrency ?? ''}', () {
          _searchDebounce?.cancel();
          _maxRent.clear();
          _search();
        }),
      );
    }
    if (_selectedCurrency != null) {
      chips.add(
        _activeChip('Devise : $_selectedCurrency', () {
          _searchDebounce?.cancel();
          setState(() {
            _selectedCurrency = null;
            _minRent.clear();
            _maxRent.clear();
            if (_sort == 'rent_asc' || _sort == 'rent_desc') _sort = 'recent';
          });
          _search();
        }),
      );
    }
    if (_bedrooms.text.trim().isNotEmpty) {
      chips.add(
        _activeChip('${_bedrooms.text} chambres', () {
          _searchDebounce?.cancel();
          _bedrooms.clear();
          _search();
        }),
      );
    }
    if (_selectedPropertyType != null) {
      chips.add(
        _activeChip(Listing.propertyTypeName(_selectedPropertyType!), () {
          _searchDebounce?.cancel();
          setState(() => _selectedPropertyType = null);
          _search();
        }),
      );
    }
    for (final entry in <(String, TextEditingController)>[
      ('Province', _province),
      ('Ville', _city),
      ('Territoire', _territory),
      ('Commune', _commune),
      ('Quartier', _neighborhood),
    ]) {
      final value = entry.$2.text.trim();
      if (value.isEmpty) continue;
      chips.add(
        _activeChip('${entry.$1} : $value', () {
          _searchDebounce?.cancel();
          entry.$2.clear();
          _search();
        }),
      );
    }
    return Wrap(spacing: 6, runSpacing: 4, children: chips);
  }

  Widget _activeChip(String label, VoidCallback onDeleted) => InputChip(
    label: Text(label, style: TextStyle(fontSize: 11)),
    onDeleted: onDeleted,
    visualDensity: VisualDensity.compact,
  );

  void _openListing(int listingId) {
    Navigator.pushNamed(
      context,
      AppRoutes.listingDetail,
      arguments: {'listingId': listingId},
    );
  }

  Future<void> _loadCatalogSuggestions(String query) async {
    final revision = ++_suggestionRevision;
    try {
      final response = await _suggestionsApi.publicSuggestions(query);
      final payload = response['data'] is Map
          ? Map<String, dynamic>.from(response['data'] as Map)
          : response;

      List<Map<String, dynamic>> readList(String key) {
        final value = payload[key];
        if (value is! List) return [];
        return value
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList(growable: false);
      }

      final neighborhoods = readList('neighborhoods');
      final propertyTypes = readList('property_types');
      final listings = readList('listings');
      final popular = readList('popular_searches');
      if (!mounted || revision != _suggestionRevision) return;

      final normalized = query.trim().toLowerCase();
      String? exactNeighborhood;
      for (final item in neighborhoods) {
        final label = item['label']?.toString().trim() ?? '';
        if (label.isNotEmpty && label.toLowerCase() == normalized) {
          exactNeighborhood = label;
          break;
        }
      }

      setState(() {
        _neighborhoodSuggestions = neighborhoods;
        _propertyTypeSuggestions = propertyTypes;
        _catalogListingSuggestions = listings;
        _popularSearches = popular;
        if (exactNeighborhood != null && exactNeighborhood.isNotEmpty) {
          _selectedNeighborhood = exactNeighborhood;
        }
      });

      if (exactNeighborhood != null && exactNeighborhood.isNotEmpty) {
        await _search();
      }
    } catch (_) {
      if (!mounted || revision != _suggestionRevision) return;
      setState(() {
        _neighborhoodSuggestions = [];
        _propertyTypeSuggestions = [];
        _catalogListingSuggestions = [];
        _popularSearches = [];
      });
    }
  }

  Future<void> _selectNeighborhoodSuggestion(String neighborhood) async {
    _ignoreNextSearchChange = neighborhood;
    _selectedNeighborhood = neighborhood;
    _searchQuery.value = TextEditingValue(
      text: neighborhood,
      selection: TextSelection.collapsed(offset: neighborhood.length),
    );
    setState(() => _searchSubmitted = true);
    await _search();
  }

  Future<void> _selectPropertyTypeSuggestion(String propertyType) async {
    setState(() {
      _selectedPropertyType = propertyType;
      _searchSubmitted = true;
    });
    await _search();
  }

  Widget _buildCatalogSuggestions() {
    final query = _searchQuery.text.trim();
    final isPopular = query.isEmpty;
    final hasSuggestions =
        _neighborhoodSuggestions.isNotEmpty ||
        _propertyTypeSuggestions.isNotEmpty ||
        _catalogListingSuggestions.isNotEmpty ||
        _popularSearches.isNotEmpty;
    if (!hasSuggestions) return const SizedBox.shrink();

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
          Text(
            isPopular ? 'SUGGESTIONS DU CATALOGUE' : 'SUGGESTIONS',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.7,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: isPopular ? 150 : 130),
            child: SingleChildScrollView(
              child: Column(
                children: [
                  if (isPopular)
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: _popularSearches.map((item) {
                        final label = item['label']?.toString() ?? '';
                        final queryValue = item['query']?.toString() ?? label;
                        final count = item['count'];
                        return ActionChip(
                          label: Text(
                            count is num ? '$label · $count annonces' : label,
                          ),
                          onPressed: queryValue.trim().isEmpty
                              ? null
                              : () => _submitSearch(queryValue),
                        );
                      }).toList(),
                    ),
                  ..._neighborhoodSuggestions.map((item) {
                    final label = item['label']?.toString() ?? '';
                    return ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        Icons.location_on_outlined,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      title: Text(label),
                      subtitle: const Text('Quartier'),
                      onTap: label.isEmpty
                          ? null
                          : () => _selectNeighborhoodSuggestion(label),
                    );
                  }),
                  ..._propertyTypeSuggestions.map((item) {
                    final label = item['label']?.toString() ?? '';
                    final value = item['value']?.toString() ?? '';
                    return ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        Icons.home_work_outlined,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      title: Text(label),
                      subtitle: const Text('Type de logement'),
                      onTap: value.isEmpty
                          ? null
                          : () => _selectPropertyTypeSuggestion(value),
                    );
                  }),
                  ..._catalogListingSuggestions.map((item) {
                    final listing = Listing.fromJson(item);
                    return ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        Icons.home_outlined,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      title: Text(
                        listing.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        '${listing.neighborhood} · ${listing.monthlyRent.toStringAsFixed(0)} ${listing.currency}/mois',
                      ),
                      onTap: () => Navigator.pushNamed(
                        context,
                        AppRoutes.listingDetail,
                        arguments: {'listingId': listing.id},
                      ),
                    );
                  }),
                ],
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
          color: selected
              ? Colors.white
              : Theme.of(context).colorScheme.onSurface,
        ),
      ),
      selected: _selectedPropertyType == type,
      selectedColor: Theme.of(context).colorScheme.primary,
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHigh,
      side: BorderSide(
        color: selected
            ? Theme.of(context).colorScheme.primary
            : Theme.of(context).colorScheme.outlineVariant,
      ),
      showCheckmark: false,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      onSelected: (_) => onSelected(),
    );
  }

  Future<void> _refreshResults() async {
    _searchDebounce?.cancel();
    await _search();
  }

  Future<void> _selectType(String? type) async {
    _searchDebounce?.cancel();
    setState(() => _selectedPropertyType = type);
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
    await _search();
  }
}
