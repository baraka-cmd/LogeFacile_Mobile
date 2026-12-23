// ============================================
// ÉCRAN DE DÉMARRAGE (SPLASH SCREEN) - VERSION PRO
// ============================================
// Design épuré inspiré des meilleures pratiques :
// - Fond lumineux avec dégradé subtil
// - Logo officiel LogeFacile
// - Animations séquentielles
// - Initialisation en parallèle
// - Redirection intelligente par rôle
// ============================================

// ============================================
// IMPORTS
// ============================================
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../../core/constants/app_colors.dart';
import '../../../../../core/constants/app_constants.dart';
import '../../../../../routes/app_routes.dart';
import '../providers/auth_provider.dart';

// ============================================
// ÉCRAN PRINCIPAL
// ============================================

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

// ============================================
// STATE
// ============================================

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  bool _initialized = false;

  // ============================================
  // CONTRÔLEURS D'ANIMATION
  // ============================================

  late AnimationController _animationController;
  late Animation<double> _logoScaleAnimation;
  late Animation<double> _logoOpacityAnimation;
  late Animation<double> _markRevealAnimation;
  late Animation<double> _wordmarkOpacityAnimation;
  late Animation<Offset> _wordmarkSlideAnimation;
  late Animation<double> _settleAnimation;

  // ============================================
  // INIT
  // ============================================

  @override
  void initState() {
    super.initState();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    _initAnimations(MediaQuery.disableAnimationsOf(context));
    _startSplash();
  }

  // ============================================
  // INITIALISATION DES ANIMATIONS
  // ============================================

  void _initAnimations(bool reduceMotion) {
    _animationController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: reduceMotion ? 1 : 1250),
    );

    _logoScaleAnimation = Tween<double>(begin: 0.78, end: 1).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0, 0.62, curve: Curves.easeOutCubic),
      ),
    );

    _logoOpacityAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0, 0.3, curve: Curves.easeOut),
      ),
    );

    _markRevealAnimation = CurvedAnimation(
      parent: _animationController,
      curve: const Interval(0.12, 0.72, curve: Curves.easeInOutCubic),
    );
    _wordmarkOpacityAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.48, 0.78, curve: Curves.easeOut),
      ),
    );
    _wordmarkSlideAnimation =
        Tween<Offset>(begin: const Offset(0, 0.16), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _animationController,
            curve: const Interval(0.48, 0.82, curve: Curves.easeOutCubic),
          ),
        );
    _settleAnimation = Tween<double>(begin: 0.985, end: 1).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );
  }

  // ============================================
  // SPLASH ET NAVIGATION
  // ============================================

  Future<void> _startSplash() async {
    // ✅ Exécuter l'animation et l'initialisation EN PARALLÈLE
    await Future.wait([
      _animationController.forward().orCancel,
      _initializeAuthWithTimeout(),
    ]);

    if (!mounted) return;

    await _navigateToNextScreen();
  }

  // ============================================
  // INITIALISATION AUTH AVEC TIMEOUT
  // ============================================

  Future<void> _initializeAuthWithTimeout() async {
    final authProvider = context.read<AuthProvider>();

    try {
      // Timeout de 5 secondes maximum pour l'initialisation
      await authProvider.init().timeout(
        const Duration(seconds: 5),
        onTimeout: () {
          debugPrint('⚠️ Splash: Timeout initialisation auth');
        },
      );
    } catch (e) {
      debugPrint('❌ Splash: Erreur initialisation: $e');
      // En cas d'erreur, on continue quand même vers l'onboarding
    }
  }

  // ============================================
  // NAVIGATION INTELLIGENTE
  // ============================================

  Future<void> _navigateToNextScreen() async {
    final authProvider = context.read<AuthProvider>();

    String route;

    if (authProvider.isAuthenticated) {
      // ✅ Utiliser getRedirectRoute() du provider (pas de duplication)
      route = authProvider.getRedirectRoute();
      debugPrint('✅ Splash: Redirection vers $route');
    } else {
      final prefs = await SharedPreferences.getInstance();
      final completedVersion =
          prefs.getInt(AppConstants.onboardingVersionKey) ?? 0;
      if (completedVersion < AppConstants.onboardingVersion) {
        route = AppRoutes.onboarding;
        debugPrint('✅ Splash: Première utilisation → Onboarding');
      } else {
        route = AppRoutes.login;
        debugPrint('✅ Splash: Onboarding déjà terminé → Login');
      }
    }

    if (!mounted) return;

    Navigator.of(context).pushReplacementNamed(route);
  }

  // ============================================
  // DISPOSE
  // ============================================

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  // ============================================
  // BUILD
  // ============================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(color: Color(0xFFF8FAFC)),
        child: SafeArea(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Spacer(flex: 2),

                // ============================================
                // LOGO LOGEFACILE (image officielle)
                // ============================================
                AnimatedBuilder(
                  animation: _animationController,
                  builder: (context, child) => Transform.scale(
                    scale: _logoScaleAnimation.value * _settleAnimation.value,
                    child: Opacity(
                      opacity: _logoOpacityAnimation.value,
                      child: ClipRect(
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          heightFactor:
                              0.68 + _markRevealAnimation.value * 0.32,
                          child: child,
                        ),
                      ),
                    ),
                  ),
                  child: _buildLogo(),
                ),

                const SizedBox(height: 20),

                // ============================================
                // NOM DE L'APPLICATION
                // ============================================
                FadeTransition(
                  opacity: _wordmarkOpacityAnimation,
                  child: SlideTransition(
                    position: _wordmarkSlideAnimation,
                    child: Column(
                      children: [
                        const Text(
                          AppConstants.appName,
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Votre logement, plus simplement',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 13,
                            fontWeight: FontWeight.w400,
                            color: AppColors.textSecondary.withValues(
                              alpha: 0.7,
                            ),
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const Spacer(flex: 3),

                const SizedBox(height: 30),

                // ============================================
                // VERSION DE L'APPLICATION
                // ============================================
                Text(
                  'Version ${AppConstants.appVersion}',
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 10,
                    fontWeight: FontWeight.w400,
                    color: AppColors.textLight,
                  ),
                ),

                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ============================================
  // LOGO (image ou fallback icône)
  // ============================================

  Widget _buildLogo() {
    return Container(
      width: 110,
      height: 110,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(25),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.15),
            blurRadius: 20,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: SvgPicture.asset('assets/images/logefacile_symbol.svg'),
      ),
    );
  }
}
