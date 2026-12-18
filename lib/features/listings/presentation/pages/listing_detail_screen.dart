import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../routes/app_routes.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_state_widgets.dart';
import '../../../../core/widgets/app_status_badge.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../products/presentation/widgets/product_gallery.dart';
import '../../../reviews/presentation/providers/listing_reviews_provider.dart';
import '../../../reviews/presentation/widgets/add_listing_review_sheet.dart';
import '../../../reviews/presentation/widgets/listing_reviews_section.dart';
import '../../../messaging/presentation/providers/messaging_provider.dart';
import '../../../visits/domain/entities/visit.dart';
import '../../../visits/presentation/widgets/visit_request_sheet.dart';
import '../../core/listing_contact_service.dart';
import '../../data/listing_api.dart';
import '../../domain/entities/listing.dart';
import '../providers/public_listing_provider.dart';
import '../widgets/listing_favorite_button.dart';
import '../widgets/listing_card.dart';

class ListingDetailScreen extends StatefulWidget {
  const ListingDetailScreen({
    super.key,
    required this.listingId,
    this.api,
    this.ownerPreview = false,
  });

  final int listingId;
  final ListingApi? api;
  final bool ownerPreview;

  @override
  State<ListingDetailScreen> createState() => _ListingDetailScreenState();
}

class _ListingDetailScreenState extends State<ListingDetailScreen> {
  late final ListingApi _api;
  final ListingContactService _contactService = const ListingContactService();
  Listing? _listing;
  String? _error;
  bool _loading = true;
  int? _reviewUserId;
  bool? _reviewSessionAuthenticated;

  Future<void> _messageOwner(Listing listing) async {
    final provider = context.read<MessagingProvider>();
    final conversation = await provider.startConversation(
      listingId: listing.id,
    );
    if (!mounted) return;
    if (conversation == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            provider.error ?? 'Impossible de contacter ce propriétaire.',
          ),
        ),
      );
      return;
    }
    Navigator.of(context).pushNamed(
      AppRoutes.conversationChat,
      arguments: {'conversation_uuid': conversation.uuid},
    );
  }

  @override
  void initState() {
    super.initState();
    _api = widget.api ?? ListingApi();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _load();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_syncReviewSession());
    });
  }

  Future<void> _syncReviewSession({bool force = false}) async {
    if (widget.ownerPreview || _listing == null) return;

    final auth = context.read<AuthProvider>();
    final canCheckEligibility =
        auth.isAuthenticated && (auth.isTenant || auth.isClient);
    final userId = canCheckEligibility ? auth.user?.id : null;

    if (!force &&
        _reviewUserId == userId &&
        _reviewSessionAuthenticated == canCheckEligibility) {
      return;
    }

    _reviewUserId = userId;
    _reviewSessionAuthenticated = canCheckEligibility;
    await context.read<ListingReviewsProvider>().loadListing(
      _listing!.id,
      authenticated: canCheckEligibility,
    );
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final listing = widget.ownerPreview
          ? await _api.getById(widget.listingId)
          : await _api.publicGetById(widget.listingId);
      if (mounted) {
        setState(() => _listing = listing);
        if (!widget.ownerPreview) {
          await _syncReviewSession(force: true);
        }
      }
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _writeReview() async {
    final provider = context.read<ListingReviewsProvider>();
    final submitted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => Consumer<ListingReviewsProvider>(
        builder: (context, reviewProvider, _) => AddListingReviewSheet(
          isSubmitting: reviewProvider.submitting,
          error: reviewProvider.submitError,
          onSubmit:
              ({
                required rating,
                required content,
                required title,
                required optionalRatings,
                required imagePaths,
              }) => reviewProvider.submit(
                rating: rating,
                content: content,
                title: title,
                optionalRatings: optionalRatings,
                imagePaths: imagePaths,
              ),
        ),
      ),
    );
    if (submitted == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Votre avis a été publié. Merci !')),
      );
    }
    if (provider.submitError != null && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(provider.submitError!)));
    }
  }

  void _openLogin() {
    Navigator.of(context).pushNamed(AppRoutes.login);
  }

  Future<void> _openUri(Uri uri) async {
    if (!await _contactService.launch(uri)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Application de contact indisponible.')),
        );
      }
    }
  }

  Future<void> _openTelephone() async {
    final uri = _contactService.telephoneUri(_listing?.ownerPhone);
    if (uri == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Numéro de téléphone invalide.')),
        );
      }
      return;
    }
    await _openUri(uri);
  }

  Future<void> _openWhatsApp() async {
    final listing = _listing;
    if (listing == null) return;
    final uri = _contactService.whatsappUri(
      listing.ownerPhone,
      message:
          'Bonjour, je suis intéressé par votre logement "${listing.title}" '
          'à ${listing.neighborhood}, publié sur LogeFacile. Est-il toujours '
          'disponible et serait-il possible d’organiser une visite ?',
    );
    if (uri == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Numéro WhatsApp invalide.')),
        );
      }
      return;
    }
    await _openUri(uri);
  }

  Future<void> _requestVisit(Listing listing) async {
    final auth = context.read<AuthProvider>();
    if (!auth.isAuthenticated) {
      Navigator.of(context).pushNamed(AppRoutes.login);
      return;
    }
    if (auth.user?.isTenant != true || auth.user?.isOwner == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cette action est réservée aux locataires.'),
        ),
      );
      return;
    }

    final visit = await showModalBottomSheet<Visit>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => VisitRequestSheet(listing: listing),
    );
    if (!mounted || visit == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Votre demande de visite a été envoyée.')),
    );
    Navigator.of(context).pushNamed(
      AppRoutes.visitDetail,
      arguments: {'visit_id': visit.id, 'owner_mode': false},
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        backgroundColor: Theme.of(context).colorScheme.surface,
        appBar: AppBar(),
        body: const AppLoadingState(message: 'Chargement de l’annonce…'),
      );
    }
    if (_error != null) {
      return Scaffold(
        backgroundColor: Theme.of(context).colorScheme.surface,
        appBar: AppBar(title: Text('Annonce')),
        body: AppErrorState(message: _error!, onRetry: _load),
      );
    }

    final listing = _listing!;
    final auth = context.watch<AuthProvider>();
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: _buildTopBar(listing, auth)),
          SliverToBoxAdapter(
            child: ProductGallery(
              imageUrls: listing.galleryUrls,
              height: 360,
              showThumbnails: listing.galleryUrls.length > 1,
              showDots: true,
              showCounter: listing.galleryUrls.length > 1,
              enableZoom: true,
              enableFloatingAnimation: false,
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(18, 20, 18, 28),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                Text(
                  listing.title,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 25,
                    height: 1.2,
                    fontWeight: FontWeight.w700,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 7),
                Row(
                  children: [
                    Icon(
                      Icons.location_on_outlined,
                      size: 17,
                      color: Theme.of(context).colorScheme.onPrimaryContainer,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        '${listing.neighborhood} · ${listing.propertyTypeLabel}',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 13,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.borderColor),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primaryDark.withValues(alpha: .035),
                        blurRadius: 14,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'LOYER MENSUEL',
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 10,
                                letterSpacing: .7,
                                fontWeight: FontWeight.w600,
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              listing.monthlyRent > 0
                                  ? '${listing.monthlyRent.toStringAsFixed(0)} ${listing.currency}'
                                  : 'Loyer à compléter',
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: Theme.of(
                                  context,
                                ).colorScheme.onPrimaryContainer,
                              ),
                            ),
                            Text(
                              'par mois',
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 12,
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      AppStatusBadge(
                        availabilityStatus: listing.availabilityStatus,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                _buildPropertyFacts(listing),
                if (widget.ownerPreview) ...[
                  const SizedBox(height: 16),
                  _buildOwnerMetrics(listing),
                ],
                const SizedBox(height: 22),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(17),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.borderColor),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'À propos de ce logement',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        listing.description,
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 14,
                          height: 1.6,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                if (!widget.ownerPreview &&
                    (listing.ownerName != null || listing.ownerPhone != null))
                  _buildOwnerCard(listing),
                const SizedBox(height: 24),
                if (!widget.ownerPreview)
                  Consumer<ListingReviewsProvider>(
                    builder: (context, reviews, _) => ListingReviewsSection(
                      provider: reviews,
                      isAuthenticated: auth.isAuthenticated,
                      canReviewRole: auth.isTenant || auth.isClient,
                      onWriteReview: _writeReview,
                      onLogin: _openLogin,
                      onSeeAll: () => Navigator.of(context).pushNamed(
                        AppRoutes.listingReviews,
                        arguments: {
                          'listingId': listing.id,
                          'listingTitle': listing.title,
                        },
                      ),
                    ),
                  ),
                if (!widget.ownerPreview) _buildSimilarListings(listing, auth),
                const SizedBox(height: 24),
              ]),
            ),
          ),
        ],
      ),
      bottomNavigationBar:
          !widget.ownerPreview &&
              auth.user?.isOwner != true &&
              (!auth.isAuthenticated || auth.isTenant || auth.isClient)
          ? _buildContactBar(listing)
          : null,
    );
  }

  Widget _buildTopBar(Listing listing, AuthProvider auth) {
    final favoriteControl = _favoriteControl(listing, auth);
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _circleAction(
              icon: Icons.arrow_back_ios_new,
              onPressed: () => Navigator.of(context).maybePop(),
              tooltip: 'Retour',
            ),
            widget.ownerPreview
                ? Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Aperçu locataire',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  )
                : _circleAction(
                    icon: Icons.favorite_border,
                    child: ListingFavoriteButton(listingId: listing.id),
                    tooltip: 'Favoris',
                  ),
                ),
              )
            else if (favoriteControl == null)
              const SizedBox(width: 42)
            else
              _circleAction(
                icon: Icons.favorite_border,
                child: favoriteControl,
                tooltip: 'Favoris',
              ),
          ],
        ),
      ),
    );
  }

  Widget? _favoriteControl(Listing listing, AuthProvider auth) {
    if (auth.isAuthenticated && !(auth.isTenant || auth.isClient)) {
      return null;
    }
    if (!auth.isAuthenticated) {
      return IconButton(
        tooltip: listing.isAvailable
            ? 'Connectez-vous pour ajouter aux favoris'
            : 'Logement indisponible',
        onPressed: listing.isAvailable ? _openLogin : null,
        padding: EdgeInsets.zero,
        visualDensity: VisualDensity.compact,
        constraints: const BoxConstraints.tightFor(width: 36, height: 36),
        icon: const Icon(Icons.favorite_border),
      );
    }
    return ListingFavoriteButton(
      listingId: listing.id,
      canAdd: listing.isAvailable,
    );
  }

  Widget _circleAction({
    required IconData icon,
    required String tooltip,
    VoidCallback? onPressed,
    Widget? child,
  }) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 5),
        ],
      ),
      child:
          child ??
          IconButton(
            tooltip: tooltip,
            onPressed: onPressed,
            padding: EdgeInsets.zero,
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints.tightFor(width: 42, height: 42),
            icon: Icon(icon, size: 18, color: AppColors.textPrimary),
          ),
    );
  }

  Widget _buildPropertyFacts(Listing listing) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 15),
      decoration: BoxDecoration(
        color: AppColors.primarySoft.withValues(alpha: .6),
        borderRadius: BorderRadius.circular(17),
      ),
      child: Row(
        children: [
          Expanded(
            child: _factColumn(
              Icons.bed_outlined,
              listing.bedrooms?.toString() ?? 'À compléter',
              listing.bedrooms == null
                  ? 'Caractéristiques'
                  : listing.bedrooms == 1
                  ? 'Chambre'
                  : 'Chambres',
            ),
          ),
          Container(width: 1, height: 38, color: AppColors.borderColor),
          Expanded(
            child: _factColumn(
              Icons.home_work_outlined,
              listing.propertyTypeLabel,
              'Type de logement',
            ),
          ),
          Container(width: 1, height: 38, color: AppColors.borderColor),
          Expanded(
            child: _factColumn(
              Icons.place_outlined,
              listing.neighborhood,
              'Quartier',
            ),
          ),
        ],
      ),
    );
  }

  Widget _factColumn(IconData icon, String value, String label) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        children: [
          Icon(icon, size: 19, color: AppColors.primary),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 9,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOwnerMetrics(Listing listing) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderColor),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _ownerMetric(
                  Icons.favorite_border,
                  listing.favoritesCount,
                  'Favoris',
                ),
              ),
              Container(width: 1, height: 38, color: AppColors.borderColor),
              Expanded(
                child: _ownerMetric(
                  Icons.event_available_outlined,
                  listing.visitsCount,
                  'Visites',
                ),
              ),
            ],
          ),
          const Divider(height: 22),
          Row(
            children: [
              Expanded(
                child: TextButton.icon(
                  onPressed: () => Navigator.of(context).pushNamed(
                    AppRoutes.ownerVisits,
                    arguments: {
                      'listing_id': listing.id,
                      'listing_title': listing.title,
                    },
                  ),
                  icon: Icon(Icons.event_note_outlined, size: 17),
                  label: Text(
                    'Visites',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              Expanded(
                child: TextButton.icon(
                  onPressed: () => Navigator.of(context).pushNamed(
                    AppRoutes.ownerReviews,
                    arguments: {'listing_id': listing.id},
                  ),
                  icon: Icon(Icons.star_outline, size: 17),
                  label: Text(
                    'Avis',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _ownerMetric(IconData icon, int value, String label) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 17, color: AppColors.primary),
            const SizedBox(width: 6),
            Text(
              '$value',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 11,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildOwnerCard(Listing listing) {
    return Container(
      margin: const EdgeInsets.only(top: 24),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Propriétaire',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            listing.ownerName ?? 'Contact de l’annonce',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 13,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          if (listing.ownerPhone != null && listing.isAvailable) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    onPressed: _openTelephone,
                    icon: Icons.phone,
                    label: 'Appeler',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AppButton(
                    onPressed: _openWhatsApp,
                    icon: Icons.chat,
                    label: 'WhatsApp',
                    isOutlined: true,
                  ),
                ),
              ],
            ),
          ],
          if (listing.isAvailable) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => _messageOwner(listing),
                icon: const Icon(Icons.forum_outlined),
                label: const Text('Envoyer un message'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSimilarListings(Listing listing, AuthProvider auth) {
    final provider = context.watch<PublicListingProvider>();
    final similar = provider.listings
        .where(
          (item) =>
              item.id != listing.id &&
              (item.propertyType == listing.propertyType ||
                  item.neighborhood == listing.neighborhood),
        )
        .take(6)
        .toList();
    if (similar.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Logements similaires',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 270,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: similar.length,
              itemBuilder: (context, index) {
                final item = similar[index];
                return SizedBox(
                  width: 176,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: ListingCard(
                      listing: item,
                      compact: true,
                      trailing: _favoriteControl(item, auth),
                      onTap: () => Navigator.of(context).pushReplacementNamed(
                        AppRoutes.listingDetail,
                        arguments: {'listingId': item.id},
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContactBar(Listing listing) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'LOYER MENSUEL',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 9,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    listing.monthlyRent > 0
                        ? '${listing.monthlyRent.toStringAsFixed(0)} ${listing.currency}'
                        : 'Loyer à compléter',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 2,
              child: ElevatedButton.icon(
                onPressed: () => _requestVisit(listing),
                icon: Icon(Icons.event_available_outlined),
                label: Text('Demander une visite'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(50),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
