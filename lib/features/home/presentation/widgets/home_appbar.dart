// ============================================
// WIDGET : HomeAppBar
// ============================================
// Barre supérieure de l'accueil avec :
// - Salutation personnalisée "Bonjour 👋"
// - Barre de recherche proéminente
// - Badge panier avec compteur
// - Badge notifications
// - Design épuré et moderne
// ============================================

// ============================================
// IMPORTS
// ============================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../routes/app_routes.dart';
import '../../../cart/presentation/providers/cart_provider.dart';
import '../../../listings/presentation/providers/listing_favorite_provider.dart';
import '../../../notifications/presentation/providers/notification_provider.dart';

// ============================================
// WIDGET PRINCIPAL
// ============================================

class HomeAppBar extends StatelessWidget {
  // ============================================
  // PROPRIÉTÉS
  // ============================================

  final String userName;
  final bool isTenant;
  final bool isOwner;
  final bool isHousingCatalog;
  final bool isAuthenticated;
  final VoidCallback? onSearchTap;
  final VoidCallback? onNotificationsTap;

  // ============================================
  // CONSTRUCTEUR
  // ============================================

  const HomeAppBar({
    super.key,
    this.userName = 'Client',
    this.isTenant = false,
    this.isOwner = false,
    this.isHousingCatalog = false,
    this.isAuthenticated = false,
    this.onSearchTap,
    this.onNotificationsTap,
  });

  // ============================================
  // BUILD
  // ============================================

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ============================================
          // LIGNE 1 : Salutation + Actions
          // ============================================
          Row(
            children: [
              // Salutation
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isAuthenticated ? 'Bonjour 👋' : 'Bienvenue sur LogeFacile',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      userName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),

              // ============================================
              // NOTIFICATIONS
              // ============================================
              if (isTenant) ...[
                _buildTenantFavoritesButton(context),
                const SizedBox(width: 4),
                _buildNotificationButton(context),
              ] else if (isAuthenticated)
                _buildNotificationButton(context)
              else
                IconButton(
                  tooltip: 'Se connecter',
                  onPressed: () => Navigator.of(context).pushNamed(AppRoutes.login),
                  icon: Icon(Icons.login, color: Theme.of(context).colorScheme.onSurface),
                ),
            ],
          ),

          if (isTenant) ...[
            const SizedBox(height: 12),
            Text(
              'Trouvez votre prochain logement',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              'Des logements disponibles partout en RDC.',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 11,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],

          const SizedBox(height: 12),

          // ============================================
          // BARRE DE RECHERCHE (PROÉMINENTE)
          // ============================================
          _buildSearchBar(context),
        ],
      ),
    );
  }

  // ============================================
  // BOUTON NOTIFICATIONS
  // ============================================

  Widget _buildNotificationButton(BuildContext context) {
    final unreadCount = isAuthenticated
        ? context.watch<NotificationProvider>().unreadCount
        : 0;

    return Stack(
      children: [
        IconButton(
          onPressed: onNotificationsTap ?? () {
            Navigator.of(context).pushNamed(
              isAuthenticated ? AppRoutes.notifications : AppRoutes.login,
            );
          },
          icon: Icon(
            Icons.notifications_outlined,
            size: 22,
            color: Theme.of(context).colorScheme.onSurface,
          ),
          tooltip: 'Notifications',
          visualDensity: VisualDensity.compact,
        ),
        if (unreadCount > 0)
          Positioned(
            top: 5,
            right: 5,
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: AppColors.promo,
                shape: BoxShape.circle,
                border: Border.all(color: Theme.of(context).colorScheme.surface, width: 1.5),
              ),
              constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
              child: Text(
                unreadCount > 99 ? '99+' : '$unreadCount',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 8,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onPrimary,
                ),
              ),
            ),
          ),
      ],
    );
  }

  // ============================================
  // BOUTON PANIER (ESPACE PROPRIÉTAIRE / COMMERCE HISTORIQUE)
  // ============================================

  Widget _buildCartButton(BuildContext context) {
    final cartProvider = context.watch<CartProvider>();
    final cartCount = cartProvider.totalItems;

    return Stack(
      children: [
        IconButton(
          onPressed: () => Navigator.of(context).pushNamed(AppRoutes.cart),
          icon: const Icon(
            Icons.shopping_bag_outlined,
            size: 22,
            color: AppColors.textPrimary,
          ),
          tooltip: 'Panier',
          visualDensity: VisualDensity.compact,
        ),
        if (cartCount > 0)
          Positioned(
            top: 5,
            right: 5,
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.background, width: 1.5),
              ),
              constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
              child: Text(
                cartCount > 99 ? '99+' : '$cartCount',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 8,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildTenantFavoritesButton(BuildContext context) {
    final count = isAuthenticated
        ? context.watch<ListingFavoriteProvider>().favorites.length
        : 0;

    return Stack(
      children: [
        IconButton(
          onPressed: () => Navigator.of(context).pushNamed(
            isAuthenticated ? AppRoutes.listingFavorites : AppRoutes.login,
          ),
          icon: Icon(
            Icons.favorite_border,
            size: 22,
            color: Theme.of(context).colorScheme.onSurface,
          ),
          tooltip: 'Mes favoris',
          visualDensity: VisualDensity.compact,
        ),
        if (count > 0)
          Positioned(
            top: 5,
            right: 5,
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: const BoxDecoration(
                color: AppColors.error,
                shape: BoxShape.circle,
              ),
              constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
              child: Text(
                count > 99 ? '99+' : '$count',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 8,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          ),
      ],
    );
  }

  // ============================================
  // BARRE DE RECHERCHE
  // ============================================

  Widget _buildSearchBar(BuildContext context) {
    return GestureDetector(
      onTap:
          onSearchTap ??
          () => Navigator.of(
            context,
          ).pushNamed(isTenant ? AppRoutes.listingList : AppRoutes.search),
      child: Container(
        height: 45,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Theme.of(context).colorScheme.outlineVariant, width: 1),
        ),
        child: Row(
          children: [
            Icon(Icons.search, size: 20, color: Theme.of(context).colorScheme.onSurfaceVariant),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                (isTenant || isHousingCatalog)
                    ? 'Toute la RDC · Ville, quartier ou logement...'
                    : 'Rechercher un logement...',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(Icons.tune, size: 14, color: Theme.of(context).colorScheme.onPrimaryContainer),
            ),
          ],
        ),
      ),
    );
  }
}
