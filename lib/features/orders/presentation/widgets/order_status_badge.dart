// ============================================
// BADGE DE STATUT DE COMMANDE - VERSION PREMIUM
// ============================================
// Affiche le statut avec couleur, icône et
// point indicateur. Design ShopPro.
// ============================================

import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';

class OrderStatusBadge extends StatelessWidget {
  final String status;
  final bool compact;

  const OrderStatusBadge({
    super.key,
    required this.status,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 12,
        vertical: compact ? 4 : 6,
      ),
      decoration: BoxDecoration(
        color: _getColor().withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: _getColor().withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Point indicateur
          Container(
            width: compact ? 6 : 8,
            height: compact ? 6 : 8,
            decoration: BoxDecoration(
              color: _getColor(),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: _getColor().withValues(alpha: 0.3),
                  blurRadius: 3,
                ),
              ],
            ),
          ),
          SizedBox(width: compact ? 4 : 6),
          // Icône
          Icon(
            _getIcon(),
            size: compact ? 10 : 12,
            color: _getColor(),
          ),
          SizedBox(width: compact ? 3 : 4),
          // Label
          Text(
            _getLabel(),
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: compact ? 9 : 11,
              fontWeight: FontWeight.bold,
              color: _getColor(),
              letterSpacing: compact ? 0.3 : 0.5,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================
  // LABEL DU STATUT
  // ============================================

  String _getLabel() {
    switch (status) {
      case 'pending':
        return 'EN ATTENTE';
      case 'confirmed':
        return 'CONFIRMÉE';
      case 'processing':
        return 'EN PRÉPARATION';
      case 'shipped':
        return 'EXPÉDIÉE';
      case 'partially_shipped':
        return 'EXPÉDITION PARTIELLE';
      case 'partially_delivered':
        return 'LIVRAISON PARTIELLE';
      case 'delivered':
        return 'LIVRÉE';
      case 'cancelled':
        return 'ANNULÉE';
      case 'refunded':
        return 'REMBOURSÉE';
      case 'returned':
        return 'RETOURNÉE';
      default:
        return status.toUpperCase();
    }
  }

  // ============================================
  // COULEUR DU STATUT
  // ============================================

  Color _getColor() {
    switch (status) {
      case 'pending':
        return AppColors.warning;
      case 'confirmed':
        return AppColors.info;
      case 'processing':
        return const Color(AppColors.textSecondary);
      case 'shipped':
        return AppColors.primary;
      case 'partially_shipped':
      case 'partially_delivered':
        return AppColors.warning;
      case 'delivered':
        return AppColors.success;
      case 'cancelled':
        return AppColors.error;
      case 'refunded':
        return AppColors.textSecondary;
      case 'returned':
        return AppColors.textSecondary;
      default:
        return AppColors.textSecondary;
    }
  }

  // ============================================
  // ICÔNE DU STATUT
  // ============================================

  IconData _getIcon() {
    switch (status) {
      case 'pending':
        return Icons.schedule;
      case 'confirmed':
        return Icons.check_circle;
      case 'processing':
        return Icons.settings;
      case 'shipped':
        return Icons.local_shipping_outlined;
      case 'partially_shipped':
      case 'partially_delivered':
        return Icons.local_shipping_outlined;
      case 'delivered':
        return Icons.check_circle;
      case 'cancelled':
        return Icons.cancel;
      case 'refunded':
        return Icons.refresh;
      case 'returned':
        return Icons.undo;
      default:
        return Icons.info_outline;
    }
  }
}