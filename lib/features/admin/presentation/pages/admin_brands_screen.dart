import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:logefacile/core/constants/app_colors.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../routes/app_routes.dart';
import '../../../products/domain/entities/brand.dart';
import '../providers/admin_brand_provider.dart';
import '../widgets/admin_confirm_dialog.dart';
import '../widgets/admin_empty_state.dart';
import '../widgets/admin_error_state.dart';
import '../widgets/admin_loading_state.dart';
import '../widgets/admin_scaffold.dart';
import '../widgets/admin_stat_card.dart';

enum _BrandFilter { all, active, featured }

enum _BrandAction { edit, delete }

class AdminBrandsScreen extends StatefulWidget {
  const AdminBrandsScreen({super.key});

  @override
  State<AdminBrandsScreen> createState() => _AdminBrandsScreenState();
}

class _AdminBrandsScreenState extends State<AdminBrandsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  _BrandFilter _filter = _BrandFilter.all;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AdminBrandProvider>().loadBrands();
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
      title: 'Marques',
      subtitle: 'Gérez vos marques',
      currentRoute: AppRoutes.adminBrands,
      onNavigate: (route) {
        if (route.isNotEmpty) Navigator.of(context).pushNamed(route);
      },
      onNotificationsTap: () {
        Navigator.of(context).pushNamed(AppRoutes.adminNotifications);
      },
      onLogout: () {},
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _navigateToCreate,
        backgroundColor: AppColors.adminAccent,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Ajouter'),
      ),
      child: _buildContent(),
    );
  }

  Widget _buildContent() {
    return Consumer<AdminBrandProvider>(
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
              onRetry: provider.loadBrands,
            ),
          );
        }

        final brands = _filteredBrands(provider.brands);

        return LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 900 ? 4 : 2;
            final statWidth =
                (constraints.maxWidth - 12 * (columns - 1)) / columns;
            final brandWidth = constraints.maxWidth >= 900
                ? (constraints.maxWidth - 16) / 2
                : constraints.maxWidth;

            return RefreshIndicator(
              onRefresh: provider.refreshBrands,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildIntro(),
                    const SizedBox(height: 18),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        SizedBox(
                          width: statWidth,
                          child: AdminStatCard(
                            label: 'Marques au total',
                            value: '${provider.totalBrands}',
                            icon: Icons.storefront_outlined,
                            iconBackgroundColor: AppColors.primarySoft,
                            iconColor: AppColors.primary,
                            variationLabel: 'dans votre catalogue',
                            onTap: () => _setFilter(_BrandFilter.all),
                          ),
                        ),
                        SizedBox(
                          width: statWidth,
                          child: AdminStatCard(
                            label: 'Marques actives',
                            value: '${provider.activeBrands}',
                            icon: Icons.check_circle_outline,
                            iconBackgroundColor: AppColors.successLight,
                            iconColor: AppColors.successDark,
                            variationLabel: 'visibles en boutique',
                            onTap: () => _setFilter(_BrandFilter.active),
                          ),
                        ),
                        SizedBox(
                          width: statWidth,
                          child: AdminStatCard(
                            label: 'À la une',
                            value: '${provider.featuredBrands}',
                            icon: Icons.auto_awesome_outlined,
                            iconBackgroundColor: AppColors.warningLight,
                            iconColor: AppColors.warningDark,
                            variationLabel: 'mises en avant',
                            onTap: () => _setFilter(_BrandFilter.featured),
                          ),
                        ),
                        SizedBox(
                          width: statWidth,
                          child: AdminStatCard(
                            label: 'Note moyenne',
                            value: provider.averageRating.toStringAsFixed(1),
                            icon: Icons.star_outline_rounded,
                            iconBackgroundColor: const Color(0xFFFFF3D6),
                            iconColor: AppColors.warning,
                            variationLabel: 'sur 5 étoiles',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    _buildProductsChart(provider.brands),
                    const SizedBox(height: 22),
                    _buildBrandSection(provider, brands, brandWidth),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildIntro() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primaryDark, Color(AppColors.accent)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppColors.elevatedShadow,
      ),
      child: Stack(
        children: [
          Positioned(
            right: -14,
            top: -20,
            child: Icon(
              Icons.storefront_rounded,
              size: 112,
              color: Colors.white.withValues(alpha: 0.08),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'ESPACE CATALOGUE',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1,
                  ),
                ),
              ),
              const SizedBox(height: 13),
              const Text(
                'Des marques qui se démarquent',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Organisez votre catalogue et mettez en lumière vos partenaires.',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  color: Colors.white.withValues(alpha: 0.82),
                  fontSize: 12,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProductsChart(List<Brand> brands) {
    final leaders = [...brands]
      ..sort(
        (first, second) => second.productsCount.compareTo(first.productsCount),
      );
    final topBrands = leaders.where((brand) => brand.productsCount > 0).take(4);
    final rows = topBrands.toList();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.bar_chart_rounded,
                  color: AppColors.primary,
                  size: 21,
                ),
              ),
              const SizedBox(width: 11),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Marques les plus fournies',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        color: AppColors.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'Répartition des produits par marque',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        color: AppColors.textTertiary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (rows.isEmpty)
            const Text(
              'Les données apparaîtront dès que des produits seront associés à vos marques.',
              style: TextStyle(
                fontFamily: 'Poppins',
                color: AppColors.textSecondary,
                fontSize: 12,
                height: 1.5,
              ),
            )
          else
            ...rows.asMap().entries.map((entry) {
              final index = entry.key;
              final brand = entry.value;
              final maxProducts = rows.first.productsCount;
              final chartColors = [
                AppColors.primary,
                const Color(0xFF14B8A6),
                AppColors.warning,
                const Color(AppColors.textSecondary),
              ];

              return Padding(
                padding: EdgeInsets.only(
                  bottom: index == rows.length - 1 ? 0 : 14,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            brand.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              color: AppColors.textSecondary,
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${brand.productsCount} produits',
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            color: AppColors.textPrimary,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    TweenAnimationBuilder<double>(
                      tween: Tween(
                        begin: 0,
                        end: brand.productsCount / maxProducts,
                      ),
                      duration: const Duration(milliseconds: 650),
                      curve: Curves.easeOutCubic,
                      builder: (context, progress, child) {
                        return ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 8,
                            backgroundColor: AppColors.surface,
                            valueColor: AlwaysStoppedAnimation(
                              chartColors[index % chartColors.length],
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildBrandSection(
    AdminBrandProvider provider,
    List<Brand> brands,
    double brandWidth,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Toutes les marques',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      color: AppColors.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 3),
                  Text(
                    'Recherchez et gérez votre sélection',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      color: AppColors.textSecondary,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              '${brands.length} résultat${brands.length == 1 ? '' : 's'}',
              style: const TextStyle(
                fontFamily: 'Poppins',
                color: AppColors.textTertiary,
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _searchController,
          onChanged: (value) => setState(() => _query = value),
          style: const TextStyle(
            fontFamily: 'Poppins',
            color: AppColors.textPrimary,
            fontSize: 13,
          ),
          decoration: InputDecoration(
            hintText: 'Rechercher une marque ou un pays',
            hintStyle: const TextStyle(
              fontFamily: 'Poppins',
              color: AppColors.textTertiary,
              fontSize: 12,
            ),
            prefixIcon: const Icon(Icons.search, color: AppColors.textTertiary),
            suffixIcon: _query.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Effacer la recherche',
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _query = '');
                    },
                    icon: const Icon(Icons.close, size: 18),
                  ),
            filled: true,
            fillColor: AppColors.background,
            contentPadding: const EdgeInsets.symmetric(vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.borderColor),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.borderColor),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: AppColors.primary,
                width: 1.4,
              ),
            ),
          ),
        ),
        const SizedBox(height: 11),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _buildFilterChip('Toutes', _BrandFilter.all),
            _buildFilterChip('Actives', _BrandFilter.active),
            _buildFilterChip('À la une', _BrandFilter.featured),
          ],
        ),
        const SizedBox(height: 16),
        if (brands.isEmpty)
          _query.isEmpty && _filter == _BrandFilter.all
              ? AdminEmptyState(
                  icon: Icons.storefront_outlined,
                  title: 'Aucune marque',
                  message:
                      'Ajoutez votre première marque pour enrichir le catalogue.',
                  actionLabel: 'Nouvelle marque',
                  onAction: _navigateToCreate,
                )
              : _buildNoResults()
        else
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: brands
                .map(
                  (brand) => SizedBox(
                    width: brandWidth,
                    child: _buildBrandCard(brand),
                  ),
                )
                .toList(),
          ),
      ],
    );
  }

  Widget _buildFilterChip(String label, _BrandFilter filter) {
    final selected = _filter == filter;
    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => _setFilter(filter),
      showCheckmark: false,
      labelStyle: TextStyle(
        fontFamily: 'Poppins',
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: selected ? Colors.white : AppColors.textSecondary,
      ),
      backgroundColor: AppColors.background,
      selectedColor: AppColors.primary,
      side: BorderSide(
        color: selected ? AppColors.primary : AppColors.borderColor,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    );
  }

  Widget _buildNoResults() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      decoration: _cardDecoration(),
      child: Column(
        children: [
          const Icon(
            Icons.search_off_rounded,
            size: 34,
            color: AppColors.textTertiary,
          ),
          const SizedBox(height: 8),
          const Text(
            'Aucune marque trouvée',
            style: TextStyle(
              fontFamily: 'Poppins',
              color: AppColors.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Essayez un autre nom ou changez de filtre.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Poppins',
              color: AppColors.textSecondary,
              fontSize: 11,
            ),
          ),
          if (_query.isNotEmpty) ...[
            const SizedBox(height: 12),
            TextButton(
              onPressed: () {
                _searchController.clear();
                setState(() => _query = '');
              },
              child: const Text('Effacer la recherche'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBrandCard(Brand brand) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildBrandLogo(brand),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        brand.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          color: AppColors.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (brand.hasCountry) ...[
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              size: 13,
                              color: AppColors.textTertiary,
                            ),
                            const SizedBox(width: 3),
                            Expanded(
                              child: Text(
                                brand.country!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  color: AppColors.textSecondary,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              PopupMenuButton<_BrandAction>(
                tooltip: 'Actions sur la marque',
                icon: const Icon(
                  Icons.more_horiz,
                  color: AppColors.textSecondary,
                ),
                onSelected: (action) {
                  if (action == _BrandAction.edit) {
                    _navigateToEdit(brand);
                  } else {
                    _confirmDelete(brand);
                  }
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(
                    value: _BrandAction.edit,
                    child: ListTile(
                      dense: true,
                      leading: Icon(Icons.edit_outlined, size: 19),
                      title: Text('Modifier'),
                    ),
                  ),
                  PopupMenuItem(
                    value: _BrandAction.delete,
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
              ),
            ],
          ),
          if (brand.description != null && brand.description!.isNotEmpty) ...[
            const SizedBox(height: 13),
            Text(
              brand.description!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: 'Poppins',
                color: AppColors.textSecondary,
                fontSize: 11,
                height: 1.45,
              ),
            ),
          ],
          const SizedBox(height: 14),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              _buildStatusBadge(brand.isActive),
              if (brand.isFeatured) _buildFeaturedBadge(),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: AppColors.borderColor),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildBrandMetric(
                  icon: Icons.inventory_2_outlined,
                  label: '${brand.productsCount} produits',
                  color: AppColors.primary,
                ),
              ),
              if (brand.hasRating)
                _buildBrandMetric(
                  icon: Icons.star_rounded,
                  label: brand.formattedRating,
                  color: AppColors.warning,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBrandLogo(Brand brand) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: 54,
        height: 54,
        color: AppColors.surfaceAlt,
        child: brand.hasLogo
            ? CachedNetworkImage(
                imageUrl: brand.fullLogoUrl,
                fit: BoxFit.cover,
                placeholder: (context, url) => _buildLogoFallback(brand),
                errorWidget: (context, url, error) => _buildLogoFallback(brand),
              )
            : _buildLogoFallback(brand),
      ),
    );
  }

  Widget _buildLogoFallback(Brand brand) {
    final initial = brand.name.trim().isEmpty
        ? '?'
        : brand.name.trim().substring(0, 1).toUpperCase();
    return Center(
      child: Text(
        initial,
        style: const TextStyle(
          fontFamily: 'Poppins',
          color: AppColors.primary,
          fontSize: 21,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _buildBrandMetric({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: 'Poppins',
              color: AppColors.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatusBadge(bool isActive) {
    final color = isActive
        ? AppColors.successDark
        : AppColors.statusInactiveText;
    final background = isActive
        ? AppColors.successLight
        : AppColors.statusInactiveBg;

    return _buildBadge(
      label: isActive ? 'Active' : 'Inactive',
      color: color,
      background: background,
      icon: isActive ? Icons.check_circle_outline : Icons.pause_circle_outline,
    );
  }

  Widget _buildFeaturedBadge() {
    return _buildBadge(
      label: 'À la une',
      color: AppColors.warningDark,
      background: AppColors.warningLight,
      icon: Icons.auto_awesome,
    );
  }

  Widget _buildBadge({
    required String label,
    required Color color,
    required Color background,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Poppins',
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.borderColor),
      boxShadow: AppColors.cardShadow,
    );
  }

  List<Brand> _filteredBrands(List<Brand> brands) {
    final query = _query.trim().toLowerCase();
    return brands.where((brand) {
      final matchesFilter = switch (_filter) {
        _BrandFilter.all => true,
        _BrandFilter.active => brand.isActive,
        _BrandFilter.featured => brand.isFeatured,
      };
      final matchesQuery =
          query.isEmpty ||
          brand.name.toLowerCase().contains(query) ||
          (brand.country?.toLowerCase().contains(query) ?? false);
      return matchesFilter && matchesQuery;
    }).toList();
  }

  void _setFilter(_BrandFilter filter) {
    setState(() => _filter = filter);
  }

  void _navigateToCreate() {
    Navigator.of(context).pushNamed(AppRoutes.adminBrandForm);
  }

  void _navigateToEdit(Brand brand) {
    Navigator.of(
      context,
    ).pushNamed(AppRoutes.adminBrandForm, arguments: {'brand_id': brand.id});
  }

  Future<void> _confirmDelete(Brand brand) async {
    final result = await AdminConfirmDialog.show(
      context: context,
      title: 'Supprimer cette marque ?',
      message: 'Les produits de cette marque seront également affectés.',
      type: AdminDialogType.danger,
      confirmLabel: 'Supprimer',
    );

    if (result != true || !mounted) return;

    final deleted = await context.read<AdminBrandProvider>().deleteBrand(
      brand.id,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          deleted
              ? '${brand.name} a été supprimée.'
              : 'Impossible de supprimer ${brand.name}.',
        ),
        backgroundColor: deleted ? AppColors.successDark : AppColors.errorDark,
      ),
    );
  }
}
