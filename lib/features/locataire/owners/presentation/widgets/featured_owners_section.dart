import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../../../routes/app_routes.dart';
import '../providers/public_owner_provider.dart';
import './public_owner_card.dart';

class FeaturedOwnersSection extends StatelessWidget {
  const FeaturedOwnersSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<PublicOwnerProvider>(
      builder: (context, provider, _) {
        if (!provider.loading &&
            provider.error == null &&
            provider.owners.isEmpty) {
          return const SizedBox.shrink();
        }

        return Padding(
          padding: const EdgeInsets.only(top: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Propriétaires à découvrir',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () =>
                          Navigator.of(context).pushNamed(AppRoutes.owners),
                      child: const Text(
                        'Voir tout',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (provider.loading && provider.owners.isEmpty)
                const SizedBox(
                  height: 198,
                  child: Center(
                    child: CircularProgressIndicator(
                      color: AppColors.primary,
                      strokeWidth: 2,
                    ),
                  ),
                )
              else if (provider.error != null && provider.owners.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          provider.error!,
                          style: const TextStyle(color: AppColors.error),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Réessayer',
                        onPressed: () => provider.loadOwners(refresh: true),
                        icon: const Icon(Icons.refresh),
                      ),
                    ],
                  ),
                )
              else
                SizedBox(
                  height: 210,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: provider.owners.length > 8
                        ? 8
                        : provider.owners.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 12),
                    itemBuilder: (context, index) {
                      final owner = provider.owners[index];
                      return SizedBox(
                        width: 215,
                        child: PublicOwnerCard(
                          owner: owner,
                          onTap: () => Navigator.of(context).pushNamed(
                            AppRoutes.ownerDetail,
                            arguments: {'ownerId': owner.id},
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
