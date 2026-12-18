import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../routes/app_routes.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../providers/listing_favorite_provider.dart';

class ListingFavoriteButton extends StatelessWidget {
  const ListingFavoriteButton({super.key, required this.listingId});

  final int listingId;

  @override
  Widget build(BuildContext context) {
    return Consumer<ListingFavoriteProvider>(
      builder: (context, provider, _) {
        final isFavorite = provider.isFavorite(listingId);
        final isAuthenticated = context.watch<AuthProvider?>()?.isAuthenticated ?? false;
        return IconButton(
          tooltip: isAuthenticated
              ? (isFavorite ? 'Retirer des favoris' : 'Ajouter aux favoris')
              : 'Se connecter pour ajouter aux favoris',
          visualDensity: VisualDensity.compact,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints.tightFor(width: 36, height: 36),
          onPressed: provider.updating
              ? null
              : () async {
                  if (!isAuthenticated) {
                    Navigator.of(context).pushNamed(AppRoutes.login);
                    return;
                  }
                  final success = isFavorite
                      ? await provider.removeFavorite(listingId)
                      : await provider.addFavorite(listingId);
                  if (!success && context.mounted && provider.error != null) {
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text(provider.error!)));
                  }
                },
          icon: Icon(
            isFavorite ? Icons.favorite : Icons.favorite_border,
            color: isFavorite ? Colors.red : null,
          ),
        );
      },
    );
  }
}
