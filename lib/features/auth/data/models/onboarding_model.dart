// ============================================
// MODÈLE POUR LES SLIDES D'ONBOARDING
// ============================================
// Design inspiré des grandes applications (Food Express, Airbnb).
// Chaque slide contient :
// - Une grande illustration
// - Un fond organique (blob) aux couleurs pastel
// - Un titre court et percutant
// - Une description brève
// ============================================

// ============================================
// IMPORTS
// ============================================

import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';

// ============================================
// MODÈLE PRINCIPAL
// ============================================

class OnboardingModel {
  // ============================================
  // PROPRIÉTÉS
  // ============================================

  /// Chemin de l'image d'illustration (grande, format large)
  final String imagePath;

  /// Titre court et percutant
  final String title;

  /// Description brève (1-2 lignes max)
  final String description;

  /// Couleur d'accent (pour le dot actif et les détails)
  final Color accentColor;

  // ============================================
  // CONSTRUCTEUR
  // ============================================

  const OnboardingModel({
    required this.imagePath,
    required this.title,
    required this.description,
    required this.accentColor,
  });

  // ============================================
  // SLIDES D'ONBOARDING (4 slides)
  // ============================================

  static List<OnboardingModel> get slides => [
    // ============================================
    // SLIDE 1 : Trouver un logement
    // ============================================
    const OnboardingModel(
      imagePath: 'assets/images/onboarding/shopping-multiple-stores.png',
      title: 'Trouvez votre\nlogement',
      description: 'Découvrez les logements disponibles dans votre quartier.',
      accentColor: AppColors.accent,
    ),

    // ============================================
    // SLIDE 2 : Garder ses favoris
    // ============================================
    const OnboardingModel(
      imagePath: 'assets/images/onboarding/wishlist-favorites.png',
      title: 'Affinez votre\nrecherche',
      description:
          'Filtrez selon le quartier, le loyer et le nombre de chambres.',
      accentColor: AppColors.accent,
    ),

    // ============================================
    // SLIDE 3 : Trouver le bon produit
    // ============================================
    const OnboardingModel(
      imagePath: 'assets/images/onboarding/product-discovery.png',
      title: 'Gardez vos logements\nfavoris',
      description: 'Retrouvez facilement les annonces qui vous intéressent.',
      accentColor: AppColors.accent,
    ),

    // ============================================
    // SLIDE 4 : Suivre sa livraison
    // ============================================
    const OnboardingModel(
      imagePath: 'assets/images/onboarding/delivery-tracking.png',
      title: 'Publiez votre\nlogement',
      description:
          'Présentez votre logement et gérez vos annonces depuis votre espace.',
      accentColor: AppColors.accent,
    ),
  ];
}
