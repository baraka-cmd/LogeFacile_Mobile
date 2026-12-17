import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_state_widgets.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../search/presentation/providers/search_provider.dart';
import '../../../search/presentation/widgets/search_history.dart';
import '../../../search/presentation/widgets/search_bar.dart' as shop_search;
import '../../../../routes/app_routes.dart';
import '../../domain/entities/listing.dart';
import '../../data/listing_api.dart';
import '../providers/public_listing_provider.dart';
import '../widgets/listing_card.dart';
import '../widgets/listing_favorite_button.dart';

class ListingSearchScreen extends StatefulWidget {
  const ListingSearchScreen({
    super.key,
    this.initialPropertyType,
    this.initialQuery,
    this.api,
    this.initialSort = 'recent',
    this.sectionTitle,
  });

  final String? initialPropertyType;
  final String? initialQuery;
  final ListingApi? api;
  final String initialSort;
  final String? sectionTitle;

  @override
  State<ListingSearchScreen> createState() => _ListingSearchScreenState();
}

class _ListingSearchScreenState extends State<ListingSearchScreen> {
  final _formKey = GlobalKey<FormState>();
  final _neighborhood = TextEditingController();
  final _minRent = TextEditingController();
  final _maxRent = TextEditingController();
  final _bedrooms = TextEditingController();
  final _scrollController = ScrollController();
  String? _selectedPropertyType;
  String? _selectedNeighborhood;
  String _currency = 'USD';
  bool _currencyFilterEnabled = false;
  String _bedroomsMode = 'exact';
  String _selectedSort = 'recent';
  bool _searchSubmitted = false;
  String? _ignoreNextSearchChange;
  Timer? _suggestionDebounce;
  int _suggestionRevision = 0;
  List<Map<String, dynamic>> _suggestedListings = [];
  List<Map<String, dynamic>> _suggestedNeighborhoods = [];
  List<Map<String, dynamic>> _suggestedTypes = [];
  List<Map<String, dynamic>> _popularSearches = [];
  bool _loadingSuggestions = false;
  bool _loadingPopularSearches = false;
  int _popularRevision = 0;
  late final ListingApi _listingApi;

  @override
  void initState() {
    super.initState();
    _listingApi = widget.api ?? ListingApi();
    _selectedPropertyType = widget.initialPropertyType;
    _selectedSort = widget.initialSort;
    _currencyFilterEnabled =
        widget.initialSort == 'rent_asc' || widget.initialSort == 'rent_desc';
    _neighborhood.text = widget.initialQuery?.trim() ?? '';
    _searchSubmitted = _neighborhood.text.isNotEmpty;
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final initialQuery = widget.initialQuery?.trim() ?? '';
      if (initialQuery.isNotEmpty) {
        _submitSearch(initialQuery);
      } else {
        _loadPopularSearches();
        _search();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = _currentHistoryScope;
    if (_historyScope != scope) {
      _historyScope = scope;
      context.read<SearchProvider>().loadHistory(userScope: scope);
    }
  }

  @override
  void dispose() {
    _suggestionDebounce?.cancel();
    _neighborhood.dispose();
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
      query: _neighborhood.text.trim(),
      neighborhood: _selectedNeighborhood,
      minRent: double.tryParse(_minRent.text.trim()),
      maxRent: double.tryParse(_maxRent.text.trim()),
      currency: (_currencyFilterEnabled ||
              _minRent.text.trim().isNotEmpty ||
              _maxRent.text.trim().isNotEmpty ||
              _selectedSort == 'rent_asc' ||
              _selectedSort == 'rent_desc')
          ? _currency
          : null,
      bedrooms: int.tryParse(_bedrooms.text.trim()),
      bedroomsMode: _bedroomsMode,
      propertyType: _selectedPropertyType,
      sort: _selectedSort,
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
    _suggestionDebounce?.cancel();
    final normalized = query.trim();
    final revision = ++_suggestionRevision;
    if (normalized.isEmpty) {
      setState(() {
        _suggestedListings = [];
        _suggestedNeighborhoods = [];
        _suggestedTypes = [];
        _loadingSuggestions = false;
      });
      _loadPopularSearches();
      return;
    }
    _popularRevision++;
    setState(() {
      _popularSearches = [];
      _loadingPopularSearches = false;
    });
    if (normalized.length < 2) {
      setState(() {
        _suggestedListings = [];
        _suggestedNeighborhoods = [];
        _suggestedTypes = [];
        _loadingSuggestions = false;
      });
      return;
    }
    _suggestionDebounce = Timer(const Duration(milliseconds: 400), () async {
      if (!mounted) return;
      setState(() => _loadingSuggestions = true);
      try {
        final data = await _listingApi.publicSuggestions(normalized);
        if (!mounted || revision != _suggestionRevision) return;
        setState(() {
          _suggestedListings = (data['listings'] as List? ?? [])
              .whereType<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .toList();
          _suggestedNeighborhoods = (data['neighborhoods'] as List? ?? [])
              .whereType<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .toList();
          _suggestedTypes = (data['property_types'] as List? ?? [])
              .whereType<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .toList();
          _loadingSuggestions = false;
        });
      } catch (_) {
        if (!mounted || revision != _suggestionRevision) return;
        setState(() {
          _suggestedListings = [];
          _suggestedNeighborhoods = [];
          _suggestedTypes = [];
          _loadingSuggestions = false;
        });
      }
    });
  }

  Future<void> _submitSearch(String query, {String? neighborhood}) async {
    final normalized = query.trim();
    if (normalized.isEmpty) return;
    _suggestionDebounce?.cancel();
    _suggestionRevision++;
    _popularRevision++;
    setState(() {
      _popularSearches = [];
      _loadingPopularSearches = false;
    });
    _ignoreNextSearchChange = normalized;
    _neighborhood.value = TextEditingValue(
      text: normalized,
      selection: TextSelection.collapsed(offset: normalized.length),
    );
    setState(() {
      _searchSubmitted = true;
      _selectedNeighborhood = neighborhood;
      if (_selectedSort == 'recent') _selectedSort = 'relevance';
    });
    await context.read<SearchProvider>().commitQuery(normalized);
    await _search();
  }

  Future<void> _loadPopularSearches() async {
    final revision = ++_popularRevision;
    setState(() => _loadingPopularSearches = true);
    try {
      final data = await _listingApi.publicSuggestions('');
      if (!mounted ||
          revision != _popularRevision ||
          _neighborhood.text.trim().isNotEmpty) {
        return;
      }
      setState(() {
        _popularSearches = (data['popular_searches'] as List? ?? [])
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList();
        _loadingPopularSearches = false;
      });
    } catch (_) {
      if (!mounted || revision != _popularRevision) return;
      setState(() {
        _popularSearches = [];
        _loadingPopularSearches = false;
      });
    }
  }

  String get _currentHistoryScope {
    try {
      return context.read<AuthProvider>().user?.id.toString() ?? 'guest';
    } on ProviderNotFoundException {
      return 'guest';
    }
  }

  void _clearSearch() {
    _suggestionDebounce?.cancel();
    _suggestionRevision++;
    setState(() {
      _searchSubmitted = false;
      _selectedNeighborhood = null;
      if (_selectedSort == 'relevance') _selectedSort = 'recent';
      _suggestedListings = [];
      _suggestedNeighborhoods = [];
      _suggestedTypes = [];
    });
    _search();
  }

  void _selectSearchHistory(String query) {
    _ignoreNextSearchChange = query;
    _neighborhood.value = TextEditingValue(
      text: query,
      selection: TextSelection.collapsed(offset: query.length),
    );
    _submitSearch(query);
  }

  Future<void> _applyFilters(BuildContext sheetContext) async {
    if (!_formKey.currentState!.validate()) return;
    final query = _neighborhood.text.trim();
    setState(() => _searchSubmitted = true);
    if (query.isNotEmpty) {
      await context.read<SearchProvider>().commitQuery(query);
    }
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
    await _search();
    if (mounted && sheetContext.mounted) Navigator.of(sheetContext).pop();
  }

  Future<void> _resetFilters({BuildContext? sheetContext}) async {
    _neighborhood.clear();
    _minRent.clear();
    _maxRent.clear();
    _bedrooms.clear();
    setState(() {
      _selectedPropertyType = widget.initialPropertyType;
      _selectedNeighborhood = null;
      _selectedSort = widget.initialSort;
      _currency = 'USD';
      _currencyFilterEnabled =
          widget.initialSort == 'rent_asc' || widget.initialSort == 'rent_desc';
      _bedroomsMode = 'exact';
      _searchSubmitted = false;
    });
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
    await context.read<PublicListingProvider>().search(
      propertyType: _selectedPropertyType,
      sort: _selectedSort,
    );
    if (mounted && sheetContext != null && sheetContext.mounted) {
      Navigator.of(sheetContext).pop();
    }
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
                Row(
                  children: [
                    Expanded(
                      child: AppTextField(
                        controller: _minRent,
                        label: 'Loyer minimum',
                        keyboardType: TextInputType.number,
                        prefixIcon: Icons.payments_outlined,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) return null;
                          final rent = double.tryParse(value.trim());
                          if (rent == null || rent <= 0) return 'Loyer invalide';
                          final maximum = double.tryParse(_maxRent.text.trim());
                          if (maximum != null && rent > maximum) {
                            return 'Dépasse le maximum';
                          }
                          return null;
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
                          if (value == null || value.trim().isEmpty) return null;
                          final rent = double.tryParse(value.trim());
                          if (rent == null || rent <= 0) return 'Loyer invalide';
                          final minimum = double.tryParse(_minRent.text.trim());
                          if (minimum != null && rent < minimum) {
                            return 'Inférieur au minimum';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  controller: _bedrooms,
                  label: 'Nombre de chambres',
                  keyboardType: TextInputType.number,
                  prefixIcon: Icons.bed_outlined,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) return null;
                    final bedrooms = int.tryParse(value.trim());
                    return bedrooms == null || bedrooms < 1 || bedrooms > 30
                        ? 'Nombre invalide'
                        : null;
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<String>(
                  value: _currency,
                  decoration: const InputDecoration(
                    labelText: 'Devise du loyer',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'USD', child: Text('USD – Dollar américain')),
                    DropdownMenuItem(value: 'CDF', child: Text('CDF – Franc congolais')),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        _currency = value;
                        _currencyFilterEnabled = true;
                      });
                    }
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<String>(
                  value: _bedroomsMode,
                  decoration: const InputDecoration(
                    labelText: 'Interprétation des chambres',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'exact', child: Text('Exactement ce nombre')),
                    DropdownMenuItem(value: 'minimum', child: Text('Au moins ce nombre')),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _bedroomsMode = value);
                  },
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: [
                    Expanded(
                      child: AppButton(
                        label: 'Appliquer',
                        icon: Icons.search,
                        onPressed: () => _applyFilters(context),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: AppButton(
                        label: 'Réinitialiser',
                        icon: Icons.clear,
                        isOutlined: true,
                        onPressed: () => _resetFilters(sheetContext: context),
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
    var historyScope = 'guest';
    try {
      historyScope = context.watch<AuthProvider>().user?.id.toString() ?? 'guest';
    } on ProviderNotFoundException {
      // Isolated widget tests and guest-only shells use guest history.
    }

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
                        controller: _neighborhood,
                        autoFocus: false,
                        debounceDuration: Duration.zero,
                        hintText: 'Rechercher un logement, un quartier…',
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
              if (_hasActiveFilterInputs)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.xs,
                    AppSpacing.lg,
                    AppSpacing.xs,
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
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ),
              if (_neighborhood.text.trim().isEmpty)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SearchHistory(
                      userScope: historyScope,
                      onSearchSelected: _selectSearchHistory,
                      onHistoryChanged: () => context
                          .read<SearchProvider>()
                          .loadHistory(userScope: _currentHistoryScope),
                    ),
                    _buildPopularSearches(),
                  ],
                )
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
              if (provider.listings.isNotEmpty &&
                  (_neighborhood.text.trim().isEmpty || _searchSubmitted))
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
                        '${provider.total} logement${provider.total == 1 ? '' : 's'} trouvé${provider.total == 1 ? '' : 's'}',
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const Spacer(),
                      DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _selectedSort,
                          isDense: true,
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 11,
                            color: AppColors.textPrimary,
                          ),
                          items: const [
                            DropdownMenuItem(value: 'relevance', child: Text('Pertinence')),
                            DropdownMenuItem(value: 'recent', child: Text('Plus récents')),
                            DropdownMenuItem(value: 'popular', child: Text('Populaires')),
                            DropdownMenuItem(value: 'rent_asc', child: Text('Loyer croissant')),
                            DropdownMenuItem(value: 'rent_desc', child: Text('Loyer décroissant')),
                            DropdownMenuItem(value: 'bedrooms_desc', child: Text('Plus de chambres')),
                          ],
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() {
                              _selectedSort = value;
                              if (value == 'rent_asc' || value == 'rent_desc') {
                                _currencyFilterEnabled = true;
                              }
                            });
                            _search();
                          },
                        ),
                      ),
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
                child: (_neighborhood.text.trim().isNotEmpty && !_searchSubmitted)
                    ? const SizedBox.shrink()
                    : provider.listings.isEmpty
                    ? AppEmptyState(
                        title: 'Aucun logement trouvé',
                        message: provider.hasActiveFilters
                            ? 'Aucun logement ne correspond à ces critères. Modifiez le quartier ou augmentez votre budget.'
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


  bool get _hasActiveFilterInputs =>
      _neighborhood.text.trim().isNotEmpty ||
      _selectedNeighborhood != null ||
      _minRent.text.trim().isNotEmpty ||
      _maxRent.text.trim().isNotEmpty ||
      _bedrooms.text.trim().isNotEmpty ||
      _currencyFilterEnabled ||
      _selectedPropertyType != null;

  Widget _buildActiveFilterChips() {
    final chips = <Widget>[];

    void refresh() {
      if (_scrollController.hasClients) _scrollController.jumpTo(0);
      _search();
    }

    if (_neighborhood.text.trim().isNotEmpty) {
      chips.add(InputChip(
        label: Text(_selectedNeighborhood == null
            ? 'Recherche : ${_neighborhood.text.trim()}'
            : 'Quartier : ${_selectedNeighborhood!}'),
        onDeleted: () {
          _neighborhood.clear();
          _clearSearch();
        },
      ));
    }
    if (_minRent.text.trim().isNotEmpty) {
      chips.add(InputChip(
        label: Text('Min. ${_minRent.text.trim()} $_currency'),
        onDeleted: () {
          _minRent.clear();
          refresh();
        },
      ));
    }
    if (_maxRent.text.trim().isNotEmpty) {
      chips.add(InputChip(
        label: Text('Max. ${_maxRent.text.trim()} $_currency'),
        onDeleted: () {
          _maxRent.clear();
          refresh();
        },
      ));
    }
    if (_bedrooms.text.trim().isNotEmpty) {
      chips.add(InputChip(
        label: Text(
          '${_bedroomsMode == 'minimum' ? 'Au moins' : 'Exactement'} ${_bedrooms.text.trim()} chambres',
        ),
        onDeleted: () {
          _bedrooms.clear();
          _bedroomsMode = 'exact';
          setState(() {});
          refresh();
        },
      ));
    }
    if (_currencyFilterEnabled) {
      chips.add(InputChip(
        label: Text(_currency),
        onDeleted: () {
          _currencyFilterEnabled = false;
          _minRent.clear();
          _maxRent.clear();
          if (_selectedSort == 'rent_asc' || _selectedSort == 'rent_desc') {
            _selectedSort = 'recent';
          }
          setState(() {});
          refresh();
        },
      ));
    }
    if (_selectedPropertyType != null) {
      chips.add(InputChip(
        label: Text(Listing.propertyTypeName(_selectedPropertyType!)),
        onDeleted: () {
          _selectedPropertyType = null;
          setState(() {});
          refresh();
        },
      ));
    }

    return Wrap(
      spacing: 6,
      runSpacing: 2,
      children: chips,
    );
  }

  Widget _buildPopularSearches() {
    if (_loadingPopularSearches) {
      return const Padding(
        padding: EdgeInsets.all(AppSpacing.md),
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }
    if (_popularSearches.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'RECHERCHES POPULAIRES',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.7,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: _popularSearches.map((item) {
              final query = item['query']?.toString() ?? '';
              final label = item['label']?.toString() ?? query;
              final count = item['count'];
              return ActionChip(
                avatar: const Icon(
                  Icons.trending_up,
                  size: 15,
                  color: AppColors.primary,
                ),
                label: Text(
                  count is num ? '$label · ${count.toInt()}' : label,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11,
                  ),
                ),
                onPressed: query.isEmpty
                    ? null
                    : () => _submitSearch(
                        query,
                        neighborhood: item['type'] == 'neighborhood' ? query : null,
                      ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildListingSuggestions(PublicListingProvider provider) {
    if (_loadingSuggestions) {
      return const Padding(
        padding: EdgeInsets.all(AppSpacing.lg),
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }
    if (_suggestedListings.isEmpty &&
        _suggestedNeighborhoods.isEmpty &&
        _suggestedTypes.isEmpty) {
      return const SizedBox.shrink();
    }

    Widget section(String title, List<Widget> children) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, 4),
          child: Text(title, style: const TextStyle(
            fontFamily: 'Poppins', fontSize: 11, fontWeight: FontWeight.w600,
            letterSpacing: 0.7, color: AppColors.textSecondary,
          )),
        ),
        ...children,
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_suggestedNeighborhoods.isNotEmpty)
          section('QUARTIERS', _suggestedNeighborhoods.map((item) => ListTile(
            dense: true,
            leading: const Icon(Icons.location_on_outlined, color: AppColors.primary),
            title: Text(item['label']?.toString() ?? ''),
            onTap: () => _submitSearch(
              item['label']?.toString() ?? '',
              neighborhood: item['label']?.toString(),
            ),
          )).toList()),
        if (_suggestedTypes.isNotEmpty)
          section('TYPES DE LOGEMENT', _suggestedTypes.map((item) => ListTile(
            dense: true,
            leading: const Icon(Icons.home_work_outlined, color: AppColors.primary),
            title: Text(item['label']?.toString() ?? ''),
            onTap: () {
              final value = item['value']?.toString();
              if (value != null) {
                setState(() => _selectedPropertyType = value);
                if (_neighborhood.text.trim().isEmpty) {
                  setState(() => _searchSubmitted = true);
                  _search();
                } else {
                  _submitSearch(_neighborhood.text);
                }
              }
            },
          )).toList()),
        if (_suggestedListings.isNotEmpty)
          section('LOGEMENTS SUGGÉRÉS', _suggestedListings.map((item) => ListTile(
            dense: true,
            leading: const CircleAvatar(
              backgroundColor: AppColors.primarySoft,
              child: Icon(Icons.home_work_outlined, color: AppColors.primary, size: 19),
            ),
            title: Text(item['title']?.toString() ?? '', maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text(
              '${item['neighborhood'] ?? ''} · ${item['monthly_rent'] ?? ''} ${item['currency'] ?? ''}/mois',
              maxLines: 1, overflow: TextOverflow.ellipsis,
            ),
            trailing: const Icon(Icons.north_west, size: 15),
            onTap: () {
              final id = item['id'];
              if (id is num) {
                Navigator.pushNamed(context, AppRoutes.listingDetail,
                    arguments: {'listingId': id.toInt()});
              }
            },
          )).toList()),
      ],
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
    setState(() {
      _selectedPropertyType = type;
      _searchSubmitted = true;
    });
    if (type != null && _neighborhood.text.trim().isEmpty) {
      await context.read<SearchProvider>().commitQuery(
        Listing.propertyTypeName(type),
      );
    }
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
    await _search();
  }
}
