// ============================================
// WIDGET : AdminStatCard
// ============================================
// Carte statistique du dashboard admin.
// Design moderne avec icône dans un cercle coloré.
//
// Structure :
// - Icône dans un cercle en haut à droite
// - Valeur principale en grand
// - Label descriptif
// - Variation (hausse/baisse) en bas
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

/// Carte statistique du tableau de bord.
///
/// Affiche :
/// - Une icône dans un cercle coloré
/// - La valeur principale en grand
/// - Le label descriptif
/// - La variation avec flèche (hausse/baisse)
class AdminStatCard extends StatelessWidget {
  // ============================================
  // PROPRIÉTÉS
  // ============================================

  /// Libellé de la statistique (ex: "Revenu Total")
  final String label;

  /// Valeur à afficher (ex: "12 500 000 FCFA")
  final String value;

  /// Icône à afficher
  final IconData icon;

  /// Couleur du cercle d'icône
  final Color iconBackgroundColor;

  /// Couleur de l'icône
  final Color iconColor;

  /// Variation en pourcentage (ex: 15.2 pour +15.2%)
  final double? variation;

  /// Vrai si la variation est positive
  final bool isPositiveVariation;

  /// Texte de la variation (ex: "vs hier")
  final String? variationLabel;

  /// Callback quand on clique sur la carte
  final VoidCallback? onTap;

  // ============================================
  // CONSTRUCTEUR
  // ============================================

  const AdminStatCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.iconBackgroundColor = const Color(0xFFFEF3C7),
    this.iconColor = AppColors.warning,
    this.variation,
    this.isPositiveVariation = true,
    this.variationLabel,
    this.onTap,
  });

  // ============================================
  // BUILD
  // ============================================

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeOutCubic,
      builder: (context, progress, child) => Opacity(
        opacity: progress,
        child: Transform.translate(
          offset: Offset(0, 8 * (1 - progress)),
          child: child,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
              boxShadow: AppColors.cardShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: iconBackgroundColor == const Color(0xFFFEF3C7)
                            ? Theme.of(context).colorScheme.primaryContainer
                            : iconBackgroundColor,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Icon(
                        icon,
                        size: 21,
                        color: iconColor == AppColors.warning
                            ? Theme.of(context).colorScheme.onPrimaryContainer
                            : iconColor,
                      ),
                    ),
                    if (variation != null) _buildVariationBadge(),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      value,
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: Theme.of(context).colorScheme.onSurface,
                        height: 1.15,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (variationLabel != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    variationLabel!,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 10,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ============================================
  // WIDGETS INTERNES
  // ============================================

  /// Construit le badge de variation en haut à droite.
  Widget _buildVariationBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isPositiveVariation
            ? AppColors.successLight
            : AppColors.errorLight,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        children: [
          Icon(
            isPositiveVariation ? Icons.arrow_upward : Icons.arrow_downward,
            size: 12,
            color: isPositiveVariation ? AppColors.successDark : AppColors.errorDark,
          ),
          const SizedBox(width: 2),
          Text(
            '${variation!.toStringAsFixed(1)}%',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: isPositiveVariation ? AppColors.successDark : AppColors.errorDark,
            ),
          ),
        ],
      ),
    );
  }
}