import 'package:flutter/material.dart';

/// Source unique de vérité pour l'identité visuelle de LogeFacile.
///
/// Les seules couleurs de marque sont le blanc, l'accent jaune-orangé,
/// le noir profond et le rouge destructif. Les autres tokens sont des
/// nuances neutres ou des rôles sémantiques dérivés de cette palette.
abstract final class AppColors {
  // Identité de marque.
  static const Color white = Color(0xFFFFFFFF);
  static const Color accent = Color(0xFFF4B740);
  static const Color black = Color(0xFF171717);
  static const Color danger = Color(0xFFD92D20);

  // Nuances neutres.
  static const Color textSecondary = Color(0xFF666666);
  static const Color textMuted = Color(0xFF8A8A8A);
  static const Color textLight = Color(0xFFBDBDBD);
  static const Color border = Color(0xFFE7E7E7);
  static const Color borderStrong = Color(0xFFD1D1D1);
  static const Color surfaceMuted = Color(0xFFF7F7F7);
  static const Color disabled = Color(0xFFBDBDBD);

  // États tonals de l'accent et du danger.
  static const Color accentSoft = Color(0xFFFFF4D8);
  static const Color accentPressed = Color(0xFFE5A72F);
  static const Color dangerSoft = Color(0xFFFDECEA);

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

  // Actions et éléments interactifs.
  static const Color primaryAction = accent;
  static const Color destructiveAction = danger;
  static const Color navigationActive = accent;
  static const Color navigationInactive = textMuted;

  // Tokens sémantiques conservés pour migrer progressivement les écrans
  // historiques sans casser leurs contrats d'API internes.
  // Ils ne réintroduisent aucune couleur de marque supplémentaire.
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

  // Anciennes clés de présentation encore référencées par certains widgets.
  // Elles pointent toutes vers les tokens LogeFacile, jamais vers l'ancienne
  // palette e-commerce multicolore.
  static const Color priceColor = black;
  static const Color oldPriceColor = textMuted;
  static const Color discountColor = accentPressed;
  static const Color ratingColor = accent;
  static const Color ratingEmptyColor = border;
  static const Color badgeNewColor = accent;
  static const Color badgeBestSellerColor = accent;
  static const Color badgeFeaturedColor = accent;
  static const Color badgePromoColor = accent;

  // Statuts métier : neutres par défaut. Le rouge reste réservé aux erreurs
  // réelles et aux actions destructives, pas à un état métier ordinaire.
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

  // Gradients historiques ramenés à des variations de la palette officielle.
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
    colors: [black, Color(0xFF303030)],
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

  // Administration : même identité que le reste de l'application.
  static const Color adminSidebarBackground = black;
  static const Color adminSidebarActive = Color(0xFF303030);
  static const Color adminSidebarText = textMuted;
  static const Color adminSidebarTextActive = white;
  static const Color adminAccent = accent;
  static const Color adminLogoutColor = danger;
  static const Color adminHeaderBackground = white;
}
