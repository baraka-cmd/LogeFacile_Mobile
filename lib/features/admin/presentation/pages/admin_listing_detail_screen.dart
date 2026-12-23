import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../routes/app_routes.dart';
import '../../domain/entities/logefacile_admin.dart';
import '../../reviews/data/models/admin_listing_review_model.dart';
import '../../reviews/presentation/providers/admin_listing_review_provider.dart';
import '../providers/logefacile_admin_provider.dart';
import '../../../shared/auth/presentation/providers/auth_provider.dart';

class AdminListingDetailScreen extends StatefulWidget {
  final int listingId;

  const AdminListingDetailScreen({super.key, required this.listingId});

  @override
  State<AdminListingDetailScreen> createState() =>
      _AdminListingDetailScreenState();
}

class _AdminListingDetailScreenState extends State<AdminListingDetailScreen> {
  AdminListingSummary? _listing;
  String? _error;
  bool _loading = true;
  List<AdminListingModerationEventSummary> _history = const [];
  List<AdminListingReportSummary> _reports = const [];
  List<AdminListingReviewModel> _reviews = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final auth = context.read<AuthProvider>();
    final permissions = auth.user?.permissions ?? const <String>[];
    final canManageListings =
        auth.isAdmin || permissions.contains('admin.listings.manage');
    final provider = context.read<LogeFacileAdminProvider>();
    final listing = await provider.getListingDetail(widget.listingId);
    if (!mounted) return;
    if (listing != null &&
        (canManageListings ||
            permissions.contains('admin.listings.history.view'))) {
      await provider.loadListingHistory(widget.listingId);
      _history = provider.listingHistory;
    }
    if (listing != null &&
        (canManageListings ||
            permissions.contains('admin.listings.reports.view'))) {
      await provider.loadListingReports(widget.listingId);
      _reports = provider.listingReports;
    }
    if (!mounted) return;
    final reviewProvider = Provider.of<AdminListingReviewProvider?>(
      context,
      listen: false,
    );
    if (listing != null &&
        reviewProvider != null &&
        (auth.isAdmin || permissions.contains('admin.listing_reviews.view'))) {
      await reviewProvider.loadReviews(listingId: widget.listingId);
      _reviews = reviewProvider.reviews;
    }
    if (!mounted) return;
    setState(() {
      _listing = listing;
      _error = listing == null ? provider.error : null;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final canViewDetails =
        auth.isAdmin ||
        auth.user?.permissions.contains('admin.listings.view_details') ==
            true ||
        auth.user?.permissions.contains('admin.listings.manage') == true;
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
    final canViewHistory =
        auth.isAdmin ||
        auth.user?.permissions.contains('admin.listings.history.view') ==
            true ||
        auth.user?.permissions.contains('admin.listings.manage') == true;
    final canViewReports =
        auth.isAdmin ||
        auth.user?.permissions.contains('admin.listings.reports.view') ==
            true ||
        auth.user?.permissions.contains('admin.listings.manage') == true;
    final canViewReviews =
        auth.isAdmin ||
        auth.user?.permissions.contains('admin.listing_reviews.view') == true;
    if (!canViewDetails) {
      return Scaffold(
        appBar: AppBar(title: const Text('Détail de l’annonce')),
        body: const Center(
          child: Text(
            'Vous ne disposez pas du droit de consulter cette annonce.',
          ),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Détail de l’annonce')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_error!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: _load,
                      child: const Text('Réessayer'),
                    ),
                  ],
                ),
              ),
            )
          : _listing == null
          ? const SizedBox.shrink()
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              children: [
                _ListingDetailGallery(photos: _listing!.photos),
                const SizedBox(height: 16),
                _ListingDetailSurface(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _listing!.title,
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(
                              fontWeight: FontWeight.w700,
                              height: 1.2,
                            ),
                      ),
                      const SizedBox(height: 8),
                      if (_listing!.neighborhood.isNotEmpty ||
                          _listing!.city.isNotEmpty)
                        Row(
                          children: [
                            Icon(
                              Icons.location_on_outlined,
                              size: 18,
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                [
                                      _listing!.neighborhood,
                                      _listing!.city,
                                      _listing!.province,
                                    ]
                                    .where((part) => part.trim().isNotEmpty)
                                    .join(' • '),
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurfaceVariant,
                                    ),
                              ),
                            ),
                          ],
                        ),
                      const SizedBox(height: 14),
                      Text(
                        _listing!.monthlyRent > 0
                            ? '${_listing!.monthlyRent.toStringAsFixed(0)} ${_listing!.currency} / mois'
                            : 'Loyer à compléter',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _ListingDetailBadge(
                            label: _publicationLabel(_listing!.status),
                            color: _listing!.status == 'published'
                                ? const Color(0xFF167D54)
                                : const Color(0xFF946200),
                          ),
                          _ListingDetailBadge(
                            label: _availabilityLabel(
                              _listing!.availabilityStatus,
                            ),
                            color: _listing!.availabilityStatus == 'available'
                                ? const Color(0xFF167D54)
                                : const Color(0xFF596579),
                          ),
                          _ListingDetailBadge(
                            label: _moderationLabel(_listing!.moderationStatus),
                            color: _moderationColor(_listing!.moderationStatus),
                          ),
                          _ListingDetailBadge(
                            label: _listing!.lifecycleStatus == 'archived'
                                ? 'Archivée'
                                : 'Active',
                            color: _listing!.lifecycleStatus == 'archived'
                                ? const Color(0xFF596579)
                                : Theme.of(context).colorScheme.primary,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _ListingDetailSurface(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _ListingDetailSectionHeading(
                        title: 'Caractéristiques',
                        icon: Icons.home_work_outlined,
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          _ListingDetailInfo(
                            label: 'Type de logement',
                            value: _propertyTypeLabel(_listing!.propertyType),
                            icon: Icons.apartment_outlined,
                          ),
                          _ListingDetailInfo(
                            label: 'Chambres',
                            value: '${_listing!.bedrooms}',
                            icon: Icons.bed_outlined,
                          ),
                          if (_listing!.createdAt != null)
                            _ListingDetailInfo(
                              label: 'Créée le',
                              value: _formatDate(_listing!.createdAt!),
                              icon: Icons.calendar_today_outlined,
                            ),
                          if (_listing!.publishedAt != null)
                            _ListingDetailInfo(
                              label: 'Publiée le',
                              value: _formatDate(_listing!.publishedAt!),
                              icon: Icons.publish_outlined,
                            ),
                        ],
                      ),
                      if (_listing!.moderationReason?.trim().isNotEmpty ==
                          true) ...[
                        const SizedBox(height: 14),
                        Text(
                          'Motif de modération',
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        Text(_listing!.moderationReason!),
                      ],
                    ],
                  ),
                ),
                if (_listing!.description.trim().isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _ListingDetailSurface(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _ListingDetailSectionHeading(
                          title: 'Description',
                          icon: Icons.notes_rounded,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _listing!.description,
                          style: Theme.of(
                            context,
                          ).textTheme.bodyMedium?.copyWith(height: 1.55),
                        ),
                      ],
                    ),
                  ),
                ],
                if (_listing!.ownerName != null ||
                    _listing!.ownerAccountStatus != null ||
                    _listing!.ownerPhone?.isNotEmpty == true ||
                    _listing!.ownerVerificationStatus != null) ...[
                  const SizedBox(height: 12),
                  _ListingDetailSurface(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _ListingDetailSectionHeading(
                          title: 'Propriétaire',
                          icon: Icons.person_outline_rounded,
                        ),
                        const SizedBox(height: 12),
                        if (_listing!.ownerName != null)
                          _ListingDetailKeyValue(
                            label: 'Nom',
                            value:
                                '${_listing!.ownerName} • #${_listing!.ownerId}',
                          ),
                        if (_listing!.ownerPhone?.isNotEmpty == true)
                          _ListingDetailKeyValue(
                            label: 'Téléphone',
                            value: _listing!.ownerPhone!,
                          ),
                        if (_listing!.ownerAccountStatus != null)
                          _ListingDetailKeyValue(
                            label: 'État du compte',
                            value: _listing!.ownerAccountStatus!,
                          ),
                        if (_listing!.ownerVerificationStatus != null)
                          _ListingDetailKeyValue(
                            label: 'Vérification',
                            value: _listing!.ownerVerificationStatus!,
                          ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                _ListingDetailSurface(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _ListingDetailSectionHeading(
                        title: 'Activité de l’annonce',
                        icon: Icons.insights_outlined,
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          _ListingDetailMetric(
                            label: 'Visites',
                            value: _listing!.visitsTotal,
                            icon: Icons.calendar_month_outlined,
                            color: const Color(0xFF2456A6),
                          ),
                          _ListingDetailMetric(
                            label: 'En attente',
                            value: _listing!.visitsPending,
                            icon: Icons.pending_actions_outlined,
                            color: const Color(0xFF946200),
                          ),
                          _ListingDetailMetric(
                            label: 'Confirmées',
                            value: _listing!.visitsConfirmed,
                            icon: Icons.event_available_outlined,
                            color: const Color(0xFF167D54),
                          ),
                          _ListingDetailMetric(
                            label: 'Avis publiés',
                            value: _listing!.reviewsCount,
                            icon: Icons.star_outline_rounded,
                            color: const Color(0xFF946200),
                          ),
                          _ListingDetailMetric(
                            label: 'Signalements ouverts',
                            value: _listing!.openReportsCount,
                            icon: Icons.flag_outlined,
                            color: const Color(0xFFB42318),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Visites terminées : ${_listing!.visitsCompleted}  •  annulées : ${_listing!.visitsCancelled}  •  contestées : ${_listing!.visitsDisputed}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        'Avis masqués : ${_listing!.hiddenReviewsCount}  •  avis signalés : ${_listing!.reportedReviewsCount}  •  signalements totaux : ${_listing!.reportsCount}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      if (_listing!.reviewsAverage != null) ...[
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(
                              Icons.star_rounded,
                              color: Color(0xFFE2A526),
                              size: 19,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              '${_listing!.reviewsAverage!.toStringAsFixed(1)} / 5',
                              style: Theme.of(context).textTheme.labelLarge
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                if (canViewReports) ...[
                  const SizedBox(height: 18),
                  const _ListingDetailSectionHeading(
                    title: 'Signalements',
                    icon: Icons.flag_outlined,
                  ),
                  if (_reports.isEmpty)
                    const _ListingDetailEmptyState(
                      message: 'Aucun signalement associé à cette annonce.',
                    )
                  else
                    for (final report in _reports)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: _ListingDetailSurface(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _ListingDetailBadge(
                                label: _reportStatusLabel(report.status),
                                color: _reportStatusColor(
                                  report.status,
                                  Theme.of(context).colorScheme,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                report.reasonCode,
                                style: Theme.of(context).textTheme.titleSmall
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              if (report.description?.isNotEmpty == true) ...[
                                const SizedBox(height: 4),
                                Text(report.description!),
                              ],
                              if (report.reporterName != null) ...[
                                const SizedBox(height: 8),
                                Text(
                                  'Signalé par ${report.reporterName}',
                                  style: Theme.of(context).textTheme.labelSmall
                                      ?.copyWith(
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.onSurfaceVariant,
                                      ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                ],
                if (canViewReviews) ...[
                  const SizedBox(height: 18),
                  const _ListingDetailSectionHeading(
                    title: 'Avis associés',
                    icon: Icons.star_outline_rounded,
                  ),
                  if (_reviews.isEmpty)
                    const _ListingDetailEmptyState(
                      message: 'Aucun avis associé à cette annonce.',
                    )
                  else
                    for (final review in _reviews)
                      Card(
                        child: ListTile(
                          title: Text(
                            '${review.rating}/5 • ${review.title ?? 'Avis sans titre'}',
                          ),
                          subtitle: Text(
                            '${review.publicationStatus} • ${review.reportsCount} signalements\n${review.content}',
                          ),
                          isThreeLine: true,
                          onTap: () => Navigator.pushNamed(
                            context,
                            AppRoutes.adminListingReviewDetail,
                            arguments: {'review_id': review.id},
                          ),
                        ),
                      ),
                ],
                if (canViewHistory) ...[
                  const SizedBox(height: 18),
                  const _ListingDetailSectionHeading(
                    title: 'Historique de modération',
                    icon: Icons.history_rounded,
                  ),
                  if (_history.isEmpty)
                    const _ListingDetailEmptyState(
                      message: 'Aucune décision de modération enregistrée.',
                    )
                  else
                    for (final event in _history)
                      Card(
                        child: ListTile(
                          title: Text(event.action),
                          subtitle: Text(
                            '${event.reasonCode} • ${event.reason}\n${event.actorName ?? 'Agent'} • ${event.createdAt ?? 'Date inconnue'}',
                          ),
                          isThreeLine: true,
                        ),
                      ),
                ],
                if (canReview || canFlag || canRemove || canReinstate) ...[
                  const SizedBox(height: 12),
                  _ListingDetailSurface(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _ListingDetailSectionHeading(
                          title: 'Actions de modération',
                          icon: Icons.admin_panel_settings_outlined,
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            if (canReview &&
                                _listing!.moderationStatus != 'removed')
                              OutlinedButton.icon(
                                onPressed: () => _act('start_review'),
                                icon: const Icon(Icons.manage_search_rounded),
                                label: const Text('Mettre en examen'),
                              ),
                            if (canReview &&
                                _listing!.moderationStatus != 'removed')
                              OutlinedButton.icon(
                                onPressed: () => _act('mark_compliant'),
                                icon: const Icon(Icons.verified_outlined),
                                label: const Text('Déclarer conforme'),
                              ),
                            if (canFlag &&
                                _listing!.moderationStatus != 'removed')
                              OutlinedButton.icon(
                                onPressed: () => _act('flag'),
                                icon: const Icon(Icons.flag_outlined),
                                label: const Text('Signaler pour examen'),
                              ),
                            if (canRemove &&
                                _listing!.moderationStatus != 'removed')
                              FilledButton.icon(
                                onPressed: () => _act('remove'),
                                icon: const Icon(Icons.remove_circle_outline),
                                label: const Text('Retirer'),
                              ),
                            if (canReinstate &&
                                _listing!.moderationStatus == 'removed')
                              FilledButton.icon(
                                onPressed: () => _act('reinstate'),
                                icon: const Icon(Icons.restore_rounded),
                                label: const Text('Rétablir'),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
    );
  }

  String _publicationLabel(String value) => switch (value) {
    'published' => 'Publiée',
    'draft' => 'Brouillon',
    _ => value,
  };

  String _availabilityLabel(String value) => switch (value) {
    'available' => 'Disponible',
    'rented' => 'Louée',
    'unavailable' => 'Indisponible',
    _ => value,
  };

  String _moderationLabel(String value) => switch (value) {
    'normal' => 'À examiner',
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
    'pending' || 'under_review' => const Color(0xFF946200),
    _ => const Color(0xFF596579),
  };

  String _propertyTypeLabel(String value) => switch (value) {
    'apartment' => 'Appartement',
    'house' => 'Maison',
    'studio' => 'Studio',
    'villa' => 'Villa',
    _ => value,
  };

  String _reportStatusLabel(String value) => switch (value) {
    'open' => 'Ouvert',
    'in_review' => 'En examen',
    'resolved' => 'Résolu',
    'dismissed' => 'Classé',
    _ => value,
  };

  Color _reportStatusColor(String value, ColorScheme colors) => switch (value) {
    'open' => colors.error,
    'in_review' => const Color(0xFF946200),
    'resolved' => const Color(0xFF167D54),
    _ => colors.onSurfaceVariant,
  };

  String _formatDate(String value) {
    final date = DateTime.tryParse(value);
    if (date == null) return value;
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  Future<void> _act(String action) async {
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
          title: Text(
            action == 'remove'
                ? 'Retirer l’annonce'
                : action == 'reinstate'
                ? 'Rétablir l’annonce'
                : 'Décision de modération',
          ),
          content: SizedBox(
            width: 440,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('${_listing!.title} • ${_listing!.neighborhood}'),
                  const SizedBox(height: 10),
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
                        value: 'suspected_fraud',
                        child: Text('Suspicion de fraude'),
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
                            'Définitif — annuler les visites futures confirmées',
                          ),
                        ),
                      ],
                      onChanged: (value) => setDialogState(
                        () => removalScope = value ?? removalScope,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Les visites en attente seront annulées. L’annonce, ses informations et son historique seront conservés.',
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
    if (!mounted) return;
    if (reason == null) return;
    if (reason.trim().length < 5) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Le motif doit contenir au moins 5 caractères.'),
        ),
      );
      return;
    }
    final provider = context.read<LogeFacileAdminProvider>();
    final success = await provider.moderateListing(
      _listing!,
      action,
      reason: reason,
      reasonCode: reasonCode,
      removalScope: removalScope,
    );
    if (!mounted) return;
    if (success) {
      await _load();
      if (!mounted) return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Décision enregistrée.'
              : (provider.error ?? 'Échec de la décision.'),
        ),
      ),
    );
  }
}

class _ListingDetailGallery extends StatelessWidget {
  const _ListingDetailGallery({required this.photos});

  final List<AdminListingPhoto> photos;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth < 560 ? constraints.maxWidth : 560.0;
        if (photos.isEmpty) {
          return ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: SizedBox(
              height: 220,
              child: ColoredBox(
                color: colors.surfaceContainerHigh,
                child: Icon(
                  Icons.home_work_outlined,
                  size: 58,
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
          );
        }

        return SizedBox(
          height: 230,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: photos.length,
            separatorBuilder: (context, index) => const SizedBox(width: 10),
            itemBuilder: (context, index) => SizedBox(
              width: width,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.network(
                      photos[index].url,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => ColoredBox(
                        color: colors.surfaceContainerHigh,
                        child: Icon(
                          Icons.broken_image_outlined,
                          size: 48,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                    Positioned(
                      left: 12,
                      bottom: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: colors.surface.withValues(alpha: .94),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          index == 0
                              ? 'Photo principale'
                              : 'Photo ${index + 1}',
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    Positioned(
                      right: 12,
                      bottom: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: colors.surface.withValues(alpha: .94),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          '${index + 1} / ${photos.length}',
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ListingDetailSurface extends StatelessWidget {
  const _ListingDetailSurface({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: child,
    );
  }
}

class _ListingDetailSectionHeading extends StatelessWidget {
  const _ListingDetailSectionHeading({required this.title, required this.icon});

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: colors.primaryContainer,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, size: 18, color: colors.onPrimaryContainer),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _ListingDetailBadge extends StatelessWidget {
  const _ListingDetailBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .08),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: color.withValues(alpha: .2)),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _ListingDetailInfo extends StatelessWidget {
  const _ListingDetailInfo({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final width = MediaQuery.sizeOf(context).width < 380 ? 132.0 : 160.0;
    return SizedBox(
      width: width,
      child: Container(
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: colors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: colors.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    value,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ListingDetailKeyValue extends StatelessWidget {
  const _ListingDetailKeyValue({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 112,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ListingDetailMetric extends StatelessWidget {
  const _ListingDetailMetric({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final int value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final width = MediaQuery.sizeOf(context).width < 380 ? 118.0 : 132.0;
    return SizedBox(
      width: width,
      child: Container(
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: colors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$value',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ListingDetailEmptyState extends StatelessWidget {
  const _ListingDetailEmptyState({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Icon(Icons.inbox_outlined, color: colors.onSurfaceVariant),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}
