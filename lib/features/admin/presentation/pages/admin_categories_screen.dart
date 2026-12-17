// ============================================
// PAGE : AdminCategoriesScreen
// ============================================
// Écran de gestion des catégories - Design mobile.
// ============================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../routes/app_routes.dart';
import '../../../products/domain/entities/category.dart';
import '../providers/admin_category_provider.dart';
import '../widgets/admin_confirm_dialog.dart';
import '../widgets/admin_empty_state.dart';
import '../widgets/admin_error_state.dart';
import '../widgets/admin_loading_state.dart';
import '../widgets/admin_scaffold.dart';

enum _CategoryFilter { all, active, inactive, featured, subcategories }

class AdminCategoriesScreen extends StatefulWidget {
  const AdminCategoriesScreen({super.key});

  @override
  State<AdminCategoriesScreen> createState() => _AdminCategoriesScreenState();
}

class _AdminCategoriesScreenState extends State<AdminCategoriesScreen> {
  final TextEditingController _searchController = TextEditingController();
  _CategoryFilter _selectedFilter = _CategoryFilter.all;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<AdminCategoryProvider>().loadCategories();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AdminScaffold(
      title: 'Catégories',
      subtitle: 'Gérez vos catégories',
      currentRoute: AppRoutes.adminCategories,
      onNavigate: (route) {
        if (route.isNotEmpty) {
          Navigator.of(context).pushNamed(route);
        }
      },
      onNotificationsTap: () {
        Navigator.of(context).pushNamed(AppRoutes.adminNotifications);
      },
      onLogout: () {},
      floatingActionButton: FloatingActionButton(
        onPressed: _navigateToCreate,
        backgroundColor: Theme.of(context).colorScheme.primary,
        tooltip: 'Ajouter une catégorie',
        child: Icon(Icons.add, color: Theme.of(context).colorScheme.onPrimary),
      ),
      child: _buildContent(context),
    );
  }

  Widget _buildContent(BuildContext context) {
    return Consumer<AdminCategoryProvider>(
      builder: (context, provider, child) {
        if (provider.isLoading) {
          return const SingleChildScrollView(
            padding: EdgeInsets.all(16),
            child: AdminLoadingState(type: AdminLoadingType.list, itemCount: 6),
          );
        }

        if (provider.hasError) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: AdminErrorState(
              message: provider.errorMessage ?? 'Une erreur est survenue.',
              onRetry: provider.loadCategories,
            ),
          );
        }

        final categories = _filteredCategories(provider.categories);
        return RefreshIndicator(
          onRefresh: provider.refreshCategories,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    _buildWelcomeCard(provider.totalCategories),
                    const SizedBox(height: 16),
                    _buildMetrics(context, provider),
                    const SizedBox(height: 16),
                    _buildActivityCard(context, provider),
                    const SizedBox(height: 24),
                    _buildSectionHeading(context, categories.length),
                    const SizedBox(height: 12),
                    _buildSearchField(context),
                    const SizedBox(height: 12),
                    _buildFilters(context),
                    const SizedBox(height: 14),
                  ]),
                ),
              ),
              if (provider.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: AdminEmptyState(
                    icon: Icons.category_outlined,
                    title: 'Aucune catégorie',
                    message:
                        'Créez votre première catégorie pour organiser vos produits.',
                    actionLabel: 'Ajouter une catégorie',
                    onAction: _navigateToCreate,
                  ),
                )
              else if (categories.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _buildNoResults(context),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => _buildCategoryCard(
                        context,
                        categories[index],
                        isDeleting: provider.isDeleting,
                      ),
                      childCount: categories.length,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildWelcomeCard(int categoryCount) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: AppColors.sidebarGradient,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppColors.elevatedShadow,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Votre catalogue, bien organisé',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    height: 1.25,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '$categoryCount ${categoryCount == 1 ? 'catégorie' : 'catégories'} pour structurer vos produits.',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11,
                    height: 1.5,
                    color: Colors.white.withValues(alpha: 0.86),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              Icons.account_tree_outlined,
              size: 27,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetrics(BuildContext context, AdminCategoryProvider provider) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildMetricCard(
                context: context,
                label: 'Toutes',
                value: provider.totalCategories,
                icon: Icons.category_outlined,
                color: Theme.of(context).colorScheme.primary,
                background: Theme.of(context).colorScheme.primaryContainer,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildMetricCard(
                context: context,
                label: 'Actives',
                value: provider.activeCategories,
                icon: Icons.check_circle_outline,
                color: AppColors.successDark,
                background: AppColors.successLight,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildMetricCard(
                context: context,
                label: 'Sous-catégories',
                value: provider.subCategories,
                icon: Icons.subdirectory_arrow_right,
                color: Theme.of(context).colorScheme.onPrimaryContainer,
                background: Theme.of(context).colorScheme.primaryContainer,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildMetricCard(
                context: context,
                label: 'En vedette',
                value: provider.featuredCategories,
                icon: Icons.star_outline_rounded,
                color: AppColors.warningDark,
                background: AppColors.warningLight,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMetricCard({
    required BuildContext context,
    required String label,
    required int value,
    required IconData icon,
    required Color color,
    required Color background,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        boxShadow: AppColors.softShadow,
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, size: 21, color: color),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$value',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    height: 1.1,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActivityCard(BuildContext context, AdminCategoryProvider provider) {
    final total = provider.totalCategories;
    final active = provider.activeCategories;
    final ratio = total == 0 ? 0.0 : active / total;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        boxShadow: AppColors.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Visibilité du catalogue',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ),
              Text(
                '${(ratio * 100).round()}%',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            'Part des catégories actuellement actives',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 10,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 13),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 8,
              backgroundColor: Theme.of(context).colorScheme.surfaceContainerHigh,
              valueColor: const AlwaysStoppedAnimation<Color>(
                AppColors.primary,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _buildLegendDot(AppColors.primary),
              const SizedBox(width: 6),
              Text(
                '$active actives',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 10,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 16),
              _buildLegendDot(Theme.of(context).colorScheme.outlineVariant),
              const SizedBox(width: 6),
              Text(
                '${total - active} inactives',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 10,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLegendDot(Color color) {
    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }

  Widget _buildSectionHeading(BuildContext context, int visibleCount) {
    return Row(
      children: [
        Expanded(
          child: Text(
            'Liste des catégories',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            '$visibleCount résultat${visibleCount == 1 ? '' : 's'}',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.onPrimaryContainer,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSearchField(BuildContext context) {
    return TextField(
      controller: _searchController,
      onChanged: (_) => setState(() {}),
      textInputAction: TextInputAction.search,
      style: TextStyle(
        fontFamily: 'Poppins',
        fontSize: 12,
        color: Theme.of(context).colorScheme.onSurface,
      ),
      decoration: InputDecoration(
        hintText: 'Rechercher une catégorie...',
        hintStyle: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 12,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        prefixIcon: Icon(
          Icons.search_rounded,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          size: 21,
        ),
        suffixIcon: _searchController.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Effacer la recherche',
                onPressed: () {
                  _searchController.clear();
                  setState(() {});
                },
                icon: Icon(Icons.close, size: 18),
              ),
        filled: true,
        fillColor: Theme.of(context).colorScheme.surface,
        contentPadding: const EdgeInsets.symmetric(vertical: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Theme.of(context).colorScheme.primary, width: 1.4),
        ),
      ),
    );
  }

  Widget _buildFilters(BuildContext context) {
    const filters = [
      (_CategoryFilter.all, 'Toutes'),
      (_CategoryFilter.active, 'Actives'),
      (_CategoryFilter.inactive, 'Inactives'),
      (_CategoryFilter.featured, 'Vedette'),
      (_CategoryFilter.subcategories, 'Sous-catégories'),
    ];

    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: filters.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final (filter, label) = filters[index];
          final selected = _selectedFilter == filter;
          return ChoiceChip(
            label: Text(label),
            selected: selected,
            onSelected: (_) => setState(() => _selectedFilter = filter),
            showCheckmark: false,
            labelStyle: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: selected ? Theme.of(context).colorScheme.onPrimary : Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 7),
            side: BorderSide(
              color: selected ? AppColors.primary : Theme.of(context).colorScheme.outlineVariant,
            ),
            backgroundColor: Theme.of(context).colorScheme.surface,
            selectedColor: AppColors.primary,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
            ),
          );
        },
      ),
    );
  }

  Widget _buildCategoryCard(BuildContext context, Category category, {required bool isDeleting}) {
    final productCount = category.effectiveProductsCount;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        boxShadow: AppColors.softShadow,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(17),
        child: InkWell(
          onTap: () => _navigateToEdit(category),
          borderRadius: BorderRadius.circular(17),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _buildCategoryAvatar(context, category),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            category.name.isEmpty ? 'Catégorie' : category.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            category.slug,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 10,
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    PopupMenuButton<String>(
                      tooltip: 'Actions sur la catégorie',
                      enabled: !isDeleting,
                      onSelected: (action) {
                        if (action == 'edit') {
                          _navigateToEdit(category);
                        } else if (action == 'delete') {
                          _confirmDelete(category);
                        }
                      },
                      itemBuilder: (context) => const [
                        PopupMenuItem(
                          value: 'edit',
                          child: ListTile(
                            dense: true,
                            leading: Icon(Icons.edit_outlined, size: 19),
                            title: Text('Modifier'),
                          ),
                        ),
                        PopupMenuItem(
                          value: 'delete',
                          child: ListTile(
                            dense: true,
                            leading: Icon(
                              Icons.delete_outline,
                              size: 19,
                              color: AppColors.error,
                            ),
                            title: Text('Supprimer'),
                          ),
                        ),
                      ],
                      icon: Icon(
                        Icons.more_horiz,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                if (category.description?.isNotEmpty == true) ...[
                  const SizedBox(height: 10),
                  Text(
                    category.description!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 10,
                      height: 1.4,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: [
                    _buildTag(
                      label: category.isActive ? 'Active' : 'Inactive',
                      color: category.isActive
                          ? AppColors.successDark
                          : AppColors.statusInactiveText,
                      background: category.isActive
                          ? AppColors.successLight
                          : AppColors.statusInactiveBg,
                    ),
                    if (category.isFeatured)
                      _buildTag(
                        label: 'En vedette',
                        color: AppColors.warningDark,
                        background: AppColors.warningLight,
                        icon: Icons.star_rounded,
                      ),
                    _buildTag(
                      label: category.parentId == null
                          ? 'Principale'
                          : 'Sous-catégorie',
                      color: Theme.of(context).colorScheme.onPrimaryContainer,
                      background: Theme.of(context).colorScheme.primaryContainer,
                      icon: category.parentId == null
                          ? Icons.account_tree_outlined
                          : Icons.subdirectory_arrow_right,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(height: 1, color: Theme.of(context).colorScheme.outlineVariant),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(
                      Icons.inventory_2_outlined,
                      size: 15,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '$productCount produit${productCount == 1 ? '' : 's'}',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'Position ${category.position}',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 10,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 17,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryAvatar(BuildContext context, Category category) {
    final imageUrl = category.fullImageUrl;
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      clipBehavior: Clip.antiAlias,
      child: imageUrl.isEmpty
          ? Icon(
              Icons.category_outlined,
              size: 23,
              color: Theme.of(context).colorScheme.primary,
            )
          : Image.network(
              imageUrl,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Icon(
                Icons.category_outlined,
                size: 23,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
    );
  }

  Widget _buildTag({
    required String label,
    required Color color,
    required Color background,
    IconData? icon,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 9,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoResults(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: const BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.search_off_rounded,
                color: Theme.of(context).colorScheme.primary,
                size: 27,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Aucun résultat',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              'Essayez un autre mot-clé ou filtre.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 11,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            TextButton(
              onPressed: _clearFilters,
              child: Text('Effacer les filtres'),
            ),
          ],
        ),
      ),
    );
  }

  List<Category> _filteredCategories(List<Category> categories) {
    final query = _searchController.text.trim().toLowerCase();
    return categories.where((category) {
      final matchesQuery =
          query.isEmpty ||
          category.name.toLowerCase().contains(query) ||
          category.slug.toLowerCase().contains(query) ||
          (category.description?.toLowerCase().contains(query) ?? false);
      if (!matchesQuery) return false;

      switch (_selectedFilter) {
        case _CategoryFilter.all:
          return true;
        case _CategoryFilter.active:
          return category.isActive;
        case _CategoryFilter.inactive:
          return !category.isActive;
        case _CategoryFilter.featured:
          return category.isFeatured;
        case _CategoryFilter.subcategories:
          return category.parentId != null;
      }
    }).toList();
  }

  void _clearFilters() {
    _searchController.clear();
    setState(() => _selectedFilter = _CategoryFilter.all);
  }

  void _navigateToCreate() {
    Navigator.of(context).pushNamed(AppRoutes.adminCategoryForm);
  }

  void _navigateToEdit(Category category) {
    Navigator.of(context).pushNamed(
      AppRoutes.adminCategoryForm,
      arguments: {'category_id': category.id},
    );
  }

  Future<void> _confirmDelete(Category category) async {
    final result = await AdminConfirmDialog.show(
      context: context,
      title: 'Supprimer cette catégorie ?',
      message: 'Les produits de cette catégorie seront également affectés.',
      type: AdminDialogType.danger,
      confirmLabel: 'Supprimer',
    );

    if (result != true || !mounted) return;

    final deleted = await context.read<AdminCategoryProvider>().deleteCategory(
      category.id,
    );
    if (deleted && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('« ${category.name} » a été supprimée.')),
      );
    }
  }
}
