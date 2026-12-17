/// Valeurs RGB pures de l'identité LogeFacile.
///
/// Ce fichier ne dépend pas de Flutter : les entités du domaine peuvent
/// référencer des valeurs hexadécimales sans importer la couche UI.
abstract final class AppColorValues {
  static const int white = 0xFFFFFFFF;
  static const int accent = 0xFFF4B740;
  static const int black = 0xFF171717;
  static const int danger = 0xFFD92D20;

  // Tons neutres.
  static const int textSecondary = 0xFF666666;
  static const int textMuted = 0xFF8A8A8A;
  static const int textLight = 0xFFBDBDBD;
  static const int border = 0xFFE7E7E7;
  static const int borderStrong = 0xFFD1D1D1;
  static const int surfaceMuted = 0xFFF7F7F7;

  // Variantes fonctionnelles.
  static const int accentSoft = 0xFFFFF4D8;
  static const int accentPressed = 0xFFE5A72F;
  static const int dangerSoft = 0xFFFDECEA;

  // Surfaces neutres du mode sombre.
  static const int darkBackground = 0xFF171717;
  static const int darkSurface = 0xFF242424;
  static const int darkBorder = 0xFF3A3A3A;
  static const int darkText = 0xFFF5F5F5;
  static const int darkMuted = 0xFFB3B3B3;
  static const int darkAccentSoft = 0xFF4A3A1C;
  static const int darkDangerSoft = 0xFF4B211E;
  static const int darkDangerText = 0xFFFFDAD6;
}
