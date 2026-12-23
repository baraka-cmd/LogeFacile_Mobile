// ignore_for_file: deprecated_member_use

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../../../core/widgets/app_state_widgets.dart';
import '../../../../../core/widgets/app_status_badge.dart';
import '../../../../../routes/app_routes.dart';
import '../../../../../shared/widgets/navigation/logefacile_drawer.dart';
import '../../../../../shared/widgets/navigation/logefacile_bottom_navigation.dart';
import '../../../../../shared/widgets/navigation/logefacile_app_bar.dart';
import '../../../../shared/listings/domain/entities/listing.dart';
import '../providers/listing_provider.dart';
import 'package:logefacile/features/locataire/listings/presentation/pages/listing_detail_screen.dart';

class MyListingsScreen extends StatefulWidget {
  final String? availabilityStatus;
  final String? initialFilter;

  const MyListingsScreen({
    super.key,
    this.availabilityStatus,
    this.initialFilter,
  });

  @override
  State<MyListingsScreen> createState() => _MyListingsScreenState();
}

class _MyListingsScreenState extends State<MyListingsScreen> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  Timer? _searchDebounce;
  String _filter = 'all';
  String _sort = 'recent';
  String? _propertyType;
  String? _currency;
  DateTimeRange? _createdRange;

  static const _filters = [
    ('all', 'Toutes'),
    ('available', 'Disponibles'),
    ('draft', 'Brouillons'),
    ('rented', 'Loués'),
    ('flagged', 'À vérifier'),
    ('archived', 'Archivées'),
  ];

  @override
  void initState() {
    super.initState();
    if (widget.availabilityStatus == 'available' ||
        widget.availabilityStatus == 'rented') {
      _filter = widget.availabilityStatus!;
    } else if (_filters.any((filter) => filter.$1 == widget.initialFilter)) {
      _filter = widget.initialFilter!;
    }
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.extentAfter < 360) {
      context.read<ListingProvider>().loadMore();
    }
  }

  Future<void> _load() => context.read<ListingProvider>().load(
    filter: _filter,
    search: _searchController.text,
    propertyType: _propertyType,
    currency: _currency,
    createdFrom: _createdRange == null ? null : _dateKey(_createdRange!.start),
    createdTo: _createdRange == null ? null : _dateKey(_createdRange!.end),
    sort: _sort,
  );

  String _dateKey(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

  Future<void> _selectCreatedRange() async {
    final now = DateTime.now();
    final selected = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 1, 12, 31),
      initialDateRange: _createdRange,
      helpText: 'Période de création des annonces',
      saveText: 'Appliquer',
    );
    if (!mounted || selected == null) return;
    setState(() => _createdRange = selected);
    await _load();
  }

  Future<void> _resetFilters() async {
    setState(() {
      _filter = 'all';
      _propertyType = null;
      _currency = null;
      _createdRange = null;
      _sort = 'recent';
      _searchController.clear();
    });
    await _load();
  }

  void _onSearchChanged(String _) {
    setState(() {});
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), _load);
  }

  Future<void> _openForm([Listing? listing]) async {
    await Navigator.pushNamed(
      context,
      AppRoutes.listingForm,
      arguments: listing == null ? null : {'listing': listing},
    );
    if (mounted) await _load();
  }

  Future<void> _showActionMessage(
    String message, {
    bool isError = false,
  }) async {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? AppColors.error : null,
        ),
      );
  }

  Future<void> _confirmArchive(Listing listing) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Archiver cette annonce ?'),
        content: Text(
          '« ${listing.title} » sera retirée de votre liste active. '
          'Ses visites, favoris et avis seront conservés.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text('Archiver'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final provider = context.read<ListingProvider>();
    final archived = await provider.delete(listing.id);
    await _showActionMessage(
      archived ? 'Annonce archivée.' : provider.error ?? 'Action impossible.',
      isError: !archived,
    );
    if (archived) await _load();
  }

  Future<void> _restore(Listing listing) async {
    final provider = context.read<ListingProvider>();
    final restored = await provider.restore(listing.id);
    await _showActionMessage(
      restored ? 'Annonce restaurée.' : provider.error ?? 'Action impossible.',
      isError: !restored,
    );
    if (restored) await _load();
  }

  Future<void> _changeAvailability(Listing listing) async {
    final next = listing.isAvailable ? 'rented' : 'available';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          next == 'rented'
              ? 'Marquer ce logement comme loué ?'
              : 'Remettre ce logement en disponibilité ?',
        ),
        content: Text(
          next == 'rented'
              ? 'Il ne sera plus proposé aux locataires. Les demandes en attente et les visites confirmées à venir seront annulées, et les locataires concernés seront prévenus.'
              : 'Le logement redeviendra disponible pour les locataires.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text('Confirmer'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final provider = context.read<ListingProvider>();
    final changed = await provider.updateAvailability(listing.id, next);
    await _showActionMessage(
      changed
          ? 'Disponibilité mise à jour.'
          : provider.error ?? 'Action impossible.',
      isError: !changed,
    );
    if (changed) await _load();
  }

  Future<void> _togglePublication(
    Listing listing, {
    required bool publish,
  }) async {
    final provider = context.read<ListingProvider>();
    final changed = publish
        ? await provider.publish(listing.id)
        : await provider.unpublish(listing.id);
    await _showActionMessage(
      changed
          ? (publish ? 'Annonce publiée.' : 'Annonce remise en brouillon.')
          : provider.error ?? 'Action impossible.',
      isError: !changed,
    );
    if (changed) await _load();
  }

  void _preview(Listing listing) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            ListingDetailScreen(listingId: listing.id, ownerPreview: true),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const LogeFacileDrawer(),
      bottomNavigationBar: const LogeFacileBottomNavigation(),
      appBar: LogeFacileAppBar(
        title: widget.availabilityStatus == 'rented'
            ? 'Logements loués'
            : widget.availabilityStatus == 'available'
            ? 'Logements disponibles'
            : 'Mes annonces',
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: Icon(Icons.add),
        label: Text('Ajouter un logement'),
      ),
      body: Column(
        children: [
          _buildControls(),
          _buildPortfolioSummary(),
          Expanded(
            child: Consumer<ListingProvider>(
              builder: (context, provider, _) {
                if (provider.loading && provider.listings.isEmpty) {
                  return const AppLoadingState(
                    message: 'Chargement de vos annonces…',
                  );
                }
                if (provider.error != null && provider.listings.isEmpty) {
                  return AppErrorState(
                    message: provider.error!,
                    onRetry: _load,
                  );
                }
                if (provider.listings.isEmpty) {
                  return AppEmptyState(
                    title: _searchController.text.isEmpty
                        ? 'Aucune annonce'
                        : 'Aucun résultat',
                    message: _searchController.text.isEmpty
                        ? 'Publiez votre premier logement pour commencer à recevoir des demandes de visite.'
                        : 'Essayez un autre titre ou quartier.',
                    actionLabel: _searchController.text.isEmpty
                        ? 'Ajouter un logement'
                        : null,
                    onAction: _searchController.text.isEmpty
                        ? () => _openForm()
                        : null,
                  );
                }
                return RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.separated(
                    key: const ValueKey('owner-listings-list'),
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 112),
                    itemCount:
                        provider.listings.length +
                        (provider.loadingMore || provider.hasMore ? 1 : 0),
                    separatorBuilder: (_, _) => const SizedBox(height: 14),
                    itemBuilder: (context, index) {
                      if (index >= provider.listings.length) {
                        if (provider.loadingMore) {
                          return Padding(
                            padding: EdgeInsets.all(18),
                            child: Center(child: CircularProgressIndicator()),
                          );
                        }
                        return Column(
                          children: [
                            if (provider.error != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(
                                  'Impossible de charger la suite : ${provider.error}',
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(color: AppColors.error),
                                ),
                              ),
                            TextButton(
                              onPressed: provider.loadMore,
                              child: Text(
                                provider.error == null
                                    ? 'Charger plus d’annonces'
                                    : 'Réessayer',
                              ),
                            ),
                          ],
                        );
                      }
                      final listing = provider.listings[index];
                      return _OwnerListingCard(
                        listing: listing,
                        onTap: () => _preview(listing),
                        onEdit: () => _openForm(listing),
                        onPreview: () => _preview(listing),
                        onArchive: () => _confirmArchive(listing),
                        onAvailability: () => _changeAvailability(listing),
                        onPublish: () =>
                            _togglePublication(listing, publish: true),
                        onUnpublish: () =>
                            _togglePublication(listing, publish: false),
                        onRestore: () => _restore(listing),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPortfolioSummary() {
    return Consumer<ListingProvider>(
      builder: (context, provider, _) {
        if (provider.loading || provider.listings.isEmpty) {
          return const SizedBox.shrink();
        }

        final metrics = [
          (
            'Portefeuille',
            provider.summary['total'] ?? provider.total,
            Icons.home_work_outlined,
          ),
          (
            'Disponibles',
            provider.summary['published_available'] ?? 0,
            Icons.check_circle_outline,
          ),
          (
            'Brouillons',
            provider.summary['drafts'] ?? 0,
            Icons.edit_note_outlined,
          ),
          ('Loués', provider.summary['rented'] ?? 0, Icons.key_outlined),
          ('À vérifier', provider.summary['flagged'] ?? 0, Icons.flag_outlined),
        ];

        return SizedBox(
          height: 82,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
            scrollDirection: Axis.horizontal,
            itemCount: metrics.length,
            separatorBuilder: (_, _) => const SizedBox(width: 9),
            itemBuilder: (context, index) {
              final (label, value, icon) = metrics[index];
              return Container(
                width: 132,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: AppColors.borderColor),
                ),
                child: Row(
                  children: [
                    Icon(
                      icon,
                      color: Theme.of(context).colorScheme.onPrimaryContainer,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$value',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildControls() {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final fieldDecoration = InputDecoration(
      isDense: true,
      filled: true,
      fillColor: colors.surfaceContainerHigh,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: BorderSide(color: colors.outlineVariant),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: BorderSide(color: colors.outlineVariant),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: BorderSide(color: colors.primary, width: 1.4),
      ),
    );

    Widget fieldLabel(IconData icon, String label) => Padding(
      padding: const EdgeInsets.only(left: 2),
      child: Row(
        children: [
          Icon(icon, size: 15, color: colors.onSurfaceVariant),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelMedium?.copyWith(
                color: colors.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: colors.outlineVariant),
          boxShadow: [
            BoxShadow(
              color: colors.shadow.withValues(alpha: .045),
              blurRadius: 16,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 15, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: colors.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.home_work_outlined,
                      color: colors.onPrimaryContainer,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Votre parc immobilier',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Retrouvez et suivez chacune de vos annonces.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _searchController,
                onChanged: _onSearchChanged,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Rechercher une annonce…',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _searchController.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Effacer',
                          onPressed: () {
                            _searchDebounce?.cancel();
                            _searchController.clear();
                            setState(() {});
                            _load();
                          },
                          icon: const Icon(Icons.close),
                        ),
                  filled: true,
                  fillColor: colors.surfaceContainerHigh,
                  contentPadding: const EdgeInsets.symmetric(vertical: 15),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15),
                    borderSide: BorderSide(color: colors.outlineVariant),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15),
                    borderSide: BorderSide(color: colors.outlineVariant),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15),
                    borderSide: BorderSide(color: colors.primary, width: 1.4),
                  ),
                ),
              ),
              const SizedBox(height: 15),
              SizedBox(
                height: 42,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _filters.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final (value, label) = _filters[index];
                    final selected = _filter == value;
                    return ChoiceChip(
                      label: Text(label),
                      selected: selected,
                      showCheckmark: false,
                      selectedColor: colors.primary,
                      backgroundColor: colors.surfaceContainerLow,
                      side: BorderSide(
                        color: selected
                            ? colors.primary
                            : colors.outlineVariant,
                      ),
                      labelStyle: TextStyle(
                        color: selected
                            ? colors.onPrimary
                            : colors.onSurfaceVariant,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      onSelected: (_) {
                        setState(() => _filter = value);
                        _load();
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: 15),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        fieldLabel(
                          Icons.apartment_outlined,
                          'Type de logement',
                        ),
                        const SizedBox(height: 7),
                        DropdownButtonFormField<String?>(
                          initialValue: _propertyType,
                          isExpanded: true,
                          decoration: fieldDecoration,
                          items: [
                            const DropdownMenuItem<String?>(
                              child: Text(
                                'Tous les types',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            ...Listing.propertyTypes.map(
                              (type) => DropdownMenuItem<String?>(
                                value: type,
                                child: Text(
                                  Listing.propertyTypeName(type),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ],
                          onChanged: (value) {
                            setState(() => _propertyType = value);
                            _load();
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        fieldLabel(Icons.swap_vert_rounded, 'Trier par'),
                        const SizedBox(height: 7),
                        DropdownButtonFormField<String>(
                          initialValue: _sort,
                          isExpanded: true,
                          decoration: fieldDecoration,
                          items: [
                            const DropdownMenuItem(
                              value: 'recent',
                              child: Text('Plus récentes'),
                            ),
                            const DropdownMenuItem(
                              value: 'oldest',
                              child: Text('Plus anciennes'),
                            ),
                            DropdownMenuItem(
                              value: 'rent_asc',
                              enabled: _currency != null,
                              child: const Text('Loyer croissant'),
                            ),
                            DropdownMenuItem(
                              value: 'rent_desc',
                              enabled: _currency != null,
                              child: const Text('Loyer décroissant'),
                            ),
                            const DropdownMenuItem(
                              value: 'favorites',
                              child: Text('Plus de favoris'),
                            ),
                            const DropdownMenuItem(
                              value: 'visits',
                              child: Text('Plus de visites'),
                            ),
                          ],
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() => _sort = value);
                            _load();
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        fieldLabel(Icons.payments_outlined, 'Devise du loyer'),
                        const SizedBox(height: 7),
                        DropdownButtonFormField<String?>(
                          initialValue: _currency,
                          isExpanded: true,
                          decoration: fieldDecoration,
                          items: const [
                            DropdownMenuItem<String?>(
                              child: Text('Toutes les devises'),
                            ),
                            DropdownMenuItem<String?>(
                              value: 'USD',
                              child: Text('USD'),
                            ),
                            DropdownMenuItem<String?>(
                              value: 'CDF',
                              child: Text('CDF'),
                            ),
                          ],
                          onChanged: (value) {
                            setState(() {
                              _currency = value;
                              if (value == null &&
                                  (_sort == 'rent_asc' ||
                                      _sort == 'rent_desc')) {
                                _sort = 'recent';
                              }
                            });
                            _load();
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  IconButton.outlined(
                    tooltip: _createdRange == null
                        ? 'Filtrer par période'
                        : 'Période sélectionnée',
                    onPressed: _selectCreatedRange,
                    style: IconButton.styleFrom(
                      foregroundColor: _createdRange == null
                          ? colors.onSurfaceVariant
                          : colors.onPrimaryContainer,
                      backgroundColor: _createdRange == null
                          ? colors.surfaceContainerHigh
                          : colors.primaryContainer,
                      side: BorderSide(
                        color: _createdRange == null
                            ? colors.outlineVariant
                            : colors.primary,
                      ),
                      fixedSize: const Size(46, 46),
                    ),
                    icon: const Icon(Icons.calendar_month_outlined),
                  ),
                  const SizedBox(width: 4),
                  IconButton.outlined(
                    tooltip: 'Réinitialiser les filtres',
                    onPressed: _resetFilters,
                    style: IconButton.styleFrom(
                      foregroundColor: colors.onSurfaceVariant,
                      backgroundColor: colors.surfaceContainerHigh,
                      side: BorderSide(color: colors.outlineVariant),
                      fixedSize: const Size(46, 46),
                    ),
                    icon: const Icon(Icons.filter_alt_off_outlined),
                  ),
                ],
              ),
              const SizedBox(height: 11),
              Consumer<ListingProvider>(
                builder: (context, provider, _) => Align(
                  alignment: Alignment.centerLeft,
                  child: Row(
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        size: 15,
                        color: colors.onSurfaceVariant,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          '${provider.total} annonce${provider.total == 1 ? '' : 's'} au total · '
                          '${provider.listings.length} affichée${provider.listings.length == 1 ? '' : 's'}'
                          '${provider.hasMore ? ' · faites défiler pour en voir plus' : ''}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OwnerListingCard extends StatelessWidget {
  const _OwnerListingCard({
    required this.listing,
    required this.onTap,
    required this.onEdit,
    required this.onPreview,
    required this.onArchive,
    required this.onAvailability,
    required this.onPublish,
    required this.onUnpublish,
    required this.onRestore,
  });

  final Listing listing;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onPreview;
  final VoidCallback onArchive;
  final VoidCallback onAvailability;
  final VoidCallback onPublish;
  final VoidCallback onUnpublish;
  final VoidCallback onRestore;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      margin: EdgeInsets.zero,
      color: theme.colorScheme.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: AppColors.borderColor),
      ),
      child: InkWell(
        onTap:
            listing.isArchived ||
                !listing.isPublished ||
                listing.moderationStatus != 'normal'
            ? null
            : onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _cover(context),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 15, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          listing.title.isEmpty
                              ? 'Annonce sans titre'
                              : listing.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            height: 1.25,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  Row(
                    children: [
                      Icon(
                        Icons.location_on_outlined,
                        size: 16,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          '${listing.neighborhood.isEmpty ? 'Localisation à compléter' : listing.neighborhood} · ${listing.propertyTypeLabel}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      Text(
                        listing.bedrooms == null
                            ? 'À compléter'
                            : '${listing.bedrooms} ch.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              listing.monthlyRent > 0
                                  ? '${listing.monthlyRent.toStringAsFixed(0)} ${listing.currency}'
                                  : 'Loyer à compléter',
                              style: theme.textTheme.titleLarge?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onPrimaryContainer,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              'par mois',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (listing.moderationStatus == 'flagged')
                        const Tooltip(
                          message: 'Cette annonce nécessite une vérification.',
                          child: Icon(
                            Icons.info_outline_rounded,
                            color: AppColors.warning,
                            size: 21,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _PublicationPill(listing: listing),
                      if (listing.isPublished)
                        AppStatusBadge(
                          availabilityStatus: listing.availabilityStatus,
                        ),
                    ],
                  ),
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 13),
                    child: Divider(height: 1),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: _Stat(
                          icon: Icons.favorite_border_rounded,
                          label: 'Favoris',
                          value: listing.favoritesCount,
                        ),
                      ),
                      Expanded(
                        child: _Stat(
                          icon: Icons.event_available_outlined,
                          label: 'Demandes',
                          value: listing.visitRequestsCount,
                        ),
                      ),
                      Expanded(
                        child: _Stat(
                          icon: Icons.event_available_outlined,
                          label: 'Confirmées',
                          value: listing.confirmedVisitsCount,
                        ),
                      ),
                    ],
                  ),
                  if (listing.moderationReason?.isNotEmpty == true)
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(top: 12),
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        color: AppColors.warningLight,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        listing.moderationReason!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.warningDark,
                        ),
                      ),
                    ),
                  if (!listing.isArchived) ...[
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        if (listing.isPublished &&
                            listing.moderationStatus == 'normal')
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: onPreview,
                              icon: Icon(Icons.visibility_outlined, size: 18),
                              label: Text('Aperçu'),
                            ),
                          ),
                        if (listing.isPublished &&
                            listing.moderationStatus == 'normal')
                          const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: onEdit,
                            icon: Icon(Icons.tune_rounded, size: 18),
                            label: Text('Gérer l’annonce'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _actionsMenu() => PopupMenuButton<String>(
    tooltip: 'Actions de l’annonce',
    padding: EdgeInsets.zero,
    icon: Icon(Icons.more_horiz_rounded),
    onSelected: (action) {
      switch (action) {
        case 'restore':
          onRestore();
        case 'preview':
          onPreview();
        case 'edit':
          onEdit();
        case 'publish':
          onPublish();
        case 'unpublish':
          onUnpublish();
        case 'availability':
          onAvailability();
        case 'archive':
          onArchive();
      }
    },
    itemBuilder: (_) => [
      if (listing.isArchived)
        const PopupMenuItem(
          value: 'restore',
          child: ListTile(
            dense: true,
            leading: Icon(Icons.unarchive_outlined),
            title: Text('Restaurer'),
          ),
        ),
      if (!listing.isArchived &&
          listing.isPublished &&
          listing.moderationStatus == 'normal')
        const PopupMenuItem(
          value: 'preview',
          child: ListTile(
            dense: true,
            leading: Icon(Icons.visibility_outlined),
            title: Text('Prévisualiser'),
          ),
        ),
      if (!listing.isArchived)
        const PopupMenuItem(
          value: 'edit',
          child: ListTile(
            dense: true,
            leading: Icon(Icons.edit_outlined),
            title: Text('Modifier'),
          ),
        ),
      if (!listing.isArchived &&
          listing.isDraft &&
          listing.moderationStatus == 'normal')
        const PopupMenuItem(
          value: 'publish',
          child: ListTile(
            dense: true,
            leading: Icon(Icons.publish_outlined),
            title: Text('Publier'),
          ),
        ),
      if (!listing.isArchived &&
          listing.isPublished &&
          listing.moderationStatus == 'normal')
        const PopupMenuItem(
          value: 'unpublish',
          child: ListTile(
            dense: true,
            leading: Icon(Icons.edit_note_outlined),
            title: Text('Remettre en brouillon'),
          ),
        ),
      if (!listing.isArchived && listing.isPublished)
        PopupMenuItem(
          value: 'availability',
          child: ListTile(
            dense: true,
            leading: Icon(
              listing.isAvailable
                  ? Icons.key_outlined
                  : Icons.home_work_outlined,
            ),
            title: Text(
              listing.isAvailable
                  ? 'Marquer comme loué'
                  : 'Remettre disponible',
            ),
          ),
        ),
      if (!listing.isArchived)
        const PopupMenuItem(
          value: 'archive',
          child: ListTile(
            dense: true,
            leading: Icon(Icons.archive_outlined),
            title: Text('Archiver'),
          ),
        ),
    ],
  );

  Widget _cover(BuildContext context) {
    return SizedBox(
      height: 190,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (listing.photoUrl == null)
            _coverPlaceholder(context)
          else
            Image.network(
              listing.photoUrl!,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => _coverPlaceholder(context),
            ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x35000000),
                  Colors.transparent,
                  Color(0x44000000),
                ],
                stops: [0, .45, 1],
              ),
            ),
          ),
          Positioned(
            left: 12,
            top: 12,
            child: _PublicationPill(listing: listing),
          ),
          Positioned(
            right: 6,
            top: 5,
            child: Material(
              color: Colors.white.withValues(alpha: .95),
              shape: const CircleBorder(),
              child: _actionsMenu(),
            ),
          ),
          Positioned(
            left: 12,
            bottom: 12,
            child: Row(
              children: [
                _coverTag(
                  Icons.bed_outlined,
                  listing.bedrooms == null
                      ? 'Chambres à compléter'
                      : '${listing.bedrooms} chambre${listing.bedrooms == 1 ? '' : 's'}',
                ),
                const SizedBox(width: 7),
                _coverTag(Icons.home_work_outlined, listing.propertyTypeLabel),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _coverPlaceholder(BuildContext context) => ColoredBox(
    color: Theme.of(context).colorScheme.primaryContainer,
    child: Center(
      child: Icon(
        Icons.home_work_outlined,
        color: Theme.of(context).colorScheme.onPrimaryContainer,
        size: 54,
      ),
    ),
  );

  Widget _coverTag(IconData icon, String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: Colors.black.withValues(alpha: .55),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: Colors.white),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}

class _PublicationPill extends StatelessWidget {
  const _PublicationPill({required this.listing});

  final Listing listing;

  @override
  Widget build(BuildContext context) {
    final (label, color) = listing.isArchived
        ? ('Archivée', AppColors.textSecondary)
        : switch (listing.moderationStatus) {
            'flagged' => ('À vérifier', AppColors.warningDark),
            'removed' => ('Retirée par modération', AppColors.error),
            _ =>
              listing.isPublished
                  ? ('Publiée', AppColors.successDark)
                  : ('Brouillon', AppColors.textSecondary),
          };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: AppColors.primary),
            const SizedBox(width: 5),
            Text(
              '$value',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
