// ============================================
// WIDGET : OnboardingSlide
// ============================================
// Design inspiré des grandes applications (Food Express, Airbnb).
// Structure millimétrée :
// - Illustration centrée sans forme décorative
// - Titre en gros caractères gras
// - Sous-titre gris fin
// - Espacement généreux
// ============================================

// ============================================
// IMPORTS
// ============================================

import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../data/models/onboarding_model.dart';

// ============================================
// WIDGET PRINCIPAL
// ============================================

class OnboardingSlide extends StatelessWidget {
  final OnboardingModel model;

  const OnboardingSlide({super.key, required this.model});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: SafeArea(
        child: Column(
          children: [
            // ============================================
            // ZONE D'ILLUSTRATION (taille adaptée à l'espace disponible)
            // ============================================
            Expanded(
              flex: 5,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: _buildIllustration(),
                ),
              ),
            ),

            // ============================================
            // ZONE TEXTUELLE (20-25% de l'écran)
            // ============================================
            Expanded(
              flex: 3,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 35),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // ============================================
                    // TITRE (gros, gras, très lisible)
                    // ============================================
                    Text(
                      model.title,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.onSurface,
                        height: 1.25,
                        letterSpacing: 0.3,
                      ),
                    ),

                    const SizedBox(height: 12),

                    // ============================================
                    // DESCRIPTION (fine, grise)
                    // ============================================
                    Text(
                      model.description,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================
  // ILLUSTRATION CENTRÉE
  // ============================================

  Widget _buildIllustration() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final imageSize = math.min(
          math.min(constraints.maxWidth, constraints.maxHeight),
          400.0,
        );

        return Image.asset(
          model.imagePath,
          width: imageSize,
          height: imageSize,
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) {
            return Icon(
              Icons.home_work_outlined,
              size: 80,
              color: model.accentColor,
            );
          },
        );
      },
    );
  }
}
