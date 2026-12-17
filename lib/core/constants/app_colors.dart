import 'package:flutter/material.dart';

import 'app_color_values.dart';

/// Source unique de vérité des couleurs de l'interface LogeFacile.
///
/// Identité de marque : blanc, jaune-orangé, noir profond et rouge destructif.
/// Les autres tokens sont des nuances neutres ou des états tonals de ces rôles.
abstract final class AppColors {
  // Identité de marque.
  static const Color white = Color(AppColorValues.white);
  static const Color accent = Color(AppColorValues.accent);
  static const Color black = Color(AppColorValues.black);
  static const Color danger = Color(AppColorValues.danger);

  // Nuances neutres et surfaces.
  static const Color textSecondary = Color(AppColorValues.textSecondary);
  static const Color textMuted = Color(AppColorValues.textMuted);
  static const Color textLight = Color(AppColorValues.textLight);
  static const Color border = Color(AppColorValues.border);
  static const Color borderStrong = Color(AppColorValues.borderStrong);
  static const Color surfaceMuted = Color(AppColorValues.surfaceMuted);
  static const Color disabled = textLight;

  // Variantes tonales.
  static const Color accentSoft = Color(AppColorValues.accentSoft);
  static const Color accentPressed = Color(AppColorValues.accentPressed);
  static const Color dangerSoft = Color(AppColorValues.dangerSoft);

  // Mode sombre : nuances neutres.
  static const Color darkBackground = Color(AppColorValues.darkBackground);
  static const Color darkSurface = Color(AppColorValues.darkSurface);
  static const Color darkBorder = Color(AppColorValues.darkBorder);
  static const Color darkText = Color(AppColorValues.darkText);
  static const Color darkMuted = Color(AppColorValues.darkMuted);
  static const Color darkAccentSoft = Color(AppColorValues.darkAccentSoft);
  static const Color darkDangerSoft = Color(AppColorValues.darkDangerSoft);
  static const Color darkDangerText = Color(AppColorValues.darkDangerText);

  // Surfaces et textes.
  static const Color background = white;
  static const Color surface = white;
  static const Color surfaceAlt = surfaceMuted;
  static const Color surfaceHover = surfaceMuted;
  static const Color card = white;
  static const Color cream = accentSoft;
  static const Color textPrimary = black;
  static const Color textTertiary = textMuted;
  static const Color textOnPrimary = black;
  static const Color textOnSecondary = black;
  static const Color textOnAccent = black;
  static const Color textOnDanger = white;
  static const Color borderColor = border;
  static const Color borderColorDark = borderStrong;

  // Actions et navigation.
  static const Color primaryAction = accent;
  static const Color destructiveAction = danger;
  static const Color navigationActive = accent;
  static const Color navigationInactive = textMuted;

  // Tokens sémantiques de compatibilité pendant la migration des écrans.
  // Ils partagent les quatre couleurs de marque et les tons neutres.
  static const Color primary = accent;
  static const Color primaryLight = accentPressed;
  static const Color primaryDark = black;
  static const Color primarySoft = accentSoft;
  static const Color success = textSecondary;
  static const Color successLight = surfaceMuted;
  static const Color successDark = black;
  static const Color warning = accent;
  static const Color warningLight = accentSoft;
  static const Color warningDark = accentPressed;
  static const Color error = danger;
  static const Color errorLight = dangerSoft;
  static const Color errorDark = danger;
  static const Color promo = accent;
  static const Color promoLight = accentSoft;
  static const Color promoDark = accentPressed;
  static const Color info = textSecondary;
  static const Color infoLight = surfaceMuted;
  static const Color infoDark = black;

  // Clés historiques encore référencées par des composants existants.
  static const Color priceColor = black;
  static const Color oldPriceColor = textMuted;
  static const Color discountColor = accentPressed;
  static const Color ratingColor = accent;
  static const Color ratingEmptyColor = border;
  static const Color badgeNewColor = accent;
  static const Color badgeBestSellerColor = accent;
  static const Color badgeFeaturedColor = accent;
  static const Color badgePromoColor = accent;

  // États métier : neutres par défaut, rouge réservé au danger réel.
  static const Color statusPendingBg = accentSoft;
  static const Color statusPendingText = black;
  static const Color statusConfirmedBg = surfaceMuted;
  static const Color statusConfirmedText = black;
  static const Color statusDeliveredBg = surfaceMuted;
  static const Color statusDeliveredText = black;
  static const Color statusCancelledBg = surfaceMuted;
  static const Color statusCancelledText = textSecondary;
  static const Color statusSpamBg = surfaceMuted;
  static const Color statusSpamText = textSecondary;
  static const Color statusInactiveBg = surfaceMuted;
  static const Color statusInactiveText = textMuted;

  // Gradients historiques ramenés aux nuances de la palette LogeFacile.
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [accent, accentPressed],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const LinearGradient welcomeGradient = LinearGradient(
    colors: [white, surfaceMuted],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
  static const LinearGradient successGradient = LinearGradient(
    colors: [surfaceMuted, border],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const LinearGradient sidebarGradient = LinearGradient(
    colors: [black, darkSurface],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
  static const LinearGradient promoGradient = LinearGradient(
    colors: [accent, accentPressed],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // Ombres neutres.
  static List<BoxShadow> get softShadow => [
    BoxShadow(color: black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2)),
  ];
  static List<BoxShadow> get mediumShadow => [
    BoxShadow(color: black.withValues(alpha: 0.08), blurRadius: 16, offset: const Offset(0, 4)),
  ];
  static List<BoxShadow> get cardShadow => [
    BoxShadow(color: black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 2)),
  ];
  static List<BoxShadow> get elevatedShadow => [
    BoxShadow(color: black.withValues(alpha: 0.12), blurRadius: 12, offset: const Offset(0, 4)),
  ];

  // Administration : même identité que propriétaire et locataire.
  static const Color adminSidebarBackground = black;
  static const Color adminSidebarActive = darkSurface;
  static const Color adminSidebarText = textMuted;
  static const Color adminSidebarTextActive = white;
  static const Color adminAccent = accent;
  static const Color adminLogoutColor = danger;
  static const Color adminHeaderBackground = white;
}
