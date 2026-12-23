// ============================================
// ÉCRAN DE CONNEXION - VERSION PROFESSIONNELLE
// ============================================
// Design moderne avec :
// - Logo officiel
// - Redirection centralisée par rôle
// - Vérification de connexion Internet
// - Mémorisation du dernier email
// - Messages d'erreur clairs
// ============================================

// ============================================
// IMPORTS
// ============================================

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../../core/constants/app_colors.dart';
import '../../../../../core/utils/validators.dart';
import '../../../../../routes/app_routes.dart';
import '../providers/auth_provider.dart';
import '../widgets/auth_textfield.dart';
import '../widgets/password_textfield.dart';
import '../widgets/social_button.dart';

// ============================================
// ÉCRAN PRINCIPAL
// ============================================

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

// ============================================
// STATE
// ============================================

class _LoginScreenState extends State<LoginScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _rememberMe = false;
  bool _isLoading = false;
  bool _biometricAvailable = false;
  bool _biometricEnabled = false;
  String? _errorMessage;

  // ============================================
  // INIT
  // ============================================

  @override
  void initState() {
    super.initState();
    _loadSavedEmail();
    _loadRememberMe();
    _loadBiometricAvailability();
  }

  Future<void> _loadBiometricAvailability() async {
    final auth = context.read<AuthProvider>();
    final available = await auth.canUseBiometrics;
    final enabled = await auth.isBiometricLoginEnabled;
    if (mounted) {
      setState(() {
        _biometricAvailable = available;
        _biometricEnabled = enabled;
      });
    }
  }

  Future<void> _handleBiometricLogin() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    final auth = context.read<AuthProvider>();
    final error = await auth.loginWithBiometrics();
    if (!mounted) return;
    setState(() => _isLoading = false);
    if (error == null && auth.isAuthenticated) {
      _navigateToDashboard(auth);
    } else if (error != null) {
      setState(() => _errorMessage = error);
    }
  }

  Future<void> _offerBiometricSetup() async {
    if (!_biometricAvailable || _biometricEnabled || !mounted) return;
    final enable = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Connexion biométrique'),
        content: const Text(
          'Souhaitez-vous utiliser la biométrie de cet appareil pour rouvrir votre session LogeFacile ?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Plus tard'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Activer'),
          ),
        ],
      ),
    );
    if (enable != true || !mounted) return;
    try {
      final success = await context.read<AuthProvider>().enableBiometricLogin();
      if (!mounted) return;
      if (success) setState(() => _biometricEnabled = true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            success
                ? 'Connexion biométrique activée.'
                : 'Activation biométrique annulée ou impossible.',
          ),
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Impossible d’activer la connexion biométrique sur cet appareil.',
            ),
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // ============================================
  // CHARGEMENT DES PRÉFÉRENCES
  // ============================================

  /// Charge le dernier email sauvegardé
  Future<void> _loadSavedEmail() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedEmail = prefs.getString('saved_email');
      if (savedEmail != null && savedEmail.isNotEmpty) {
        _emailController.text = savedEmail;
      }
    } catch (e) {
      debugPrint('Erreur chargement email: $e');
    }
  }

  /// Charge la préférence "Se souvenir de moi"
  Future<void> _loadRememberMe() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      setState(() {
        _rememberMe = prefs.getBool('remember_me') ?? false;
      });
    } catch (e) {
      debugPrint('Erreur chargement rememberMe: $e');
    }
  }

  // ============================================
  // SAUVEGARDE DES PRÉFÉRENCES
  // ============================================

  /// Sauvegarde l'email et la préférence
  Future<void> _savePreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_rememberMe) {
        await prefs.setString('saved_email', _emailController.text.trim());
        await prefs.setBool('remember_me', true);
      } else {
        await prefs.remove('saved_email');
        await prefs.setBool('remember_me', false);
      }
    } catch (e) {
      debugPrint('Erreur sauvegarde préférences: $e');
    }
  }

  // ============================================
  // GÉRER LA CONNEXION
  // ============================================

  Future<void> _handleLogin() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final authProvider = context.read<AuthProvider>();

    final success = await authProvider.login(
      email: _emailController.text.trim(),
      password: _passwordController.text,
      rememberMe: _rememberMe,
    );

    if (!mounted) return;

    setState(() => _isLoading = false);

    if (success) {
      await _savePreferences();
      await _offerBiometricSetup();
      _navigateToDashboard(authProvider);
    } else {
      setState(() {
        _errorMessage = authProvider.errorMessage ?? 'Erreur de connexion';
      });
    }
  }

  Future<void> _handleGoogleLogin() async {
    if (_isLoading) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final auth = context.read<AuthProvider>();
    final success = await auth.loginWithGoogle();
    if (!mounted) return;
    setState(() => _isLoading = false);

    if (success) {
      await _offerBiometricSetup();
      if (mounted) _navigateToDashboard(auth);
    } else if (auth.errorMessage != null) {
      setState(() => _errorMessage = auth.errorMessage);
    }
  }

  // ============================================
  // NAVIGATION APRÈS CONNEXION
  // ============================================

  void _navigateToDashboard(AuthProvider authProvider) {
    // 1. Récupérer la route de redirection
    final route = authProvider.getRedirectRoute();

    // 2. Capturer le ScaffoldMessenger avant la navigation
    final messenger = ScaffoldMessenger.of(context);

    // 3. Naviguer D'ABORD (sans attendre le SnackBar)
    Navigator.of(context).pushNamedAndRemoveUntil(route, (route) => false);

    // 4. Afficher le SnackBar APRÈS la navigation
    // Le ScaffoldMessenger est global, donc il s'affichera sur le nouvel écran
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          'Bienvenue ${authProvider.user?.name ?? ""} !',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 13,
            color: Colors.white,
          ),
        ),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(20),
        duration: const Duration(seconds: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  // ============================================
  // BUILD
  // ============================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 25),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ============================================
                // EN-TÊTE
                // ============================================
                Center(
                  child: Column(
                    children: [
                      // Logo (image ou fallback icône)
                      Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          gradient: AppColors.primaryGradient,
                          borderRadius: BorderRadius.circular(22),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.25),
                              blurRadius: 15,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.all(9),
                        child: SvgPicture.asset(
                          'assets/images/logefacile_symbol.svg',
                        ),
                      ),

                      const SizedBox(height: 18),

                      Text(
                        'Bon retour !',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.onSurface,
                          letterSpacing: 0.3,
                        ),
                      ),

                      const SizedBox(height: 8),

                      Text(
                        'Connectez-vous pour continuer',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 13,
                          fontWeight: FontWeight.w400,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 35),

                // ============================================
                // MESSAGE D'ERREUR
                // ============================================
                if (_errorMessage != null) ...[
                  _buildErrorBox(),
                  const SizedBox(height: 18),
                ],

                // ============================================
                // CHAMP EMAIL
                // ============================================
                AuthTextField(
                  controller: _emailController,
                  label: 'Adresse email',
                  hint: 'exemple@email.com',
                  icon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email],
                  textCapitalization: TextCapitalization.none,
                  validator: Validators.validateEmail,
                ),

                // ============================================
                // CHAMP MOT DE PASSE
                // ============================================
                PasswordTextField(
                  controller: _passwordController,
                  label: 'Mot de passe',
                  hint: 'Entrez votre mot de passe',
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _handleLogin(),
                  validator: Validators.validatePassword,
                ),

                // ============================================
                // SE SOUVENIR + MOT DE PASSE OUBLIÉ
                // ============================================
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Se souvenir de moi
                    InkWell(
                      onTap: () {
                        setState(() {
                          _rememberMe = !_rememberMe;
                        });
                      },
                      borderRadius: BorderRadius.circular(6),
                      child: Row(
                        children: [
                          Icon(
                            _rememberMe
                                ? Icons.check_circle
                                : Icons.circle_outlined,
                            size: 20,
                            color: _rememberMe
                                ? AppColors.primary
                                : AppColors.textTertiary,
                          ),
                          const SizedBox(width: 7),
                          Text(
                            'Se souvenir',
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Mot de passe oublié
                    GestureDetector(
                      onTap: () {
                        Navigator.of(
                          context,
                        ).pushNamed(AppRoutes.forgotPassword);
                      },
                      child: Text(
                        'Mot de passe oublié ?',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryDark,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 28),

                // ============================================
                // BOUTON CONNEXION
                // ============================================
                ElevatedButton(
                  onPressed: _isLoading ? null : _handleLogin,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Theme.of(context).colorScheme.onPrimary,
                    minimumSize: const Size(double.infinity, 52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 3,
                    shadowColor: AppColors.primary.withValues(alpha: 0.3),
                    disabledBackgroundColor: AppColors.primary.withValues(
                      alpha: 0.5,
                    ),
                  ),
                  child: _isLoading
                      ? SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            color: Theme.of(context).colorScheme.onPrimary,
                            strokeWidth: 2.5,
                          ),
                        )
                      : Text(
                          'SE CONNECTER',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1,
                          ),
                        ),
                ),

                if (_biometricAvailable && _biometricEnabled) ...[
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _isLoading ? null : _handleBiometricLogin,
                    icon: const Icon(Icons.fingerprint),
                    label: const Text('Continuer avec la biométrie'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 50),
                    ),
                  ),
                ],

                const SizedBox(height: 25),

                // ============================================
                // SÉPARATEUR
                // ============================================
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 1,
                        color: Theme.of(context).colorScheme.outlineVariant,
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        'ou continuer avec',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Container(
                        height: 1,
                        color: Theme.of(context).colorScheme.outlineVariant,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                // ============================================
                // BOUTONS SOCIAUX
                // ============================================
                Row(
                  children: [
                    Expanded(
                      child: SocialButton.google(
                        onPressed: _handleGoogleLogin,
                        isLoading: _isLoading,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: SocialButton.facebook()),
                    const SizedBox(width: 10),
                    Expanded(child: SocialButton.apple()),
                  ],
                ),

                const SizedBox(height: 25),

                // ============================================
                // LIEN INSCRIPTION
                // ============================================
                Center(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Pas de compte ? ',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 13,
                          fontWeight: FontWeight.w400,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          Navigator.of(
                            context,
                          ).pushReplacementNamed(AppRoutes.register);
                        },
                        child: Text(
                          'S\'inscrire',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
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

  /// Boîte d'erreur élégante
  Widget _buildErrorBox() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.errorLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.error.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: AppColors.error, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _errorMessage!,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.errorDark,
              ),
            ),
          ),
          GestureDetector(
            onTap: () {
              setState(() {
                _errorMessage = null;
              });
            },
            child: Icon(Icons.close, color: AppColors.error, size: 16),
          ),
        ],
      ),
    );
  }
}
