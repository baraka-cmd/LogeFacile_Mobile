import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../routes/app_routes.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/sources/admin_governance_api.dart';
import '../widgets/admin_empty_state.dart';
import '../widgets/admin_error_state.dart';
import '../widgets/admin_scaffold.dart';

enum _FaqStatusFilter { all, published, drafts }

class AdminFaqScreen extends StatefulWidget {
  const AdminFaqScreen({super.key});

  @override
  State<AdminFaqScreen> createState() => _AdminFaqScreenState();
}

class _AdminFaqScreenState extends State<AdminFaqScreen> {
  final _api = AdminGovernanceApi();
  final _searchController = TextEditingController();
  var _tab = 0;
  var _loading = true;
  var _reordering = false;
  var _loadingMoreFaqs = false;
  int _faqCurrentPage = 1;
  int _faqLastPage = 1;
  int _faqTotal = 0;
  var _faqStatusFilter = _FaqStatusFilter.all;
  int? _selectedFaqCategoryId;
  String? _selectedAudience;
  String? _error;
  List<Map<String, dynamic>> _faqs = [];
  List<Map<String, dynamic>> _categories = [];
  Map<String, dynamic> _stats = {};

  List<Map<String, dynamic>> get _activeCategories =>
      _categories.where((item) => item['is_active'] == true).toList();

  List<Map<String, dynamic>> get _filteredFaqs {
    final query = _searchController.text.trim().toLowerCase();
    return _faqs.where((faq) {
      final category = faq['category'];
      final categoryName = category is Map ? '${category['name'] ?? ''}' : '';
      final matchesQuery =
          query.isEmpty ||
          '${faq['question'] ?? ''}'.toLowerCase().contains(query) ||
          '${faq['answer'] ?? ''}'.toLowerCase().contains(query) ||
          categoryName.toLowerCase().contains(query);
      if (!matchesQuery) return false;

      final categoryId =
          (faq['faq_category_id'] as num?)?.toInt() ??
          (category is Map ? (category['id'] as num?)?.toInt() : null);
      if (_selectedFaqCategoryId != null &&
          categoryId != _selectedFaqCategoryId) {
        return false;
      }
      if (_selectedAudience != null && faq['audience'] != _selectedAudience) {
        return false;
      }

      final published = faq['is_active'] == true;
      switch (_faqStatusFilter) {
        case _FaqStatusFilter.all:
          return true;
        case _FaqStatusFilter.published:
          return published;
        case _FaqStatusFilter.drafts:
          return !published;
      }
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadMoreFaqs() async {
    if (_loadingMoreFaqs || _faqCurrentPage >= _faqLastPage) return;
    setState(() => _loadingMoreFaqs = true);
    try {
      final nextPage = await _api.getFaqsPage(
        page: _faqCurrentPage + 1,
        perPage: 100,
      );
      if (!mounted) return;
      setState(() {
        _faqs = [
          ..._faqs,
          ...(nextPage['items'] as List<Map<String, dynamic>>),
        ];
        _faqCurrentPage = nextPage['current_page'] as int;
        _faqLastPage = nextPage['last_page'] as int;
        _faqTotal = nextPage['total'] as int;
      });
    } catch (error) {
      _message(error.toString());
    } finally {
      if (mounted) setState(() => _loadingMoreFaqs = false);
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final values = await Future.wait([
        _api.getFaqsPage(page: 1, perPage: 100),
        _api.getFaqCategories(),
        _api.getFaqStats(),
      ]);
      if (!mounted) return;
      final faqPage = values[0] as Map<String, dynamic>;
      setState(() {
        _faqs = faqPage['items'] as List<Map<String, dynamic>>;
        _faqCurrentPage = faqPage['current_page'] as int;
        _faqLastPage = faqPage['last_page'] as int;
        _faqTotal = faqPage['total'] as int;
        _categories = values[1] as List<Map<String, dynamic>>;
        _stats = values[2] as Map<String, dynamic>;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) => AdminScaffold(
    title: 'FAQ & assistance',
    subtitle: 'Réponses, rubriques et retours',
    currentRoute: AppRoutes.adminFaq,
    onNavigate: (route) {
      if (route.isNotEmpty) Navigator.of(context).pushNamed(route);
    },
    onNotificationsTap: () {
      Navigator.of(context).pushNamed(AppRoutes.adminNotifications);
    },
    child: _body(),
  );

  Widget _body() {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }
    if (_error != null) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: AdminErrorState(message: _error!, onRetry: _load),
      );
    }
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: Column(
            children: [
              _buildIntroCard(),
              const SizedBox(height: 14),
              _buildSummaryCards(),
              const SizedBox(height: 14),
              _buildTabSelector(),
            ],
          ),
        ),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            child: KeyedSubtree(
              key: ValueKey(_tab),
              child: switch (_tab) {
                0 => _faqList(),
                1 => _categoryList(),
                _ => _statsView(),
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildIntroCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppColors.elevatedShadow,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Un centre d’aide toujours à jour',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Gérez les réponses et suivez leur utilité.',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 10,
                    color: Colors.white.withValues(alpha: 0.88),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.support_agent_rounded,
              color: Colors.white,
              size: 25,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCards() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _summaryCard(
                'Publiées',
                _stats['published_count'],
                Icons.check_circle_outline_rounded,
                AppColors.successDark,
                AppColors.successLight,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _summaryCard(
                'Brouillons',
                _stats['draft_count'],
                Icons.edit_note_rounded,
                AppColors.warningDark,
                AppColors.warningLight,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _summaryCard(
                'Consultations',
                _stats['views_count'],
                Icons.visibility_outlined,
                AppColors.primary,
                AppColors.primarySoft,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _summaryCard(
                'Votes utiles',
                _stats['helpful_count'],
                Icons.thumb_up_alt_outlined,
                const Color(0xFF7C3AED),
                const Color(0xFFF3E8FF),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _summaryCard(
    String label,
    dynamic value,
    IconData icon,
    Color color,
    Color background,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: AppColors.borderColor),
        boxShadow: AppColors.softShadow,
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _number(value).toString(),
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    height: 1.1,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 9,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabSelector() {
    const tabs = [
      (0, 'Questions', Icons.quiz_outlined),
      (1, 'Catégories', Icons.grid_view_rounded),
      (2, 'Statistiques', Icons.insights_rounded),
    ];

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: AppColors.borderColor),
      ),
      child: Row(
        children: [
          for (final (index, label, icon) in tabs)
            Expanded(
              child: InkWell(
                onTap: () => setState(() => _tab = index),
                borderRadius: BorderRadius.circular(11),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: _tab == index
                        ? AppColors.primary
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        icon,
                        size: 15,
                        color: _tab == index
                            ? Colors.white
                            : AppColors.textSecondary,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 9,
                            fontWeight: FontWeight.w600,
                            color: _tab == index
                                ? Colors.white
                                : AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _faqList() {
    final faqs = _filteredFaqs;
    return RefreshIndicator(
      onRefresh: _load,
      color: AppColors.primary,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        itemCount: faqs.length +
            (faqs.isEmpty ? 2 : 1) +
            (_faqCurrentPage < _faqLastPage ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == 0) return _buildFaqToolbar(faqs.length);
          if (faqs.isEmpty) return _buildFaqEmptyState();
          if (index <= faqs.length) return _faqCard(faqs[index - 1]);
          return Padding(
            padding: const EdgeInsets.only(top: 12),
            child: OutlinedButton.icon(
              onPressed: _loadingMoreFaqs ? null : _loadMoreFaqs,
              icon: _loadingMoreFaqs
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.expand_more),
              label: Text(
                _loadingMoreFaqs
                    ? 'Chargement...'
                    : 'Charger plus (${_faqs.length}/$_faqTotal)',
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildFaqToolbar(int resultCount) {
    final statusFilters = [
      (_FaqStatusFilter.all, 'Toutes'),
      (_FaqStatusFilter.published, 'Publiées'),
      (_FaqStatusFilter.drafts, 'Brouillons'),
    ];

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            textInputAction: TextInputAction.search,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 12,
              color: AppColors.textPrimary,
            ),
            decoration: InputDecoration(
              hintText: 'Rechercher une question ou une réponse',
              hintStyle: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 11,
                color: AppColors.textTertiary,
              ),
              prefixIcon: const Icon(
                Icons.search_rounded,
                size: 20,
                color: AppColors.textTertiary,
              ),
              suffixIcon: _searchController.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Effacer',
                      onPressed: () {
                        _searchController.clear();
                        setState(() {});
                      },
                      icon: const Icon(Icons.close, size: 18),
                    ),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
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
          const SizedBox(height: 10),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              for (final (filter, label) in statusFilters)
                _buildFilterChip(
                  label,
                  _faqStatusFilter == filter,
                  () => setState(() => _faqStatusFilter = filter),
                ),
            ],
          ),
          if (_activeCategories.isNotEmpty) ...[
            const SizedBox(height: 8),
            SizedBox(
              height: 34,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _activeCategories.length + 1,
                separatorBuilder: (context, index) => const SizedBox(width: 7),
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return _buildFilterChip(
                      'Toutes les catégories',
                      _selectedFaqCategoryId == null,
                      () => setState(() => _selectedFaqCategoryId = null),
                    );
                  }
                  final category = _activeCategories[index - 1];
                  final id = (category['id'] as num?)?.toInt();
                  return _buildFilterChip(
                    '${category['name'] ?? 'Catégorie'}',
                    id != null && id == _selectedFaqCategoryId,
                    () => setState(() => _selectedFaqCategoryId = id),
                  );
                },
              ),
            ),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              _buildFilterChip(
                'Toutes les audiences',
                _selectedAudience == null,
                () => setState(() => _selectedAudience = null),
              ),
              _buildFilterChip(
                'Communes',
                _selectedAudience == 'all',
                () => setState(() => _selectedAudience = 'all'),
              ),
              _buildFilterChip(
                'Locataires',
                _selectedAudience == 'tenant',
                () => setState(() => _selectedAudience = 'tenant'),
              ),
              _buildFilterChip(
                'Propriétaires',
                _selectedAudience == 'owner',
                () => setState(() => _selectedAudience = 'owner'),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Text(
            '$resultCount résultat${resultCount == 1 ? '' : 's'}',
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 10,
              fontWeight: FontWeight.w500,
              color: AppColors.textTertiary,
            ),
          ),
          const SizedBox(height: 10),
          if (_activeCategories.isEmpty) ...[
            const Text(
              'Créez ou activez une catégorie pour ajouter une FAQ.',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 10,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
          ],
          if (_canManage)
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _activeCategories.isEmpty ? null : _createFaq,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Nouvelle FAQ'),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  textStyle: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, bool selected, VoidCallback onTap) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      visualDensity: VisualDensity.compact,
      padding: const EdgeInsets.symmetric(horizontal: 5),
      labelStyle: TextStyle(
        fontFamily: 'Poppins',
        fontSize: 9,
        fontWeight: FontWeight.w600,
        color: selected ? Colors.white : AppColors.textSecondary,
      ),
      backgroundColor: Colors.white,
      selectedColor: AppColors.primary,
      side: BorderSide(
        color: selected ? AppColors.primary : AppColors.borderColor,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    );
  }

  Widget _buildFaqEmptyState() {
    final hasFilter =
        _searchController.text.trim().isNotEmpty ||
        _selectedFaqCategoryId != null ||
        _selectedAudience != null ||
        _faqStatusFilter != _FaqStatusFilter.all;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 26),
      child: AdminEmptyState(
        icon: hasFilter ? Icons.search_off_rounded : Icons.quiz_outlined,
        title: hasFilter ? 'Aucune FAQ trouvée' : 'Aucune question enregistrée',
        message: hasFilter
            ? 'Essayez un autre mot-clé ou modifiez vos filtres.'
            : 'Ajoutez une première réponse pour aider vos utilisateurs.',
        actionLabel: hasFilter
            ? 'Effacer les filtres'
            : (_canManage && _activeCategories.isNotEmpty
                  ? 'Nouvelle FAQ'
                  : null),
        onAction: hasFilter
            ? () => setState(() {
                _searchController.clear();
                _selectedFaqCategoryId = null;
                _selectedAudience = null;
                _faqStatusFilter = _FaqStatusFilter.all;
              })
            : (_canManage && _activeCategories.isNotEmpty
                  ? _createFaq
                  : null),
      ),
    );
  }

  Widget _faqCard(Map<String, dynamic> faq) {
    final id = (faq['id'] as num?)?.toInt();
    final published = faq['is_active'] == true;
    final user = context.watch<AuthProvider>().user;
    final canPublish =
        user?.isAdmin == true ||
        user?.permissions.contains('admin.faq.publish') == true;
    final canManage = _canManage;
    final category = faq['category'];
    final categoryName = category is Map
        ? '${category['name'] ?? 'Sans catégorie'}'
        : 'Sans catégorie';
    final menuItems = <PopupMenuEntry<String>>[];
    if (canManage && !published && _activeCategories.isNotEmpty) {
      menuItems.add(
        const PopupMenuItem(
          value: 'edit',
          child: ListTile(
            dense: true,
            leading: Icon(Icons.edit_outlined, size: 18),
            title: Text('Modifier'),
          ),
        ),
      );
    }
    final faqIndex = _faqs.indexWhere((item) => item['id'] == id);
    if (_canReorderFaqs && faqIndex > 0) {
      menuItems.add(
        const PopupMenuItem(
          value: 'up',
          child: ListTile(
            dense: true,
            leading: Icon(Icons.arrow_upward_rounded, size: 18),
            title: Text('Monter'),
          ),
        ),
      );
    }
    if (_canReorderFaqs && faqIndex >= 0 && faqIndex < _faqs.length - 1) {
      menuItems.add(
        const PopupMenuItem(
          value: 'down',
          child: ListTile(
            dense: true,
            leading: Icon(Icons.arrow_downward_rounded, size: 18),
            title: Text('Descendre'),
          ),
        ),
      );
    }
    if (canPublish) {
      menuItems.add(
        PopupMenuItem(
          value: 'publish',
          child: ListTile(
            dense: true,
            leading: Icon(
              published
                  ? Icons.visibility_off_outlined
                  : Icons.publish_outlined,
              size: 18,
            ),
            title: Text(published ? 'Dépublier' : 'Publier'),
          ),
        ),
      );
    }
    if (canManage && !published) {
      menuItems.add(
        const PopupMenuItem(
          value: 'archive',
          child: ListTile(
            dense: true,
            leading: Icon(Icons.archive_outlined, size: 18),
            title: Text('Archiver'),
          ),
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 11),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderColor),
        boxShadow: AppColors.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _buildMetaTag(
                      categoryName,
                      AppColors.primaryDark,
                      AppColors.primarySoft,
                    ),
                    _buildMetaTag(
                      published ? 'Publiée' : 'Brouillon',
                      published ? AppColors.successDark : AppColors.warningDark,
                      published
                          ? AppColors.successLight
                          : AppColors.warningLight,
                    ),
                  ],
                ),
              ),
              if (id != null && menuItems.isNotEmpty)
                PopupMenuButton<String>(
                  tooltip: 'Actions sur la FAQ',
                  onSelected: (action) {
                    switch (action) {
                      case 'edit':
                        if (_activeCategories.isNotEmpty) _editFaq(faq);
                      case 'publish':
                        _setFaqPublished(id, !published);
                      case 'archive':
                        _archiveFaq(id);
                      case 'up':
                        _moveFaq(faqIndex, -1);
                      case 'down':
                        _moveFaq(faqIndex, 1);
                    }
                  },
                  itemBuilder: (context) => menuItems,
                  icon: const Icon(
                    Icons.more_horiz,
                    color: AppColors.textTertiary,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '${faq['question'] ?? ''}',
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 13,
              fontWeight: FontWeight.w600,
              height: 1.35,
              color: AppColors.textPrimary,
            ),
          ),
          if ('${faq['answer'] ?? ''}'.isNotEmpty) ...[
            const SizedBox(height: 5),
            Text(
              '${faq['answer']}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 10,
                height: 1.45,
                color: AppColors.textSecondary,
              ),
            ),
          ],
          const SizedBox(height: 11),
          Row(
            children: [
              _buildMetaTag(
                _audienceLabel('${faq['audience'] ?? 'all'}'),
                AppColors.textSecondary,
                AppColors.surface,
              ),
              const Spacer(),
              const Icon(
                Icons.visibility_outlined,
                size: 14,
                color: AppColors.textTertiary,
              ),
              const SizedBox(width: 4),
              Text(
                _number(faq['views_count']).toString(),
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 10,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(width: 11),
              const Icon(
                Icons.thumb_up_alt_outlined,
                size: 13,
                color: AppColors.textTertiary,
              ),
              const SizedBox(width: 4),
              Text(
                _number(faq['helpful_count']).toString(),
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 10,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _categoryList() {
    final canPublish = _canPublish;
    final canManage = _canManage;
    return RefreshIndicator(
      onRefresh: _load,
      color: AppColors.primary,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        itemCount: _categories.length + (_categories.isEmpty ? 2 : 1),
        itemBuilder: (context, index) {
          if (index == 0) return _buildCategoryListHeader();
          if (_categories.isEmpty) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 22),
              child: AdminEmptyState(
                icon: Icons.grid_view_rounded,
                title: 'Aucune catégorie',
                message: 'Créez des rubriques pour classer les réponses.',
                actionLabel: canManage ? 'Nouvelle catégorie' : null,
                onAction: canManage ? _createCategory : null,
              ),
            );
          }

          final categoryIndex = index - 1;
          final category = _categories[categoryIndex];
          final id = (category['id'] as num?)?.toInt();
          final active = category['is_active'] == true;
          final name = '${category['name'] ?? 'Catégorie'}';
          final menuItems = <PopupMenuEntry<String>>[
            if (canManage)
              const PopupMenuItem(
                value: 'edit',
                child: ListTile(
                  dense: true,
                  leading: Icon(Icons.edit_outlined, size: 18),
                  title: Text('Modifier'),
                ),
              ),
            if (canManage && categoryIndex > 0)
              const PopupMenuItem(
                value: 'up',
                child: ListTile(
                  dense: true,
                  leading: Icon(Icons.arrow_upward_rounded, size: 18),
                  title: Text('Monter'),
                ),
              ),
            if (canManage && categoryIndex < _categories.length - 1)
              const PopupMenuItem(
                value: 'down',
                child: ListTile(
                  dense: true,
                  leading: Icon(Icons.arrow_downward_rounded, size: 18),
                  title: Text('Descendre'),
                ),
              ),
            if (canPublish)
              PopupMenuItem(
                value: 'toggle',
                child: ListTile(
                  dense: true,
                  leading: Icon(
                    active
                        ? Icons.visibility_off_outlined
                        : Icons.publish_outlined,
                    size: 18,
                  ),
                  title: Text(active ? 'Désactiver' : 'Activer'),
                ),
              ),
            if (canManage && !active)
              const PopupMenuItem(
                value: 'archive',
                child: ListTile(
                  dense: true,
                  leading: Icon(Icons.archive_outlined, size: 18),
                  title: Text('Archiver'),
                ),
              ),
          ];

          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.borderColor),
              boxShadow: AppColors.softShadow,
            ),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Center(
                    child: Text(
                      name.isEmpty ? '?' : name.characters.first.toUpperCase(),
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${_number(category['faqs_count'])} questions · ${active ? 'Active' : 'Inactive'}',
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 10,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (id != null)
                  PopupMenuButton<String>(
                    tooltip: 'Actions sur la catégorie',
                    enabled: !_reordering,
                    onSelected: (action) {
                      switch (action) {
                        case 'edit':
                          _editCategory(category);
                        case 'up':
                          _moveCategory(categoryIndex, -1);
                        case 'down':
                          _moveCategory(categoryIndex, 1);
                        case 'toggle':
                          _setCategoryPublished(id, !active);
                        case 'archive':
                          _archiveCategory(id);
                      }
                    },
                    itemBuilder: (context) => menuItems,
                    icon: const Icon(
                      Icons.more_horiz,
                      color: AppColors.textTertiary,
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildCategoryListHeader() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Rubriques d’aide',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  '${_categories.length} catégories · Réorganisez leur ordre d’affichage',
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 9,
                    color: AppColors.textTertiary,
                  ),
                ),
              ],
            ),
          ),
          if (_canManage)
            IconButton.filledTonal(
              tooltip: 'Nouvelle catégorie',
              onPressed: _createCategory,
              icon: const Icon(Icons.add_rounded),
            ),
        ],
      ),
    );
  }

  Widget _statsView() {
    final mostViewed = _mapList(_stats['most_viewed']);
    final leastHelpful = _mapList(_stats['least_helpful']);
    final maxViews = mostViewed.fold<int>(
      0,
      (maximum, faq) => _number(faq['views_count']) > maximum
          ? _number(faq['views_count'])
          : maximum,
    );

    return RefreshIndicator(
      onRefresh: _load,
      color: AppColors.primary,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          _buildInsightSection(
            icon: Icons.trending_up_rounded,
            title: 'Les plus consultées',
            subtitle: 'Les réponses les plus recherchées',
          ),
          const SizedBox(height: 9),
          if (mostViewed.isEmpty)
            _buildNoInsightData()
          else
            ...mostViewed.map((faq) => _buildViewsChartCard(faq, maxViews)),
          const SizedBox(height: 10),
          _buildInsightSection(
            icon: Icons.lightbulb_outline_rounded,
            title: 'À améliorer',
            subtitle: 'Réponses recevant le moins de retours utiles',
          ),
          const SizedBox(height: 9),
          if (leastHelpful.isEmpty)
            _buildNoInsightData()
          else
            ...leastHelpful.map(_buildHelpfulChartCard),
        ],
      ),
    );
  }

  Widget _buildInsightSection({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: AppColors.primarySoft,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, size: 18, color: AppColors.primary),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 9,
                  color: AppColors.textTertiary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildViewsChartCard(Map<String, dynamic> faq, int maxViews) {
    final views = _number(faq['views_count']);
    final progress = maxViews == 0 ? 0.0 : views / maxViews;
    return _buildChartCard(
      question: '${faq['question'] ?? ''}',
      valueLabel: '$views vues',
      progress: progress,
      color: AppColors.primary,
    );
  }

  Widget _buildHelpfulChartCard(Map<String, dynamic> faq) {
    final views = _number(faq['views_count']);
    final helpful = _number(faq['helpful_count']);
    final rate = views == 0 ? 0.0 : (helpful / views).clamp(0.0, 1.0);
    return _buildChartCard(
      question: '${faq['question'] ?? ''}',
      valueLabel: '$helpful votes utiles · $views vues',
      progress: rate,
      color: const Color(0xFF7C3AED),
    );
  }

  Widget _buildChartCard({
    required String question,
    required String valueLabel,
    required double progress,
    required Color color,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            question,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 10,
              fontWeight: FontWeight.w500,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 7,
                    backgroundColor: AppColors.surface,
                    valueColor: AlwaysStoppedAnimation<Color>(color),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  valueLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildNoInsightData() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderColor),
      ),
      child: const Text(
        'Les données apparaîtront ici lorsqu’elles seront disponibles.',
        style: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 10,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }

  Future<void> _moveFaq(int index, int offset) async {
    if (!_canReorderFaqs) return;
    final reordered = [..._faqs];
    final destination = index + offset;
    if (index < 0 || destination < 0 || destination >= reordered.length) return;
    final item = reordered.removeAt(index);
    reordered.insert(destination, item);
    setState(() => _reordering = true);
    try {
      await _api.reorderFaqs([
        for (var order = 0; order < reordered.length; order++)
          {'id': reordered[order]['id'], 'sort_order': order + 1},
      ]);
      if (!mounted) return;
      setState(() => _faqs = reordered);
    } catch (error) {
      _message(error.toString());
    } finally {
      if (mounted) setState(() => _reordering = false);
    }
  }

  Future<void> _moveCategory(int index, int offset) async {
    final reordered = [..._categories];
    final destination = index + offset;
    final item = reordered.removeAt(index);
    reordered.insert(destination, item);
    setState(() => _reordering = true);
    try {
      await _api.reorderFaqCategories([
        for (var order = 0; order < reordered.length; order++)
          {'id': reordered[order]['id'], 'sort_order': order + 1},
      ]);
      if (!mounted) return;
      setState(() => _categories = reordered);
    } catch (error) {
      _message(error.toString());
    } finally {
      if (mounted) setState(() => _reordering = false);
    }
  }

  Future<void> _createFaq() => _editFaq();

  Future<void> _editFaq([Map<String, dynamic>? faq]) async {
    final question = TextEditingController(text: '${faq?['question'] ?? ''}');
    final answer = TextEditingController(text: '${faq?['answer'] ?? ''}');
    final formKey = GlobalKey<FormState>();
    final existingCategoryId = (faq?['faq_category_id'] as num?)?.toInt();
    var categoryId =
        _activeCategories.any(
          (item) => (item['id'] as num?)?.toInt() == existingCategoryId,
        )
        ? existingCategoryId!
        : (_activeCategories.first['id'] as num).toInt();
    var audience = '${faq?['audience'] ?? 'all'}';
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(faq == null ? 'Créer une FAQ' : 'Modifier la FAQ'),
          content: SizedBox(
            width: 480,
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: question,
                    decoration: const InputDecoration(labelText: 'Question'),
                    validator: _required,
                  ),
                  TextFormField(
                    controller: answer,
                    decoration: const InputDecoration(labelText: 'Réponse'),
                    minLines: 3,
                    maxLines: 6,
                    validator: _required,
                  ),
                  DropdownButtonFormField<int>(
                    initialValue: categoryId,
                    decoration: const InputDecoration(
                      labelText: 'Catégorie active',
                    ),
                    items: _activeCategories
                        .map(
                          (item) => DropdownMenuItem(
                            value: (item['id'] as num).toInt(),
                            child: Text('${item['name']}'),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() => categoryId = value);
                      }
                    },
                  ),
                  DropdownButtonFormField<String>(
                    initialValue: audience,
                    decoration: const InputDecoration(labelText: 'Audience'),
                    items: const [
                      DropdownMenuItem(value: 'all', child: Text('Tous')),
                      DropdownMenuItem(
                        value: 'tenant',
                        child: Text('Locataires'),
                      ),
                      DropdownMenuItem(
                        value: 'owner',
                        child: Text('Propriétaires'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() => audience = value);
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState?.validate() ?? false) {
                  Navigator.pop(dialogContext, true);
                }
              },
              child: const Text('Enregistrer brouillon'),
            ),
          ],
        ),
      ),
    );
    if (saved == true) {
      try {
        await _api.saveFaq(
          id: (faq?['id'] as num?)?.toInt(),
          categoryId: categoryId,
          question: question.text.trim(),
          answer: answer.text.trim(),
          audience: audience,
        );
        await _load();
        _message(
          faq == null ? 'FAQ créée comme brouillon.' : 'FAQ mise à jour.',
        );
      } catch (error) {
        _message(error.toString());
      }
    }
    question.dispose();
    answer.dispose();
  }

  Future<void> _createCategory() async {
    await _editCategory();
  }

  Future<void> _editCategory([Map<String, dynamic>? category]) async {
    final name = TextEditingController();
    final slug = TextEditingController();
    name.text = '${category?['name'] ?? ''}';
    slug.text = '${category?['slug'] ?? ''}';
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          category == null ? 'Nouvelle catégorie' : 'Modifier la catégorie',
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: name,
              decoration: const InputDecoration(labelText: 'Nom'),
            ),
            TextField(
              controller: slug,
              decoration: const InputDecoration(labelText: 'Slug'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(
              context,
              name.text.trim().isNotEmpty && slug.text.trim().isNotEmpty,
            ),
            child: const Text('Créer'),
          ),
        ],
      ),
    );
    if (saved == true) {
      try {
        await _api.saveFaqCategory(
          id: (category?['id'] as num?)?.toInt(),
          name: name.text.trim(),
          slug: slug.text.trim(),
          icon: category?['icon'] as String?,
          description: category?['description'] as String?,
          sortOrder: (category?['sort_order'] as num?)?.toInt(),
        );
        await _load();
        _message(
          category == null
              ? 'Catégorie créée en état inactif.'
              : 'Catégorie mise à jour.',
        );
      } catch (error) {
        _message(error.toString());
      }
    }
    name.dispose();
    slug.dispose();
  }

  Future<void> _setFaqPublished(int id, bool published) async {
    try {
      await _api.setFaqPublished(id, published);
      await _load();
    } catch (error) {
      _message(error.toString());
    }
  }

  Future<void> _setCategoryPublished(int id, bool published) async {
    try {
      await _api.setFaqCategoryPublished(id, published);
      await _load();
    } catch (error) {
      _message(error.toString());
    }
  }

  Future<void> _archiveFaq(int id) async {
    if (!await _confirmArchive('Archiver cette FAQ ?')) return;
    try {
      await _api.archiveFaq(id);
      await _load();
      _message('FAQ archivée.');
    } catch (error) {
      _message(error.toString());
    }
  }

  Future<void> _archiveCategory(int id) async {
    if (!await _confirmArchive('Archiver cette catégorie ?')) return;
    try {
      await _api.archiveFaqCategory(id);
      await _load();
      _message('Catégorie archivée.');
    } catch (error) {
      _message(error.toString());
    }
  }

  Future<bool> _confirmArchive(String message) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Archiver'),
            ),
          ],
        ),
      ) ??
      false;

  bool get _canReorderFaqs =>
      _canManage &&
      _searchController.text.trim().isEmpty &&
      _selectedFaqCategoryId == null &&
      _selectedAudience == null &&
      _faqStatusFilter == _FaqStatusFilter.all;

  bool get _canManage {
    final user = context.watch<AuthProvider>().user;
    return user?.isAdmin == true ||
        user?.permissions.contains('admin.faq.manage') == true;
  }

  bool get _canPublish {
    final user = context.watch<AuthProvider>().user;
    return user?.isAdmin == true ||
        user?.permissions.contains('admin.faq.publish') == true;
  }

  List<Map<String, dynamic>> _mapList(dynamic value) {
    if (value is! List) return const [];
    return value
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  int _number(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse('$value') ?? 0;
  }

  String _audienceLabel(String audience) {
    return switch (audience) {
      'tenant' => 'Locataires',
      'owner' => 'Propriétaires',
      _ => 'Tous',
    };
  }

  Widget _buildMetaTag(String label, Color textColor, Color background) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 9,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
      ),
    );
  }

  String? _required(String? value) =>
      value?.trim().isNotEmpty == true ? null : 'Ce champ est obligatoire.';

  void _message(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }
}
