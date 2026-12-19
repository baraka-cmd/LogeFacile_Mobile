// ============================================
// WIDGET : AdminAppBar
// ============================================
// Barre supérieure du backoffice admin mobile.
// Design moderne avec hamburger, titre et actions.
//
// Structure :
// - Bouton hamburger (ouvre le Drawer)
// - Titre de la page
// - Notifications avec badge
// - Avatar admin
// ============================================

// ============================================
// IMPORTS
// ============================================

// Flutter
import 'package:flutter/material.dart';

// Core
import '../../../../core/constants/app_colors.dart';

// ============================================
// WIDGET PRINCIPAL
// ============================================

/// Barre supérieure de l'administration mobile.
///
/// Affiche :
/// - Le bouton hamburger pour ouvrir le menu
/// - Le titre de la page actuelle
/// - Les notifications avec badge
/// - L'avatar de l'administrateur
class AdminAppBar extends StatelessWidget implements PreferredSizeWidget {
  static const double toolbarHeight = 64;

  // ============================================
  // PROPRIÉTÉS
  // ============================================

  /// Titre de la page
  final String title;

  /// Sous-titre optionnel
  final String? subtitle;

  /// Nombre de notifications non lues
  final int notificationCount;

  /// Nom de l'administrateur
  final String adminName;

  /// Avatar de l'administrateur
  final String? adminAvatar;

  /// Callback pour ouvrir le drawer
  final VoidCallback? onMenuTap;

  /// Callback pour les notifications
  final VoidCallback? onNotificationsTap;

  /// Callback pour le profil
  final VoidCallback? onProfileTap;

  /// Actions supplémentaires
  final List<Widget>? actions;

  /// Masquer le hamburger lorsque la navigation latérale est permanente.
  final bool showMenuButton;
  final bool showNotificationsButton;

  // ============================================
  // CONSTRUCTEUR
  // ============================================

  const AdminAppBar({
    super.key,
    required this.title,
    this.subtitle,
    this.notificationCount = 0,
    this.adminName = 'Admin',
    this.adminAvatar,
    this.onMenuTap,
    this.onNotificationsTap,
    this.onProfileTap,
    this.actions,
    this.showMenuButton = true,
    this.showNotificationsButton = true,
  });

  // ============================================
  // TAILLE
  // ============================================

  @override
  Size get preferredSize => const Size.fromHeight(toolbarHeight);

  // ============================================
  // BUILD
  // ============================================

  @override
  Widget build(BuildContext context) {
    return Container(
      height: toolbarHeight,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          bottom: BorderSide(color: Theme.of(context).colorScheme.outlineVariant, width: 0.7),
        ),
      ),
      child: Row(
        children: [
          // ============================================
          // BOUTON HAMBURGER
          // ============================================
          if (showMenuButton) ...[
            IconButton(
              onPressed: onMenuTap ?? () => Scaffold.of(context).openDrawer(),
              style: IconButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.surfaceContainerHigh,
                foregroundColor: Theme.of(context).colorScheme.onSurface,
                fixedSize: const Size(42, 42),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.menu_rounded, size: 22),
              tooltip: 'Menu',
            ),
            const SizedBox(width: 12),
          ],

          // ============================================
          // TITRE
          // ============================================
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 1),
                  Text(
                    subtitle!,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 11,
                      fontWeight: FontWeight.w400,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),

          // ============================================
          // ACTIONS SUPPLÉMENTAIRES
          // ============================================
          ...?actions,

          // ============================================
          // NOTIFICATIONS
          // ============================================
          if (showNotificationsButton) ...[
            _buildNotificationButton(context),
            const SizedBox(width: 8),
          ],

          // ============================================
          // AVATAR ADMIN
          // ============================================
          _buildAdminProfile(context),
        ],
      ),
    );
  }

  // ============================================
  // BOUTON NOTIFICATIONS
  // ============================================

  Widget _buildNotificationButton(BuildContext context) {
    return Stack(
      children: [
        IconButton(
          onPressed: onNotificationsTap,
          icon: Icon(
            Icons.notifications_outlined,
            size: 22,
            color: Theme.of(context).colorScheme.onSurface,
          ),
          tooltip: 'Notifications',
        ),
        if (notificationCount > 0)
          Positioned(
            top: 6,
            right: 6,
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: AppColors.error,
                shape: BoxShape.circle,
                border: Border.all(color: Theme.of(context).colorScheme.surface, width: 2),
              ),
              constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
              child: Text(
                notificationCount > 99 ? '99+' : '$notificationCount',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ),
      ],
    );
  }

  // ============================================
  // PROFIL ADMIN
  // ============================================

  Widget _buildAdminProfile(BuildContext context) {
    return InkWell(
      onTap: onProfileTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.primaryContainer,
          shape: BoxShape.circle,
        ),
        child: Center(
          child: adminAvatar != null && adminAvatar!.isNotEmpty
              ? ClipOval(
                  child: Image.network(
                    adminAvatar!,
                    width: 34,
                    height: 34,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return _buildInitials(context);
                    },
                  ),
                )
              : _buildInitials(context),
        ),
      ),
    );
  }

  /// Construit les initiales pour l'avatar.
  Widget _buildInitials(BuildContext context) {
    return Text(
      _getInitials(adminName),
      style: TextStyle(
        fontFamily: 'Poppins',
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: Theme.of(context).colorScheme.onPrimaryContainer,
      ),
    );
  }

  /// Extrait les initiales du nom.
  String _getInitials(String name) {
    final parts = name.trim().split(' ').where((part) => part.isNotEmpty);
    final initials = parts
        .take(2)
        .map((part) => part.characters.first.toUpperCase())
        .toList();
    return initials.isEmpty ? 'A' : initials.join();
  }
}
