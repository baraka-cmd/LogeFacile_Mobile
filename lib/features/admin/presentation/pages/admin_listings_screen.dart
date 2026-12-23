import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../routes/app_routes.dart';
import '../../../shared/auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/logefacile_admin.dart';
import '../providers/logefacile_admin_provider.dart';
import '../widgets/admin_scaffold.dart';

class AdminListingsScreen extends StatefulWidget {
  const AdminListingsScreen({super.key});

  @override
  State<AdminListingsScreen> createState() => _AdminListingsScreenState();
}

class _AdminListingsScreenState extends State<AdminListingsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<LogeFacileAdminProvider>().loadListings();
    });
  }

  @override
  Widget build(BuildContext context) {
    return AdminScaffold(
      title: 'Annonces',
      subtitle: 'Consultez et modérez les annonces immobilières',
      currentRoute: AppRoutes.adminListings,
      onNavigate: (route) {
        if (route.isNotEmpty) Navigator.of(context).pushNamed(route);
      },
      child: Consumer<LogeFacileAdminProvider>(
        builder: (context, provider, _) =>
            AdminListingsContent(provider: provider),
      ),
    );
  }
}

class AdminListingsContent extends StatefulWidget {
  const AdminListingsContent({super.key, required this.provider});

  final LogeFacileAdminProvider provider;

  @override
  State<AdminListingsContent> createState() => _AdminListingsContentState();
}

class _AdminListingsContentState extends State<AdminListingsContent> {
  String _search = '';
  final Map<String, String> _filters = {};

  Future<void> _reload(LogeFacileAdminProvider provider) =>
      provider.loadListings(filters: _filters, search: _search);

  void _setFilter(LogeFacileAdminProvider provider, String key, String value) {
    setState(() {
      if (value.isEmpty) {
        _filters.remove(key);
      } else {
        _filters[key] = value;
      }
    });
    _reload(provider);
  }

  Future<void> _chooseDateRange(LogeFacileAdminProvider provider) async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 10),
      lastDate: now,
      initialDateRange: _filters['from'] != null && _filters['to'] != null
          ? DateTimeRange(
              start: DateTime.parse(_filters['from']!),
              end: DateTime.parse(_filters['to']!),
            )
          : null,
    );
    if (picked == null) return;
    setState(() {
      _filters['from'] = _dateKey(picked.start);
      _filters['to'] = _dateKey(picked.end);
    });
    _reload(provider);
  }

  String _dateKey(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

  String _formatDate(String value) {
    final date = DateTime.tryParse(value);
    if (date == null) return value;
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final provider = widget.provider;
    final auth = context.watch<AuthProvider>();
    final canReview =
        auth.isAdmin ||
        auth.user?.permissions.contains('admin.listings.review') == true ||
        auth.user?.permissions.contains('admin.listings.manage') == true;
    final canFlag =
        auth.isAdmin ||
        auth.user?.permissions.contains('admin.listings.flag') == true ||
        auth.user?.permissions.contains('admin.listings.manage') == true;
    final canRemove =
        auth.isAdmin ||
        auth.user?.permissions.contains('admin.listings.remove') == true ||
        auth.user?.permissions.contains('admin.listings.manage') == true;
    final canReinstate =
        auth.isAdmin ||
        auth.user?.permissions.contains('admin.listings.reinstate') == true ||
        auth.user?.permissions.contains('admin.listings.manage') == true;
    return RefreshIndicator(
      onRefresh: () => _reload(provider),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            decoration: InputDecoration(
              hintText: 'Titre, quartier ou propriétaire',
              prefixIcon: const Icon(Icons.search_rounded),
              filled: true,
              fillColor: Theme.of(context).colorScheme.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
              ),
            ),
            onSubmitted: (value) {
              _search = value.trim();
              _reload(provider);
            },
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.tune_rounded,
                      size: 19,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Filtres des annonces',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (_filters.isNotEmpty)
                      TextButton(
                        onPressed: () {
                          setState(_filters.clear);
                          _reload(provider);
                        },
                        child: const Text('Effacer'),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 12,
                  children: [
                    _ListingFilter(
                      label: 'Publication',
                      value: _filters['publication_status'] ?? '',
                      items: const {
                        '': 'Toutes',
                        'draft': 'Brouillons',
                        'published': 'Publiées',
                      },
                      onChanged: (value) =>
                          _setFilter(provider, 'publication_status', value),
                    ),
                    _ListingFilter(
                      label: 'Modération',
                      value: _filters['moderation_status'] ?? '',
                      items: const {
                        '': 'Toutes',
                        'normal': 'À modérer',
                        'pending': 'En attente',
                        'compliant': 'Conformes',
                        'flagged': 'Signalées',
                        'under_review': 'En examen',
                        'removed': 'Retirées',
                        'reinstated': 'Rétablies',
                      },
                      onChanged: (value) =>
                          _setFilter(provider, 'moderation_status', value),
                    ),
                    _ListingFilter(
                      label: 'Disponibilité',
                      value: _filters['availability_status'] ?? '',
                      items: const {
                        '': 'Toutes',
                        'available': 'Disponibles',
                        'rented': 'Louées',
                      },
                      onChanged: (value) =>
                          _setFilter(provider, 'availability_status', value),
                    ),
                    _ListingFilter(
                      label: 'Cycle de vie',
                      value: _filters['lifecycle_status'] ?? '',
                      items: const {
                        '': 'Tous',
                        'active': 'Actives',
                        'archived': 'Archivées',
                      },
                      onChanged: (value) =>
                          _setFilter(provider, 'lifecycle_status', value),
                    ),
                    _ListingFilter(
                      label: 'Signalements',
                      value: _filters['report_status'] ?? '',
                      items: const {
                        '': 'Tous',
                        'open': 'En attente',
                        'in_review': 'En examen',
                        'resolved': 'Résolus',
                        'dismissed': 'Classés',
                      },
                      onChanged: (value) =>
                          _setFilter(provider, 'report_status', value),
                    ),
                    _ListingFilter(
                      label: 'Type de logement',
                      value: _filters['property_type'] ?? '',
                      items: const {
                        '': 'Tous',
                        'apartment': 'Appartement',
                        'house': 'Maison',
                        'studio': 'Studio',
                        'villa': 'Villa',
                      },
                      onChanged: (value) =>
                          _setFilter(provider, 'property_type', value),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _chooseDateRange(provider),
                      icon: const Icon(Icons.date_range_outlined),
                      label: Text(
                        _filters['from'] == null
                            ? 'Période'
                            : MediaQuery.sizeOf(context).width < 380
                            ? 'Période définie'
                            : '${_formatDate(_filters['from']!)} → ${_formatDate(_filters['to']!)}',
                      ),
                    ),
                    if (_filters.containsKey('from'))
                      TextButton(
                        onPressed: () {
                          setState(() {
                            _filters.remove('from');
                            _filters.remove('to');
                          });
                          _reload(provider);
                        },
                        child: const Text('Effacer la période'),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 520;
              final ownerField = TextField(
                decoration: const InputDecoration(
                  labelText: 'Propriétaire',
                  hintText: 'Nom, e-mail ou identifiant',
                  prefixIcon: Icon(Icons.person_search_outlined),
                  isDense: true,
                ),
                onSubmitted: (value) {
                  final owner = value.trim();
                  _setFilter(provider, 'owner_search', owner);
                },
              );
              final neighborhoodField = TextField(
                decoration: const InputDecoration(
                  labelText: 'Quartier',
                  hintText: 'Ex. Himbi',
                  prefixIcon: Icon(Icons.location_on_outlined),
                  isDense: true,
                ),
                onSubmitted: (value) =>
                    _setFilter(provider, 'neighborhood', value.trim()),
              );
              return compact
                  ? Column(
                      children: [
                        ownerField,
                        const SizedBox(height: 10),
                        neighborhoodField,
                      ],
                    )
                  : Row(
                      children: [
                        Expanded(child: ownerField),
                        const SizedBox(width: 10),
                        Expanded(child: neighborhoodField),
                      ],
                    );
            },
          ),
          const SizedBox(height: 12),
          _ListingStatistics(statistics: provider.listingStatistics),
          const SizedBox(height: 12),
          if (provider.loading && provider.listings.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (provider.error != null && provider.listings.isEmpty)
            _ListingsError(
              message: provider.error!,
              onRetry: () => _reload(provider),
            )
          else if (provider.listings.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(
                child: Text('Aucune annonce ne correspond aux critères.'),
              ),
            )
          else
            ...provider.listings.map(
              (listing) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _AdminListingCard(
                  listing: listing,
                  canReview: canReview,
                  canFlag: canFlag,
                  canRemove: canRemove,
                  canReinstate: canReinstate,
                  actionLoading: provider.actionLoading,
                  onOpen: () => Navigator.pushNamed(
                    context,
                    AppRoutes.adminListingDetail,
                    arguments: {'listingId': listing.id},
                  ),
                  onModerate: (action) =>
                      _moderate(context, provider, listing, action),
                ),
              ),
            ),
          if (provider.loading && provider.listings.isNotEmpty)
            const Padding(
              padding: EdgeInsets.all(12),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (provider.listingHasMore)
            OutlinedButton.icon(
              onPressed: () => provider.loadMoreListings(
                filters: {
                  ..._filters,
                  if (_search.isNotEmpty) 'search': _search,
                },
              ),
              icon: const Icon(Icons.expand_more),
              label: Text(
                'Charger plus • ${provider.listingTotal - provider.listings.length} restantes',
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _moderate(
    BuildContext context,
    LogeFacileAdminProvider provider,
    AdminListingSummary listing,
    String action,
  ) async {
    final controller = TextEditingController();
    var reasonCode = action == 'remove'
        ? 'policy_violation'
        : action == 'reinstate'
        ? 'issue_corrected'
        : action == 'start_review'
        ? 'initial_review'
        : action == 'mark_compliant'
        ? 'compliance_review'
        : action == 'flag'
        ? 'flagged_for_review'
        : 'other';
    var removalScope = 'temporary';
    final reason = await showDialog<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(switch (action) {
            'remove' => 'Retirer cette annonce ?',
            'reinstate' => 'Rétablir cette annonce ?',
            'mark_compliant' => 'Déclarer conforme ?',
            'start_review' => 'Mettre en examen ?',
            _ => 'Signaler pour suivi ?',
          }),
          content: SizedBox(
            width: 440,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${listing.title} • ${listing.neighborhood}'),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: reasonCode,
                    decoration: const InputDecoration(
                      labelText: 'Catégorie du motif',
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'policy_violation',
                        child: Text('Non-conformité aux règles'),
                      ),
                      DropdownMenuItem(
                        value: 'initial_review',
                        child: Text('Examen complémentaire'),
                      ),
                      DropdownMenuItem(
                        value: 'compliance_review',
                        child: Text('Contrôle de conformité'),
                      ),
                      DropdownMenuItem(
                        value: 'flagged_for_review',
                        child: Text('À examiner'),
                      ),
                      DropdownMenuItem(
                        value: 'misleading_listing',
                        child: Text('Informations trompeuses'),
                      ),
                      DropdownMenuItem(
                        value: 'photos_mismatch',
                        child: Text('Photos non conformes'),
                      ),
                      DropdownMenuItem(
                        value: 'misleading_price',
                        child: Text('Prix trompeur'),
                      ),
                      DropdownMenuItem(
                        value: 'suspected_fraud',
                        child: Text('Suspicion de fraude'),
                      ),
                      DropdownMenuItem(
                        value: 'duplicate_listing',
                        child: Text('Annonce dupliquée'),
                      ),
                      DropdownMenuItem(
                        value: 'issue_corrected',
                        child: Text('Problème corrigé'),
                      ),
                      DropdownMenuItem(value: 'other', child: Text('Autre')),
                    ],
                    onChanged: (value) =>
                        setDialogState(() => reasonCode = value ?? reasonCode),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: controller,
                    minLines: 2,
                    maxLines: 4,
                    onChanged: (_) => setDialogState(() {}),
                    decoration: const InputDecoration(
                      labelText:
                          'Explication obligatoire (5 caractères minimum)',
                    ),
                  ),
                  if (action == 'remove') ...[
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: removalScope,
                      decoration: const InputDecoration(
                        labelText: 'Portée du retrait',
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'temporary',
                          child: Text(
                            'Temporaire — conserver les visites confirmées',
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'permanent',
                          child: Text(
                            'Définitif — annuler aussi les visites futures confirmées',
                          ),
                        ),
                      ],
                      onChanged: (value) => setDialogState(
                        () => removalScope = value ?? removalScope,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Les visites en attente seront annulées par le service de visites. L’annonce et son historique seront conservés.',
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: controller.text.trim().length < 5
                  ? null
                  : () => Navigator.pop(context, controller.text.trim()),
              child: const Text('Confirmer la décision'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    if (reason != null && reason.length >= 5) {
      final success = await provider.moderateListing(
        listing,
        action,
        reason: reason,
        reasonCode: reasonCode,
        removalScope: removalScope,
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              success
                  ? 'Décision enregistrée.'
                  : (provider.error ?? 'La décision a échoué.'),
            ),
          ),
        );
      }
    } else if (reason != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Le motif doit contenir au moins 5 caractères.'),
        ),
      );
    }
  }
}

class _ListingsError extends StatelessWidget {
  const _ListingsError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(message, textAlign: TextAlign.center),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh),
          label: const Text('Réessayer'),
        ),
      ],
    );
  }
}

class _AdminListingCard extends StatelessWidget {
  const _AdminListingCard({
    required this.listing,
    required this.canReview,
    required this.canFlag,
    required this.canRemove,
    required this.canReinstate,
    required this.actionLoading,
    required this.onOpen,
    required this.onModerate,
  });

  final AdminListingSummary listing;
  final bool canReview;
  final bool canFlag;
  final bool canRemove;
  final bool canReinstate;
  final bool actionLoading;
  final VoidCallback onOpen;
  final ValueChanged<String> onModerate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final canModerate = canReview || canFlag || canRemove || canReinstate;
    final location = [
      listing.neighborhood,
      listing.city,
    ].where((part) => part.trim().isNotEmpty).join(' • ');

    return Card(
      clipBehavior: Clip.antiAlias,
      margin: EdgeInsets.zero,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: InkWell(
        onTap: onOpen,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 184,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (listing.photoUrl != null &&
                      listing.photoUrl!.trim().isNotEmpty)
                    Image.network(
                      listing.photoUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                          _ListingPhotoPlaceholder(colors: colors),
                    )
                  else
                    _ListingPhotoPlaceholder(colors: colors),
                  Positioned(
                    left: 12,
                    top: 12,
                    child: _ListingStatusBadge(
                      label: _publicationLabel(listing.status),
                      color: listing.status == 'published'
                          ? const Color(0xFF167D54)
                          : const Color(0xFF946200),
                    ),
                  ),
                  if (canModerate)
                    Positioned(
                      right: 4,
                      top: 4,
                      child: Material(
                        color: colors.surface.withValues(alpha: .94),
                        shape: const CircleBorder(),
                        child: PopupMenuButton<String>(
                          tooltip: 'Actions de modération',
                          enabled: !actionLoading,
                          onSelected: onModerate,
                          itemBuilder: (context) => [
                            if (listing.moderationStatus == 'removed' &&
                                canReinstate)
                              const PopupMenuItem(
                                value: 'reinstate',
                                child: Text('Rétablir'),
                              )
                            else ...[
                              if (canReview) ...[
                                const PopupMenuItem(
                                  value: 'start_review',
                                  child: Text('Mettre en examen'),
                                ),
                                const PopupMenuItem(
                                  value: 'mark_compliant',
                                  child: Text('Déclarer conforme'),
                                ),
                              ],
                              if (canFlag)
                                const PopupMenuItem(
                                  value: 'flag',
                                  child: Text('Signaler pour suivi'),
                                ),
                              if (canRemove)
                                const PopupMenuItem(
                                  value: 'remove',
                                  child: Text('Retirer'),
                                ),
                            ],
                          ],
                          icon: const Icon(Icons.more_horiz_rounded),
                        ),
                      ),
                    ),
                  if (listing.openReportsCount > 0)
                    Positioned(
                      right: 12,
                      bottom: 12,
                      child: _ListingStatusBadge(
                        label:
                            '${listing.openReportsCount} signalement${listing.openReportsCount == 1 ? '' : 's'}',
                        color: colors.error,
                        icon: Icons.flag_outlined,
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 15, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          listing.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            height: 1.25,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        listing.monthlyRent > 0
                            ? '${listing.monthlyRent.toStringAsFixed(0)} ${listing.currency}'
                            : 'Loyer à compléter',
                        textAlign: TextAlign.end,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: colors.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  if (location.isNotEmpty)
                    Row(
                      children: [
                        Icon(
                          Icons.location_on_outlined,
                          size: 16,
                          color: colors.onSurfaceVariant,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            location,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 7,
                    runSpacing: 7,
                    children: [
                      _ListingStatusBadge(
                        label: _moderationLabel(listing.moderationStatus),
                        color: _moderationColor(listing.moderationStatus),
                        icon: Icons.verified_user_outlined,
                      ),
                      _ListingStatusBadge(
                        label: listing.availabilityStatus == 'rented'
                            ? 'Louée'
                            : 'Disponible',
                        color: listing.availabilityStatus == 'rented'
                            ? const Color(0xFF596579)
                            : const Color(0xFF167D54),
                        icon: listing.availabilityStatus == 'rented'
                            ? Icons.key_off_outlined
                            : Icons.key_outlined,
                      ),
                      _ListingStatusBadge(
                        label: listing.lifecycleStatus == 'archived'
                            ? 'Archivée'
                            : 'Active',
                        color: listing.lifecycleStatus == 'archived'
                            ? const Color(0xFF596579)
                            : colors.primary,
                        icon: Icons.inventory_2_outlined,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Divider(height: 1, color: colors.outlineVariant),
                  const SizedBox(height: 11),
                  Row(
                    children: [
                      Icon(
                        Icons.person_outline_rounded,
                        size: 17,
                        color: colors.onSurfaceVariant,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          listing.ownerName ?? 'Propriétaire non renseigné',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ),
                      Icon(
                        Icons.arrow_forward_rounded,
                        size: 18,
                        color: colors.primary,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 12,
                    runSpacing: 6,
                    children: [
                      if (listing.bedrooms > 0)
                        _ListingMetaItem(
                          icon: Icons.bed_outlined,
                          label: '${listing.bedrooms} chambres',
                        ),
                      _ListingMetaItem(
                        icon: Icons.visibility_outlined,
                        label: '${listing.visitsTotal} visites',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _publicationLabel(String value) => switch (value) {
    'published' => 'Publiée',
    'draft' => 'Brouillon',
    _ => value,
  };

  String _moderationLabel(String value) => switch (value) {
    'normal' => 'À modérer',
    'pending' => 'En attente',
    'compliant' => 'Conforme',
    'flagged' => 'Signalée',
    'under_review' => 'En examen',
    'removed' => 'Retirée',
    'reinstated' => 'Rétablie',
    _ => value,
  };

  Color _moderationColor(String value) => switch (value) {
    'compliant' || 'reinstated' => const Color(0xFF167D54),
    'flagged' || 'removed' => const Color(0xFFB42318),
    'under_review' || 'pending' => const Color(0xFF946200),
    _ => const Color(0xFF596579),
  };
}

class _ListingPhotoPlaceholder extends StatelessWidget {
  const _ListingPhotoPlaceholder({required this.colors});

  final ColorScheme colors;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: colors.surfaceContainerHigh,
    child: Center(
      child: Icon(
        Icons.home_work_outlined,
        size: 52,
        color: colors.onSurfaceVariant,
      ),
    ),
  );
}

class _ListingStatusBadge extends StatelessWidget {
  const _ListingStatusBadge({
    required this.label,
    required this.color,
    this.icon,
  });

  final String label;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface.withValues(alpha: .95),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: color.withValues(alpha: .18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _ListingMetaItem extends StatelessWidget {
  const _ListingMetaItem({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: colors.onSurfaceVariant),
        const SizedBox(width: 4),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _ListingFilter extends StatelessWidget {
  const _ListingFilter({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final String label;
  final String value;
  final Map<String, String> items;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final screenWidth = MediaQuery.sizeOf(context).width;
    return SizedBox(
      width: screenWidth < 380
          ? 120
          : screenWidth < 500
          ? 140
          : 170,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 2, bottom: 6),
            child: Row(
              children: [
                Icon(_iconFor(label), size: 15, color: colors.onSurfaceVariant),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          DropdownButtonFormField<String>(
            initialValue: value,
            isExpanded: true,
            decoration: InputDecoration(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 10,
              ),
              isDense: true,
              filled: true,
              fillColor: colors.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: BorderSide(color: colors.outlineVariant),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: BorderSide(color: colors.outlineVariant),
              ),
            ),
            items: [
              for (final entry in items.entries)
                DropdownMenuItem(
                  value: entry.key,
                  child: Text(
                    entry.value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (next) => onChanged(next ?? ''),
          ),
        ],
      ),
    );
  }

  IconData _iconFor(String label) => switch (label) {
    'Publication' => Icons.publish_outlined,
    'Modération' => Icons.verified_user_outlined,
    'Disponibilité' => Icons.key_outlined,
    'Cycle de vie' => Icons.inventory_2_outlined,
    'Signalements' => Icons.flag_outlined,
    _ => Icons.home_work_outlined,
  };
}

class _ListingStatistics extends StatelessWidget {
  const _ListingStatistics({required this.statistics});

  final Map<String, int> statistics;

  @override
  Widget build(BuildContext context) {
    const labels = <String, String>{
      'total': 'Total',
      'published': 'Publiées',
      'pending': 'En attente',
      'open_reports': 'Signalements ouverts',
      'removed': 'Retirées',
    };
    const icons = <String, IconData>{
      'total': Icons.home_work_outlined,
      'published': Icons.publish_outlined,
      'pending': Icons.pending_actions_outlined,
      'open_reports': Icons.flag_outlined,
      'removed': Icons.remove_circle_outline,
    };
    const colors = <String, Color>{
      'total': Color(0xFF2456A6),
      'published': Color(0xFF167D54),
      'pending': Color(0xFF946200),
      'open_reports': Color(0xFFB42318),
      'removed': Color(0xFF596579),
    };
    return LayoutBuilder(
      builder: (context, constraints) {
        const spacing = 9.0;
        final columns = constraints.maxWidth < 520 ? 2 : 5;
        final width =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;
        final scheme = Theme.of(context).colorScheme;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final entry in labels.entries)
              SizedBox(
                width: width,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 58),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.surface,
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: scheme.outlineVariant),
                  ),
                  child: Row(
                    children: [
                      Icon(icons[entry.key], size: 17, color: colors[entry.key]),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              entry.value,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                    fontWeight: FontWeight.w500,
                                  ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${statistics[entry.key] ?? 0}',
                              style: Theme.of(context).textTheme.titleSmall
                                  ?.copyWith(
                                    color: colors[entry.key],
                                    fontWeight: FontWeight.w800,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
