import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_state_widgets.dart';
import '../../../../../routes/app_routes.dart';
import '../../domain/entities/public_owner.dart';
import '../../../../shared/listings/presentation/widgets/listing_card.dart';
import '../../../../shared/listings/presentation/widgets/listing_favorite_button.dart';
import '../providers/public_owner_provider.dart';

class OwnerDetailScreen extends StatefulWidget {
  const OwnerDetailScreen({
    super.key,
    required this.ownerId,
    this.isOwnerPreview = false,
  });

  final int ownerId;
  final bool isOwnerPreview;

  @override
  State<OwnerDetailScreen> createState() => _OwnerDetailScreenState();
}

class _OwnerDetailScreenState extends State<OwnerDetailScreen> {
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<PublicOwnerProvider>().loadOwnerDetails(widget.ownerId);
      }
    });
  }

  void _onScroll() {
    if (_scrollController.hasClients &&
        _scrollController.position.extentAfter < 350) {
      context.read<PublicOwnerProvider>().loadMoreOwnerListings();
    }
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Consumer<PublicOwnerProvider>(
          builder: (context, provider, _) => Text(
            provider.selectedOwner?.id == widget.ownerId
                ? provider.selectedOwner!.name
                : 'Propriétaire',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        backgroundColor: Theme.of(context).colorScheme.surface,
        foregroundColor: Theme.of(context).colorScheme.onSurface,
        elevation: 0,
      ),
      body: Consumer<PublicOwnerProvider>(
        builder: (context, provider, _) {
          final isOwnerPreview = widget.isOwnerPreview;
          final owner = provider.selectedOwner?.id == widget.ownerId
              ? provider.selectedOwner
              : null;
          if (owner == null && provider.loading) {
            return const AppLoadingState(
              message: 'Chargement du propriétaire…',
            );
          }
          if (owner == null) {
            return AppErrorState(
              message:
                  provider.error ??
                  'Ce propriétaire ou ses logements ne sont plus disponibles.',
              onRetry: () =>
                  provider.loadOwnerDetails(widget.ownerId, refresh: true),
            );
          }

          return RefreshIndicator(
            color: AppColors.primaryDark,
            onRefresh: () =>
                provider.loadOwnerDetails(widget.ownerId, refresh: true),
            child: CustomScrollView(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(child: _buildOwnerHeader(owner)),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.lg,
                      AppSpacing.lg,
                      AppSpacing.md,
                    ),
                    child: Text(
                      'Logements de ${owner.name}',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  ),
                ),
                if (provider.ownerListings.isEmpty)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: AppEmptyState(
                      title: 'Aucun logement disponible',
                      message:
                          'Les nouvelles annonces de ce propriétaire apparaîtront ici.',
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      0,
                      AppSpacing.lg,
                      AppSpacing.xl,
                    ),
                    sliver: SliverGrid(
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                            childAspectRatio: 0.64,
                          ),
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          if (index >= provider.ownerListings.length) {
                            return const Center(
                              child: CircularProgressIndicator(
                                color: AppColors.primaryDark,
                              ),
                            );
                          }
                          final listing = provider.ownerListings[index];
                          return ListingCard(
                            listing: listing,
                            compact: true,
                            trailing: isOwnerPreview
                                ? null
                                : ListingFavoriteButton(
                                    listingId: listing.id,
                                  ),
                            onTap: () => Navigator.of(context).pushNamed(
                              AppRoutes.listingDetail,
                              arguments: {'listingId': listing.id},
                            ),
                          );
                        },
                        childCount:
                            provider.ownerListings.length +
                            (provider.loadingMore ? 1 : 0),
                      ),
                    ),
                  ),
                if (provider.error != null && provider.ownerListings.isNotEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Text(
                        provider.error!,
                        style: TextStyle(color: AppColors.error),
                      ),
                    ),
                  ),
                const SliverToBoxAdapter(
                  child: SizedBox(height: AppSpacing.lg),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildOwnerHeader(PublicOwner owner) {
    final avatar = Uri.tryParse(owner.avatarUrl ?? '');
    final canShowAvatar =
        avatar != null &&
        (avatar.scheme == 'http' || avatar.scheme == 'https') &&
        avatar.host.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 190,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                height: 145,
                width: double.infinity,
                decoration: const BoxDecoration(
                  gradient: AppColors.sidebarGradient,
                ),
                child: Icon(
                  Icons.home_work_outlined,
                  size: 48,
                  color: Colors.white70,
                ),
              ),
              Positioned(
                left: AppSpacing.lg,
                bottom: 0,
                child: Container(
                  width: 76,
                  height: 76,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    shape: BoxShape.circle,
                  ),
                  child: ClipOval(
                    child: canShowAvatar
                        ? CachedNetworkImage(
                            imageUrl: avatar.toString(),
                            fit: BoxFit.cover,
                            errorWidget: (_, _, _) => _ownerInitial(owner.name),
                          )
                        : _ownerInitial(owner.name),
                  ),
                ),
              ),
              Positioned(
                left: 108,
                right: AppSpacing.lg,
                bottom: 8,
                child: Text(
                  owner.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 18,
                    height: 1.25,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.md,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (owner.location.isNotEmpty)
                _ownerMeta(Icons.location_on_outlined, owner.location),
              if (owner.publicPhone?.trim().isNotEmpty == true) ...[
                const SizedBox(height: AppSpacing.sm),
                _ownerMeta(Icons.phone_outlined, owner.publicPhone!.trim()),
              ],
              const SizedBox(height: AppSpacing.sm),
              _ownerMeta(
                Icons.home_work_outlined,
                '${owner.listingsCount} logements disponibles',
              ),
              const SizedBox(height: AppSpacing.md),
              const Divider(height: 1),
            ],
          ),
        ),
      ],
    );
  }

  Widget _ownerMeta(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 17, color: Theme.of(context).colorScheme.onSurfaceVariant),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 12,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }

  Widget _ownerInitial(String name) => ColoredBox(
    color: AppColors.primarySoft,
    child: Center(
      child: Text(
        name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase(),
        style: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 28,
          fontWeight: FontWeight.w600,
          color: AppColors.primaryDark,
        ),
      ),
    ),
  );
}
