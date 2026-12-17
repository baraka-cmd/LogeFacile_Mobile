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
        color: AppColors.background,
        border: const Border(
          bottom: BorderSide(color: AppColors.borderColor, width: 0.7),
        ),
      ),
      child: Row(
        children: [
          // ============================================
          // BOUTON HAMBURGER
          // ============================================
          IconButton(
            onPressed: onMenuTap ?? () => Scaffold.of(context).openDrawer(),
            style: IconButton.styleFrom(
              backgroundColor: AppColors.surface,
              foregroundColor: AppColors.textPrimary,
              fixedSize: const Size(42, 42),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: const Icon(Icons.menu_rounded, size: 22),
            tooltip: 'Menu',
          ),

          const SizedBox(width: 12),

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
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 1),
                  Text(
                    subtitle!,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 11,
                      fontWeight: FontWeight.w400,
                      color: AppColors.textSecondary,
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
          _buildNotificationButton(),

          const SizedBox(width: 8),

          // ============================================
          // AVATAR ADMIN
          // ============================================
          _buildAdminProfile(),
        ],
      ),
    );
  }

  // ============================================
  // BOUTON NOTIFICATIONS
  // ============================================

  Widget _buildNotificationButton() {
    return Stack(
      children: [
        IconButton(
          onPressed: onNotificationsTap,
          icon: const Icon(
            Icons.notifications_outlined,
            size: 22,
            color: AppColors.textPrimary,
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
                color: AppColors.accent,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.background, width: 2),
              ),
              constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
              child: Text(
                notificationCount > 99 ? '99+' : '$notificationCount',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                  color: AppColors.black,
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

  Widget _buildAdminProfile() {
    return InkWell(
      onTap: onProfileTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: AppColors.primarySoft,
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
                      return _buildInitials();
                    },
                  ),
                )
              : _buildInitials(),
        ),
      ),
    );
  }

  /// Construit les initiales pour l'avatar.
  Widget _buildInitials() {
    return Text(
      _getInitials(adminName),
      style: const TextStyle(
        fontFamily: 'Poppins',
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: AppColors.primary,
      ),
    );
  }

  /// Extrait les initiales du nom.
  String _getInitials(String name) {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return parts.first.isNotEmpty ? parts.first[0].toUpperCase() : 'A';
  }
}
