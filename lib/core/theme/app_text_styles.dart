import 'package:flutter/material.dart';

/// Styles partagés sans couleur forcée : la couleur du texte est héritée du
/// thème courant, ce qui évite les textes noirs figés en mode sombre.
abstract final class AppTextStyles {
  static const TextStyle title = TextStyle(
    fontFamily: 'Poppins', fontSize: 22, fontWeight: FontWeight.w700,
  );
  static const TextStyle sectionTitle = TextStyle(
    fontFamily: 'Poppins', fontSize: 16, fontWeight: FontWeight.w600,
  );
  static const TextStyle body = TextStyle(
    fontFamily: 'Poppins', fontSize: 14,
  );
  static const TextStyle caption = TextStyle(
    fontFamily: 'Poppins', fontSize: 12,
  );
}
