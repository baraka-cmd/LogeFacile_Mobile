// ============================================
// ÉCRAN FAQ - VERSION PREMIUM
// ============================================
// Affiche les questions fréquentes avec filtres
// par catégorie et recherche. Design LogeFacile.
// ============================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../../core/constants/app_colors.dart';
import '../../../../../core/widgets/app_state_widgets.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../providers/support_provider.dart';
import '../widgets/faq_card.dart';
import 'dart:async';

class FaqScreen extends StatefulWidget {
  const FaqScreen({super.key});

  @override
  State<FaqScreen> createState() => _FaqScreenState();
}

class _FaqScreenState extends State<FaqScreen> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadFaqs();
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

  Future<void> _loadFaqs() async {
    final provider = context.read<SupportProvider>();
    await provider.loadFaqs();
  }

  // ============================================
  // RECHERCHE
  // ============================================

  void _onSearchChanged(String query) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      final provider = context.read<SupportProvider>();
      if (query.trim().isNotEmpty) {
        provider.searchFaqs(query);
      } else {
        provider.clearSearch();
        provider.loadFaqs();
      }
    });
  }

  // ============================================
  // BUILD
  // ============================================

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: Icon(
            Icons.arrow_back_ios,
            color: theme.colorScheme.onSurface,
            size: 20,
          ),
        ),
        title: const Text('Aide et questions fréquentes'),
      ),
      body: Consumer<SupportProvider>(
        builder: (context, provider, child) {
          final isAuthenticated = context.watch<AuthProvider>().isAuthenticated;
          if (provider.isLoading && provider.faqs.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          if (provider.hasError && provider.faqs.isEmpty) {
            return AppErrorState(
              message: provider.errorMessage ?? 'Chargement impossible.',
              onRetry: provider.loadFaqs,
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ============================================
              // BARRE DE RECHERCHE
              // ============================================
              Padding(
                padding: const EdgeInsets.all(20),
                child: Container(
                  height: 48,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: theme.colorScheme.outlineVariant),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.search,
                        size: 20,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          onChanged: _onSearchChanged,
                          decoration: InputDecoration(
                            hintText: 'Rechercher dans les questions...',
                            hintStyle: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 13,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                            border: InputBorder.none,
                            isDense: true,
                          ),
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 13,
                            color: theme.colorScheme.onSurface,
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
                          child: Icon(
                            Icons.close,
                            size: 18,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
              ),

              if (provider.isCacheStale)
                MaterialBanner(
                  content: Text(
                    provider.errorMessage ??
                        'Connexion indisponible : affichage du contenu enregistré.',
                  ),
                  leading: const Icon(Icons.cloud_off_outlined),
                  actions: [
                    TextButton(
                      onPressed: provider.refreshFaqs,
                      child: const Text('Réessayer'),
                    ),
                  ],
                ),

              // ============================================
              // CHIPS DE CATÉGORIES
              // ============================================
              SizedBox(
                height: 48,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  children: [
                    _buildCategoryChip(
                      label: 'Toutes',
                      isSelected: provider.currentFaqFilter == 'all',
                      onTap: () {
                        provider.clearFaqFilter();
                      },
                    ),
                    ...provider.faqCategories.map((category) {
                      return Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: _buildCategoryChip(
                          label: category.name,
                          isSelected:
                              provider.currentFaqFilter ==
                              category.id.toString(),
                          onTap: () {
                            provider.setFaqFilter(category.id.toString());
                          },
                        ),
                      );
                    }),
                  ],
                ),
              ),

              const SizedBox(height: 15),

              // ============================================
              // LISTE DES FAQS
              // ============================================
              Expanded(
                child: provider.filteredFaqs.isEmpty
                    ? _buildEmptyState()
                    : RefreshIndicator(
                        onRefresh: provider.refreshFaqs,
                        color: AppColors.primary,
                        child: ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          itemCount: provider.filteredFaqs.length,
                          itemBuilder: (context, index) {
                            final faq = provider.filteredFaqs[index];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: FaqCard(
                                faq: faq,
                                onHelpful: isAuthenticated && !faq.hasVoted
                                    ? () => provider.markFaqHelpful(faq.id)
                                    : null,
                              ),
                            );
                          },
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  // ============================================
  // CHIP DE CATÉGORIE
  // ============================================

  Widget _buildCategoryChip({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final colors = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? colors.primary : colors.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? colors.primary : colors.outlineVariant,
            width: 1.5,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected ? colors.onPrimary : colors.onSurface,
          ),
        ),
      ),
    );
  }

  // ============================================
  // ÉTAT VIDE
  // ============================================

  Widget _buildEmptyState() {
    final colors = Theme.of(context).colorScheme;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: colors.primary.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.help_outline,
              size: 40,
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Aucune question trouvée',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: colors.onSurface,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'Essayez avec d\'autres mots-clés',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 13,
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
