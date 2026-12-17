import 'package:flutter/material.dart';

/// Référentiel des couleurs de marque et des couleurs sémantiques LogeFacile.
///
/// Les couleurs dépendantes de la luminosité sont exposées par [AppColorSchemes]
/// et les rôles sémantiques par [AppSemanticColors]. Les anciens noms statiques
/// restent disponibles pour préserver la compatibilité des écrans historiques.
abstract final class AppColors {
  // Marque : jaune-orangé LogeFacile.
  static const Color primary = Color(0xFFF4B740);
  static const Color primaryLight = Color(0xFFFFD477);
  static const Color primaryDark = Color(0xFFB7791F);
  static const Color primarySoft = Color(0xFFFFF4D8);

  // Couleurs fonctionnelles.
  static const Color success = Color(0xFF16845B);
  static const Color successLight = Color(0xFFDDF5E9);
  static const Color successDark = Color(0xFF11613F);
  static const Color warning = Color(0xFF79520A);
  static const Color warningLight = Color(0xFFFFF4D8);
  static const Color warningDark = Color(0xFF79520A);
  static const Color error = Color(0xFFD92D20);
  static const Color errorLight = Color(0xFFFEE4E2);
  static const Color errorDark = Color(0xFF912018);
  static const Color promo = Color(0xFFD92D20);
  static const Color promoLight = Color(0xFFFEE4E2);
  static const Color promoDark = Color(0xFF912018);
  static const Color info = Color(0xFF2563A6);
  static const Color infoLight = Color(0xFFEAF2FB);
  static const Color infoDark = Color(0xFF194B7A);

  // Références du thème clair (ne pas utiliser pour peindre un widget sombre).
  static const Color textPrimary = Color(0xFF171717);
  static const Color textSecondary = Color(0xFF666666);
  static const Color textTertiary = Color(0xFF737373);
  static const Color textLight = Color(0xFF737373);
  static const Color textOnPrimary = Color(0xFF171717);
  static const Color textOnSecondary = Color(0xFFFFFFFF);
  static const Color background = Color(0xFFFFFFFF);
  static const Color surface = Color(0xFFF7F7F7);
  static const Color surfaceAlt = Color(0xFFFAFAFA);
  static const Color cream = Color(0xFFFFF9F0);
  static const Color surfaceHover = Color(0xFFF2F2F2);
  static const Color card = Color(0xFFFFFFFF);
  static const Color borderColor = Color(0xFFE7E7E7);
  static const Color borderColorDark = Color(0xFFD1D1D1);

  // Compatibilité des éléments historiques du catalogue.
  static const Color priceColor = Color(0xFF171717);
  static const Color oldPriceColor = Color(0xFF737373);
  static const Color discountColor = error;
  static const Color ratingColor = Color(0xFFB7791F);
  static const Color ratingEmptyColor = Color(0xFFBDBDBD);
  static const Color badgeNewColor = Color(0xFF16845B);
  static const Color badgeBestSellerColor = Color(0xFFF4B740);
  static const Color badgeFeaturedColor = Color(0xFF2563A6);
  static const Color badgePromoColor = error;

  // Statuts : le libellé et l'icône doivent toujours accompagner la couleur.
  static const Color statusPendingBg = Color(0xFFFFF4D8);
  static const Color statusPendingText = Color(0xFF79520A);
  static const Color statusConfirmedBg = Color(0xFFEAF2FB);
  static const Color statusConfirmedText = Color(0xFF194B7A);
  static const Color statusDeliveredBg = Color(0xFFDDF5E9);
  static const Color statusDeliveredText = Color(0xFF11613F);
  static const Color statusCancelledBg = Color(0xFFFEE4E2);
  static const Color statusCancelledText = Color(0xFF912018);
  static const Color statusSpamBg = Color(0xFFF3E8FF);
  static const Color statusSpamText = Color(0xFF6B21A8);
  static const Color statusInactiveBg = Color(0xFFF2F2F2);
  static const Color statusInactiveText = Color(0xFF525252);

  // Dégradés de marque et fonctionnels.
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFFF4B740), Color(0xFFFFD477)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const LinearGradient welcomeGradient = LinearGradient(
    colors: [Color(0xFFFFFFFF), Color(0xFFFFF9F0)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
  static const LinearGradient successGradient = LinearGradient(
    colors: [Color(0xFF16845B), Color(0xFF35A879)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const LinearGradient sidebarGradient = LinearGradient(
    colors: [Color(0xFF292929), Color(0xFF121212)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
  static const LinearGradient promoGradient = LinearGradient(
    colors: [Color(0xFFD92D20), Color(0xFFF4B740)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static List<BoxShadow> get softShadow => [
    BoxShadow(color: const Color(0xFF171717).withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2)),
  ];
  static List<BoxShadow> get mediumShadow => [
    BoxShadow(color: const Color(0xFF171717).withValues(alpha: 0.08), blurRadius: 16, offset: const Offset(0, 4)),
  ];
  static List<BoxShadow> get cardShadow => [
    BoxShadow(color: const Color(0xFF171717).withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 2)),
  ];
  static List<BoxShadow> get elevatedShadow => [
    BoxShadow(color: primary.withValues(alpha: 0.18), blurRadius: 12, offset: const Offset(0, 4)),
  ];

  // Administration : ces références sont compatibles avec les deux modes.
  static const Color adminSidebarBackground = Color(0xFF1E1E1E);
  static const Color adminSidebarActive = Color(0xFF332A18);
  static const Color adminSidebarText = Color(0xFFA3A3A3);
  static const Color adminSidebarTextActive = Color(0xFFFFFFFF);
  static const Color adminAccent = primary;
  static const Color adminLogoutColor = error;
  static const Color adminHeaderBackground = Color(0xFFFFFFFF);
}
