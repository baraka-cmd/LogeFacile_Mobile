// ============================================
// ÉCRAN SUPPORT - VERSION PREMIUM
// ============================================
// Centre d'aide avec recherche, catégories,
// FAQs populaires et contact. Design ShopPro.
// ============================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../../routes/app_routes.dart';
import '../providers/support_provider.dart';
import '../widgets/support_option_card.dart';
import '../widgets/faq_card.dart';
import 'dart:async';

class SupportScreen extends StatefulWidget {
  const SupportScreen({super.key});

  @override
  State<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends State<SupportScreen> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  // ============================================
  // CHARGEMENT
  // ============================================

  Future<void> _loadData() async {
    final provider = context.read<SupportProvider>();
    await provider.loadFaqs();
  }

  // ============================================
  // RECHERCHE AVEC DEBOUNCE
  // ============================================

  void _onSearchChanged(String query) {
    if (mounted) setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      final provider = context.read<SupportProvider>();
      if (query.trim().isNotEmpty) {
        provider.searchFaqs(query);
      } else {
        provider.clearSearch();
        provider.loadFaqs();
      }
    });
  }

  IconData _iconForCategory(String? icon) => switch (icon) {
    'search' => Icons.search,
    'phone' => Icons.phone_outlined,
    'home' => Icons.home_outlined,
    'favorite' => Icons.favorite_border,
    'user' => Icons.person_outline,
    _ => Icons.help_outline,
  };

  Widget _safetyTip(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12,
                color: AppColors.textSecondary,
                height: 1.45,
              ),
            ),
          ),
        ],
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
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(
            Icons.arrow_back_ios,
            color: AppColors.textPrimary,
            size: 20,
          ),
        ),
        title: const Text(
          'Aide & Support',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
      ),
      body: Consumer<SupportProvider>(
        builder: (context, provider, child) {
          final authProvider = context.watch<AuthProvider>();
          final isAuthenticated = authProvider.isAuthenticated;
          final isOwner = authProvider.user?.isOwner == true;
          if (provider.isLoading && provider.faqs.isEmpty) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }

          return RefreshIndicator(
            onRefresh: provider.refreshFaqs,
            color: AppColors.primary,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ============================================
                  // TITRE
                  // ============================================
                  const Text(
                    isOwner
                        ? 'Bienvenue dans votre centre d’aide propriétaire'
                        : 'Bienvenue dans le centre d’aide LogeFacile',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),

                  const SizedBox(height: 8),
                  const Text(
                    isOwner
                        ? 'Retrouvez les réponses sur vos annonces, les demandes de visite, les avis et la sécurité de votre compte.'
                        : 'Retrouvez rapidement les réponses à vos questions ou contactez notre équipe si vous avez besoin d’assistance.',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 13,
                      color: AppColors.textSecondary,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 15),

                  // ============================================
                  // BARRE DE RECHERCHE
                  // ============================================
                  Container(
                    height: 48,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.borderColor),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.search,
                          size: 20,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _searchController,
                            onChanged: _onSearchChanged,
                            decoration: const InputDecoration(
                              hintText: 'Rechercher une question...',
                              hintStyle: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 13,
                                color: AppColors.textLight,
                              ),
                              border: InputBorder.none,
                              isDense: true,
                            ),
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 13,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        if (_searchController.text.isNotEmpty)
                          GestureDetector(
                            onTap: () {
                              _searchController.clear();
                              provider.clearSearch();
                              provider.loadFaqs();
                              setState(() {});
                            },
                            child: const Icon(
                              Icons.close,
                              size: 18,
                              color: AppColors.textLight,
                            ),
                          ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 25),

                  // ============================================
                  // CATÉGORIES D'AIDE - SOURCE DE VÉRITÉ BACKEND
                  // ============================================
                  const Text(
                    'BESOIN D’AIDE RAPIDEMENT ?',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textSecondary,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (provider.faqCategories.isEmpty)
                    const Text('Aucune catégorie d’aide n’est disponible pour le moment.')
                  else
                    ...provider.faqCategories.map((category) {
                      return SupportOptionCard(
                        icon: _iconForCategory(category.icon),
                        title: category.name,
                        subtitle: category.description ?? 'Consulter les questions de cette rubrique.',
                        color: AppColors.primary,
                        onTap: () {
                          provider.setFaqFilter(category.id.toString());
                          Navigator.of(context).pushNamed(AppRoutes.faq);
                        },
                      );
                    }),
                  const SizedBox(height: 12),
                  if (isAuthenticated) ...[
                    SupportOptionCard(
                      icon: Icons.support_agent,
                      title: 'Envoyer une demande',
                      subtitle: 'Décrire un problème ou signaler une situation.',
                      color: AppColors.warning,
                      onTap: () => Navigator.of(context).pushNamed(AppRoutes.contactUs),
                    ),
                    SupportOptionCard(
                      icon: Icons.inbox_outlined,
                      title: 'Mes demandes',
                      subtitle: 'Retrouver vos tickets et les réponses de l’assistance.',
                      color: AppColors.info,
                      onTap: () => Navigator.of(context).pushNamed(AppRoutes.myTickets),
                    ),
                  ] else
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.lock_outline),
                        title: const Text('Connectez-vous pour contacter l’assistance'),
                        subtitle: const Text('La création et le suivi des demandes nécessitent un compte.'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.of(context).pushNamed(AppRoutes.login),
                      ),
                    ),
                  const SizedBox(height: 25),


                  // ============================================
                  // QUESTIONS FRÉQUENTES
                  // ============================================
                  if (provider.popularFaqs.isNotEmpty) ...[
                    const Text(
                      'QUESTIONS FRÉQUENTES',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textSecondary,
                        letterSpacing: 1.5,
                      ),
                    ),

                    const SizedBox(height: 10),

                    ...provider.popularFaqs.take(3).map((faq) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: FaqCard(
                          faq: faq,
                          onTap: () {
                            Navigator.of(context).pushNamed(AppRoutes.faq);
                          },
                        ),
                      );
                    }),

                    const SizedBox(height: 5),

                    Center(
                      child: TextButton(
                        onPressed: () {
                          Navigator.of(context).pushNamed(AppRoutes.faq);
                        },
                        child: const Text(
                          'VOIR TOUTES LES FAQ',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ),
                  ],

                  const SizedBox(height: 15),

                  // ============================================
                  // CONTACT
                  // ============================================
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Vous ne trouvez pas la réponse ?',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 5),
                        const Text(
                          'Notre équipe est là pour vous aider.',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 15),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: () {
                              Navigator.of(context).pushNamed(
                                isAuthenticated ? AppRoutes.contactUs : AppRoutes.login,
                              );
                            },
                            icon: const Icon(Icons.chat_outlined, size: 18),
                            label: const Text(
                              'CONTACTER LOGEFACILE',
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              elevation: 0,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 15),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.borderColor),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          isOwner
                              ? 'Conseils de sécurité pour propriétaire'
                              : 'Conseils pour louer en toute sécurité',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _safetyTip(
                          Icons.home_outlined,
                          isOwner
                              ? 'Publiez des photos fidèles et maintenez la disponibilité de chaque logement à jour.'
                              : 'Visitez le logement et vérifiez son état avant tout engagement.',
                        ),
                        _safetyTip(
                          Icons.verified_user_outlined,
                          isOwner
                              ? 'Consultez les demandes dans LogeFacile et confirmez les rendez-vous après vérification des informations utiles.'
                              : 'Vérifiez l’identité et l’autorisation de votre interlocuteur.',
                        ),
                        _safetyTip(
                          Icons.lock_outline,
                          isOwner
                              ? 'Ne partagez jamais vos codes et signalez les demandes de paiement ou comportements suspects.'
                              : 'Ne partagez jamais vos codes et ne versez pas d’argent sans vérification.',
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 30),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
