import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../products/domain/entities/seller_summary.dart';

class StoreCard extends StatelessWidget {
  final SellerSummary store;
  final VoidCallback? onTap;

  const StoreCard({super.key, required this.store, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          height: 198,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.borderColor),
            boxShadow: AppColors.softShadow,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 86,
                  width: double.infinity,
                  child: _buildBanner(),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                store.shopName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                            if (store.isVerified)
                              const Padding(
                                padding: EdgeInsets.only(left: 4),
                                child: Icon(
                                  Icons.verified,
                                  size: 15,
                                  color: AppColors.primary,
                                ),
                              ),
                          ],
                        ),
                        if (_location.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(
                            _location,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 10,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                        const Spacer(),
                        Row(
                          children: [
                            if (store.averageRating > 0) ...[
                              const Icon(
                                Icons.star,
                                size: 13,
                                color: AppColors.ratingColor,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                store.averageRating.toStringAsFixed(1),
                                style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(width: 7),
                            ],
                            Expanded(
                              child: Text(
                                '${store.productsCount} produit${store.productsCount == 1 ? '' : 's'}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.end,
                                style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 10,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String get _location => [
    if (store.city?.isNotEmpty == true) store.city!,
    if (store.country?.isNotEmpty == true) store.country!,
  ].join(', ');

  Widget _buildBanner() {
    final bannerUrl = _validUrl(store.bannerUrl);
    final logoUrl = _validUrl(store.logoUrl);

    return Stack(
      fit: StackFit.expand,
      children: [
        if (bannerUrl == null)
          Container(
            decoration: const BoxDecoration(
              gradient: AppColors.heroGradient,
            ),
            child: const Icon(
              Icons.storefront_outlined,
              size: 34,
              color: Colors.white70,
            ),
          )
        else
          CachedNetworkImage(
            imageUrl: bannerUrl,
            fit: BoxFit.cover,
            errorWidget: (_, __, ___) => Container(
              decoration: const BoxDecoration(
                gradient: AppColors.heroGradient,
              ),
              child: const Icon(
                Icons.storefront_outlined,
                size: 34,
                color: Colors.white70,
              ),
            ),
          ),
        Positioned(
          right: 9,
          bottom: 8,
          child: Container(
            width: 38,
            height: 38,
            padding: const EdgeInsets.all(2),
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
                        size: 21,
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
                          size: 21,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
            ),
          ),
        ),
      ],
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
}
