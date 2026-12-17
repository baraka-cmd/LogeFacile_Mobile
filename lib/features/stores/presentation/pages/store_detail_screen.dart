import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../routes/app_routes.dart';
import '../../../products/domain/entities/product.dart';
import '../../../products/domain/entities/seller_summary.dart';
import '../../../products/presentation/widgets/product_card.dart';
import '../providers/store_provider.dart';

class StoreDetailScreen extends StatefulWidget {
  final String slug;

  const StoreDetailScreen({super.key, required this.slug});

  @override
  State<StoreDetailScreen> createState() => _StoreDetailScreenState();
}

class _StoreDetailScreenState extends State<StoreDetailScreen> {
  final ScrollController _scrollController = ScrollController();
  bool _hasRequestedStore = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() => _hasRequestedStore = true);
      context.read<StoreProvider>().loadStore(widget.slug);
    });
  }

  void _onScroll() {
    if (!_scrollController.hasClients ||
        _scrollController.position.extentAfter > 400) {
      return;
    }
    context.read<StoreProvider>().loadMoreStoreProducts();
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
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Consumer<StoreProvider>(
          builder: (context, provider, _) => Text(
            provider.activeStoreSlug == widget.slug
                ? provider.currentStore?.shopName ?? 'Boutique'
                : 'Boutique',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
      body: Consumer<StoreProvider>(
        builder: (context, provider, _) {
          final storeMatchesRoute =
              _hasRequestedStore && provider.activeStoreSlug == widget.slug;
          final currentStore = storeMatchesRoute ? provider.currentStore : null;
          final detailsStatus = storeMatchesRoute
              ? provider.storeDetailsStatus
              : StoreLoadStatus.loading;

          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () => provider.loadStore(widget.slug, refresh: true),
            child: CustomScrollView(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                if (currentStore != null)
                  SliverToBoxAdapter(child: _buildStoreHeader(currentStore))
                else if (detailsStatus == StoreLoadStatus.loading)
                  const SliverToBoxAdapter(
                    child: SizedBox(
                      height: 260,
                      child: Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  )
                else if (detailsStatus == StoreLoadStatus.error)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: _buildMessage(
                      icon: Icons.storefront_outlined,
                      message:
                          provider.storeDetailsError ??
                          'Cette boutique n’est pas disponible.',
                      actionLabel: 'Réessayer',
                      onAction: () =>
                          provider.loadStoreDetails(widget.slug, refresh: true),
                    ),
                  ),
                if (currentStore != null) ...[
                  if (provider.storeDetailsError != null)
                    SliverToBoxAdapter(
                      child: _buildInlineError(
                        provider.storeDetailsError!,
                        () => provider.loadStoreDetails(
                          widget.slug,
                          refresh: true,
                        ),
                      ),
                    ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
                      child: Text(
                        'Produits de la boutique',
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                  if (provider.storeProducts.isEmpty &&
                      provider.storeProductsStatus == StoreLoadStatus.loading)
                    const SliverToBoxAdapter(
                      child: SizedBox(
                        height: 180,
                        child: Center(
                          child: CircularProgressIndicator(
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    )
                  else if (provider.storeProducts.isEmpty &&
                      provider.storeProductsStatus == StoreLoadStatus.error)
                    SliverToBoxAdapter(
                      child: _buildMessage(
                        icon: Icons.cloud_off_outlined,
                        message:
                            provider.storeProductsError ??
                            'Impossible de charger les produits.',
                        actionLabel: 'Réessayer',
                        onAction: () => provider.loadStoreProducts(
                          widget.slug,
                          refresh: true,
                        ),
                      ),
                    )
                  else if (provider.storeProducts.isEmpty)
                    const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.all(28),
                        child: Text(
                          'Cette boutique ne propose aucun produit disponible pour le moment.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    )
                  else ...[
                    if (provider.storeProductsError != null)
                      SliverToBoxAdapter(
                        child: _buildInlineError(
                          provider.storeProductsError!,
                          () => provider.loadStoreProducts(
                            widget.slug,
                            refresh: true,
                          ),
                        ),
                      ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      sliver: SliverGrid(
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              mainAxisSpacing: 12,
                              crossAxisSpacing: 12,
                              childAspectRatio: 0.62,
                            ),
                        delegate: SliverChildBuilderDelegate((context, index) {
                          final product = provider.storeProducts[index];
                          return ProductCard(
                            product: product,
                            showAddToCartButton: false,
                            onTap: (_) => _openProduct(product),
                          );
                        }, childCount: provider.storeProducts.length),
                      ),
                    ),
                    if (provider.isLoadingMoreStoreProducts)
                      const SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.all(20),
                          child: Center(
                            child: CircularProgressIndicator(
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      )
                    else if (provider.storeProductsMoreError != null)
                      SliverToBoxAdapter(
                        child: _buildInlineError(
                          provider.storeProductsMoreError!,
                          () => provider.loadMoreStoreProducts(),
                        ),
                      ),
                  ],
                ],
                const SliverToBoxAdapter(child: SizedBox(height: 24)),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildStoreHeader(SellerSummary store) {
    final bannerUrl = _validUrl(store.bannerUrl);
    final logoUrl = _validUrl(store.logoUrl);
    final location = [
      if (store.city?.isNotEmpty == true) store.city!,
      if (store.country?.isNotEmpty == true) store.country!,
    ].join(', ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 155,
          width: double.infinity,
          child: bannerUrl == null
              ? Container(
                  decoration: const BoxDecoration(
                    gradient: AppColors.heroGradient,
                  ),
                  child: const Icon(
                    Icons.storefront_outlined,
                    size: 52,
                    color: Colors.white70,
                  ),
                )
              : CachedNetworkImage(
                  imageUrl: bannerUrl,
                  fit: BoxFit.cover,
                  errorWidget: (_, __, ___) => Container(
                    decoration: const BoxDecoration(
                      gradient: AppColors.heroGradient,
                    ),
                    child: const Icon(
                      Icons.storefront_outlined,
                      size: 52,
                      color: Colors.white70,
                    ),
                  ),
                ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
          child: Transform.translate(
            offset: const Offset(0, -22),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Container(
                  width: 68,
                  height: 68,
                  padding: const EdgeInsets.all(3),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: ClipOval(
                    child: logoUrl == null
                        ? Container(
                            color: AppColors.primarySoft,
                            child: const Icon(
                              Icons.storefront_outlined,
                              size: 34,
                              color: AppColors.primary,
                            ),
                          )
                        : CachedNetworkImage(
                            imageUrl: logoUrl,
                            fit: BoxFit.cover,
                            errorWidget: (_, __, ___) => Container(
                              color: AppColors.primarySoft,
                              child: const Icon(
                                Icons.storefront_outlined,
                                size: 34,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: Row(
                      children: [
                        Flexible(
                          child: Text(
                            store.shopName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        if (store.isVerified) ...[
                          const SizedBox(width: 5),
                          const Icon(
                            Icons.verified,
                            color: AppColors.primary,
                            size: 19,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (location.isNotEmpty)
                _metadataRow(Icons.location_on_outlined, location),
              if (store.averageRating > 0) ...[
                const SizedBox(height: 7),
                _metadataRow(
                  Icons.star_outline,
                  '${store.averageRating.toStringAsFixed(1)} (${store.reviewsCount} avis)',
                  iconColor: AppColors.ratingColor,
                ),
              ],
              const SizedBox(height: 7),
              _metadataRow(
                Icons.inventory_2_outlined,
                '${store.productsCount} produit${store.productsCount == 1 ? '' : 's'} disponibles',
              ),
              if (store.description?.isNotEmpty == true) ...[
                const SizedBox(height: 12),
                Text(
                  store.description!,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    height: 1.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
              const SizedBox(height: 10),
              const Divider(height: 1),
            ],
          ),
        ),
      ],
    );
  }

  Widget _metadataRow(
    IconData icon,
    String value, {
    Color iconColor = AppColors.textSecondary,
  }) {
    return Row(
      children: [
        Icon(icon, size: 16, color: iconColor),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMessage({
    required IconData icon,
    required String message,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 46, color: AppColors.textTertiary),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 12),
              TextButton(onPressed: onAction, child: Text(actionLabel)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildInlineError(String message, VoidCallback onRetry) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
      child: Material(
        color: AppColors.errorLight,
        borderRadius: BorderRadius.circular(10),
        child: ListTile(
          dense: true,
          leading: const Icon(Icons.error_outline, color: AppColors.error),
          title: Text(
            message,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 11,
              color: AppColors.errorDark,
            ),
          ),
          trailing: IconButton(
            tooltip: 'Réessayer',
            onPressed: onRetry,
            icon: const Icon(Icons.refresh, color: AppColors.error),
          ),
        ),
      ),
    );
  }

  String? _validUrl(String? value) {
    final uri = Uri.tryParse(value?.trim() ?? '');
    if (uri == null ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        uri.host.isEmpty) {
      return null;
    }
    return uri.toString();
  }

  void _openProduct(Product product) {
    Navigator.of(context).pushNamed(
      AppRoutes.productDetail,
      arguments: {'product_id': product.id, 'product': product},
    );
  }
}
