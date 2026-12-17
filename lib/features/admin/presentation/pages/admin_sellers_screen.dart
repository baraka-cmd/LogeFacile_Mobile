import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../routes/app_routes.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/sources/admin_marketplace_api.dart';
import '../widgets/admin_scaffold.dart';

class AdminSellersScreen extends StatefulWidget {
  const AdminSellersScreen({super.key});

  @override
  State<AdminSellersScreen> createState() => _AdminSellersScreenState();
}

class _AdminSellersScreenState extends State<AdminSellersScreen> {
  final _api = AdminMarketplaceApi();
  final _searchController = TextEditingController();
  List<Map<String, dynamic>> _sellers = [];
  Map<String, dynamic> _stats = {};
  String? _accountStatus;
  String? _kycStatus;
  bool _loading = true;
  String? _error;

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

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final values = await Future.wait([
        _api.getSellers(
          search: _searchController.text,
          accountStatus: _accountStatus,
          kycStatus: _kycStatus,
        ),
        _api.getSellerStats(),
      ]);
      if (!mounted) return;
      setState(() {
        _sellers = values[0] as List<Map<String, dynamic>>;
        _stats = values[1] as Map<String, dynamic>;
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
  Widget build(BuildContext context) {
    return AdminScaffold(
      title: 'Vendeurs',
      subtitle: 'Boutiques, comptes et activité',
      currentRoute: AppRoutes.adminSellers,
      onNavigate: (route) {
        if (route.isNotEmpty) Navigator.of(context).pushNamed(route);
      },
      onNotificationsTap: () =>
          Navigator.of(context).pushNamed(AppRoutes.adminNotifications),
      onLogout: () {},
      child: ColoredBox(
        color: AppColors.surfaceAlt,
        child: Column(
          children: [
            _buildStats(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Column(
                children: [
                  TextField(
                    controller: _searchController,
                    textInputAction: TextInputAction.search,
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) => _load(),
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 13,
                      color: AppColors.textPrimary,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Rechercher un vendeur ou une boutique',
                      hintStyle: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: IconButton(
                        tooltip: _searchController.text.isEmpty
                            ? 'Rechercher'
                            : 'Effacer la recherche',
                        onPressed: _searchController.text.isEmpty
                            ? _load
                            : () {
                                _searchController.clear();
                                setState(() {});
                                _load();
                              },
                        icon: Icon(
                          _searchController.text.isEmpty
                              ? Icons.arrow_forward_rounded
                              : Icons.close_rounded,
                        ),
                      ),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: AppColors.borderColor,
                        ),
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
                  Row(
                    children: [
                      Expanded(
                        child: _filterDropdown(
                          label: 'Compte',
                          value: _accountStatus,
                          values: const {
                            'active': 'Actif',
                            'suspended': 'Suspendu',
                            'banned': 'Banni',
                            'deactivated': 'Désactivé',
                          },
                          onChanged: (value) {
                            setState(() => _accountStatus = value);
                            _load();
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _filterDropdown(
                          label: 'Vérification KYC',
                          value: _kycStatus,
                          values: const {
                            'pending': 'En attente',
                            'verified': 'Vérifié',
                            'rejected': 'Refusé',
                          },
                          onChanged: (value) {
                            setState(() => _kycStatus = value);
                            _load();
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(child: _buildList()),
          ],
        ),
      ),
    );
  }

  Widget _buildStats() {
    final total = _parseCount(_stats['total']);
    final activeStores = _parseCount(_stats['active_stores']);
    final pendingKyc = _parseCount(_stats['kyc_pending']);
    final activeRatio = total != null && total > 0 && activeStores != null
        ? (activeStores / total).clamp(0.0, 1.0).toDouble()
        : 0.0;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      color: AppColors.background,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Vue d’ensemble',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _buildMetricCard(
                  label: 'Vendeurs',
                  value: total,
                  icon: Icons.people_alt_outlined,
                  color: AppColors.primary,
                  tint: AppColors.primarySoft,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildMetricCard(
                  label: 'Boutiques actives',
                  value: activeStores,
                  icon: Icons.storefront_outlined,
                  color: AppColors.successDark,
                  tint: AppColors.successLight,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildMetricCard(
                  label: 'KYC en attente',
                  value: pendingKyc,
                  icon: Icons.verified_user_outlined,
                  color: AppColors.warningDark,
                  tint: AppColors.warningLight,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surfaceAlt,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.borderColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Activation des boutiques',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    Text(
                      total == null || activeStores == null
                          ? '—'
                          : '$activeStores / $total',
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 9),
                LayoutBuilder(
                  builder: (context, constraints) {
                    return Container(
                      height: 8,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      alignment: Alignment.centerLeft,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 450),
                        curve: Curves.easeOutCubic,
                        width: constraints.maxWidth * activeRatio,
                        height: 8,
                        decoration: BoxDecoration(
                          color: AppColors.success,
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 7),
                Text(
                  total == null || total == 0 || activeStores == null
                      ? 'Taux d’activation indisponible'
                      : '${(activeRatio * 100).round()}% des vendeurs avec une boutique active',
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 10,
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

  Widget _buildMetricCard({
    required String label,
    required int? value,
    required IconData icon,
    required Color color,
    required Color tint,
  }) {
    return Container(
      constraints: const BoxConstraints(minHeight: 92),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: AppColors.borderColor),
        boxShadow: AppColors.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: tint,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, size: 16, color: color),
          ),
          const SizedBox(height: 6),
          Text(
            value?.toString() ?? '—',
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 18,
              height: 1.1,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 9,
              height: 1.25,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  int? _parseCount(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '');
  }

  Widget _filterDropdown({
    required String label,
    required String? value,
    required Map<String, String> values,
    required ValueChanged<String?> onChanged,
  }) {
    return DropdownButtonFormField<String?>(
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(
          fontFamily: 'Poppins',
          fontSize: 11,
          color: AppColors.textSecondary,
        ),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
        ),
      ),
      items: [
        const DropdownMenuItem<String?>(value: null, child: Text('Tous')),
        ...values.entries.map(
          (entry) => DropdownMenuItem<String?>(
            value: entry.key,
            child: Text(entry.value, overflow: TextOverflow.ellipsis),
          ),
        ),
      ],
      onChanged: onChanged,
    );
  }

  Widget _buildList() {
    if (_loading) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 26,
              height: 26,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
            SizedBox(height: 12),
            Text(
              'Chargement des vendeurs…',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      );
    }
    if (_error != null) {
      return _MessageState(
        message: _error!,
        action: 'Réessayer',
        onPressed: _load,
      );
    }
    if (_sellers.isEmpty) {
      return const _MessageState(
        message: 'Aucun vendeur ne correspond à votre recherche.',
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        itemCount: _sellers.length + 1,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          if (index == 0) {
            return Row(
              children: [
                const Expanded(
                  child: Text(
                    'Vendeurs et boutiques',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                Text(
                  '${_sellers.length} affichés',
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            );
          }
          return _buildSellerCard(_sellers[index - 1]);
        },
      ),
    );
  }

  Widget _buildSellerCard(Map<String, dynamic> seller) {
    final store = _asMap(seller['store']);
    final kyc = _asMap(seller['kyc']);
    final storeName = store['name']?.toString().trim() ?? '';
    final sellerName = seller['name']?.toString().trim() ?? '';
    final email = seller['email']?.toString().trim() ?? '';
    final accountStatus = seller['account_status']?.toString();
    final kycStatus = kyc['status']?.toString();
    final String? storeStatus = storeName.isEmpty
        ? null
        : store['is_suspended'] == true
        ? 'suspended'
        : store['is_active'] == true
        ? 'active'
        : 'deactivated';
    final sellerIdentity = [
      if (sellerName.isNotEmpty) sellerName,
      if (email.isNotEmpty) email,
    ].join(' · ');
    final location = [
      store['city']?.toString(),
      store['country']?.toString(),
    ].whereType<String>().where((part) => part.trim().isNotEmpty).join(', ');

    return Material(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => Navigator.of(context)
            .pushNamed(
              AppRoutes.adminSellerDetail,
              arguments: {'seller_id': seller['id']},
            )
            .then((_) => _load()),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.borderColor),
            boxShadow: AppColors.softShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildStoreAvatar(store, storeName, sellerName),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                storeName.isEmpty
                                    ? 'Boutique à configurer'
                                    : storeName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                            if (store['is_verified'] == true) ...[
                              const SizedBox(width: 4),
                              const Tooltip(
                                message: 'Boutique vérifiée',
                                child: Icon(
                                  Icons.verified_rounded,
                                  size: 17,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                            const SizedBox(width: 2),
                            const Icon(
                              Icons.chevron_right_rounded,
                              size: 19,
                              color: AppColors.textTertiary,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          sellerIdentity.isEmpty
                              ? 'Coordonnées non renseignées'
                              : sellerIdentity,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 10,
                            height: 1.4,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 9),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            _buildStatusBadge(
                              label:
                                  'Compte · ${_sellerStatusLabel(accountStatus)}',
                              status: accountStatus,
                            ),
                            _buildStatusBadge(
                              label: storeName.isEmpty
                                  ? 'Boutique · À configurer'
                                  : 'Boutique · ${_sellerStatusLabel(storeStatus)}',
                              status: storeStatus,
                            ),
                            _buildStatusBadge(
                              label: 'KYC · ${_sellerStatusLabel(kycStatus)}',
                              status: kycStatus,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (location.isNotEmpty ||
                  seller['products_count'] != null ||
                  seller['average_rating'] != null) ...[
                const SizedBox(height: 12),
                Divider(height: 1, color: AppColors.borderColor),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 14,
                  runSpacing: 7,
                  children: [
                    if (location.isNotEmpty)
                      _buildSellerMeta(
                        icon: Icons.location_on_outlined,
                        value: location,
                      ),
                    if (seller['products_count'] != null)
                      _buildSellerMeta(
                        icon: Icons.inventory_2_outlined,
                        value: '${seller['products_count']} produits',
                      ),
                    if (seller['average_rating'] != null)
                      _buildSellerMeta(
                        icon: Icons.star_rounded,
                        value: _formatRating(seller['average_rating']),
                        iconColor: AppColors.warning,
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStoreAvatar(
    Map<String, dynamic> store,
    String storeName,
    String sellerName,
  ) {
    final logoUrl = store['logo_url']?.toString();
    final canLoadLogo =
        logoUrl != null &&
        (logoUrl.startsWith('https://') || logoUrl.startsWith('http://'));
    return Container(
      width: 50,
      height: 50,
      decoration: BoxDecoration(
        gradient: AppColors.heroGradient,
        borderRadius: BorderRadius.circular(15),
      ),
      alignment: Alignment.center,
      child: canLoadLogo
          ? ClipRRect(
              borderRadius: BorderRadius.circular(15),
              child: Image.network(
                logoUrl,
                width: 50,
                height: 50,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) =>
                    _buildAvatarInitial(storeName, sellerName),
              ),
            )
          : _buildAvatarInitial(storeName, sellerName),
    );
  }

  Widget _buildAvatarInitial(String storeName, String sellerName) {
    return Text(
      _initials(storeName.isNotEmpty ? storeName : sellerName),
      style: const TextStyle(
        fontFamily: 'Poppins',
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: AppColors.black,
      ),
    );
  }

  Widget _buildStatusBadge({required String label, String? status}) {
    final Color foreground;
    final Color background;
    switch (status) {
      case 'active':
      case 'verified':
        foreground = AppColors.successDark;
        background = AppColors.successLight;
      case 'pending':
      case 'submitted':
      case 'suspended':
      case 'under_review':
      case 'correction_requested':
        foreground = AppColors.warningDark;
        background = AppColors.warningLight;
      case 'rejected':
      case 'banned':
        foreground = AppColors.errorDark;
        background = AppColors.errorLight;
      default:
        foreground = AppColors.statusInactiveText;
        background = AppColors.statusInactiveBg;
    }
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 9,
          fontWeight: FontWeight.w600,
          color: foreground,
        ),
      ),
    );
  }

  Widget _buildSellerMeta({
    required IconData icon,
    required String value,
    Color iconColor = AppColors.textTertiary,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: iconColor),
        const SizedBox(width: 4),
        Text(
          value,
          style: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 10,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  String _formatRating(dynamic value) {
    if (value is num) return value.toStringAsFixed(1);
    final parsed = double.tryParse(value?.toString() ?? '');
    return parsed == null ? '$value' : parsed.toStringAsFixed(1);
  }

  String _sellerStatusLabel(String? status) {
    switch (status) {
      case 'active':
        return 'Actif';
      case 'verified':
        return 'Vérifié';
      case 'deactivated':
      case 'inactive':
        return 'Désactivé';
      case 'suspended':
        return 'Suspendu';
      case 'under_review':
        return 'En revue';
      case 'pending':
      case 'submitted':
        return 'En attente';
      case 'rejected':
        return 'Refusé';
      case 'banned':
        return 'Banni';
      case 'correction_requested':
        return 'Correction demandée';
      default:
        return 'Non défini';
    }
  }
}

class AdminSellerDetailScreen extends StatefulWidget {
  const AdminSellerDetailScreen({super.key, required this.sellerId});

  final int sellerId;

  @override
  State<AdminSellerDetailScreen> createState() =>
      _AdminSellerDetailScreenState();
}

class _AdminSellerDetailScreenState extends State<AdminSellerDetailScreen> {
  final _api = AdminMarketplaceApi();
  Map<String, dynamic>? _seller;
  List<Map<String, dynamic>> _history = [];
  bool _canViewHistory = false;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final actor = context.read<AuthProvider>().user;
      final canViewHistory =
          actor?.isAdmin == true ||
          actor?.permissions.contains('admin.sellers.history') == true;
      final seller = await _api.getSeller(widget.sellerId);
      final history = canViewHistory
          ? await _api.getSellerHistory(widget.sellerId)
          : <Map<String, dynamic>>[];
      if (!mounted) return;
      setState(() {
        _seller = seller;
        _history = history;
        _canViewHistory = canViewHistory;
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
  Widget build(BuildContext context) {
    return AdminScaffold(
      title: 'Détail vendeur',
      subtitle: _asMap(_seller?['store'])['name'] as String?,
      currentRoute: AppRoutes.adminSellerDetail,
      onNavigate: (route) {
        if (route.isNotEmpty) Navigator.of(context).pushNamed(route);
      },
      onLogout: () {},
      child: ColoredBox(
        color: AppColors.cream,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
            ? _MessageState(
                message: _error!,
                action: 'Réessayer',
                onPressed: _load,
              )
            : _buildDetails(),
      ),
    );
  }

  Widget _buildDetails() {
    final seller = _seller!;
    final store = _asMap(seller['store']);
    final kyc = _asMap(seller['kyc']);
    final finances = _asMap(seller['finances']);
    final storeSuspended = store['is_suspended'] == true;
    final storeActive = store['is_active'] == true;
    final actor = context.watch<AuthProvider>().user;
    final canUpdate =
        actor?.isAdmin == true ||
        actor?.permissions.contains('admin.sellers.update') == true;
    final canSuspend =
        actor?.isAdmin == true ||
        actor?.permissions.contains('admin.sellers.suspend') == true;
    final canActivate =
        actor?.isAdmin == true ||
        actor?.permissions.contains('admin.sellers.activate') == true;
    final canFeature =
        actor?.isAdmin == true ||
        actor?.permissions.contains('admin.sellers.feature') == true;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _section('Vendeur', [
          _line('Nom', seller['name']),
          _line('Email', seller['email']),
          _line('Téléphone', seller['phone']),
          _line('État du compte', _label(seller['account_status'])),
          _line('Inscrit le', seller['created_at']),
        ]),
        const SizedBox(height: 12),
        _section('Boutique', [
          _line('Nom', store['name']),
          _line(
            'État',
            storeSuspended
                ? 'Suspendue'
                : storeActive
                ? 'Active'
                : 'Désactivée',
          ),
          _line(
            'Vérification',
            store['is_verified'] == true ? 'Vérifiée' : 'Non vérifiée',
          ),
          _line(
            'Visibilité publique',
            store['is_publicly_visible'] == true ? 'Visible' : 'Masquée',
          ),
          _line(
            'Adresse',
            [
              store['address'],
              store['city'],
              store['country'],
            ].whereType<String>().where((value) => value.isNotEmpty).join(', '),
          ),
          _line('Produits', seller['products_count']),
          _line('Commandes', seller['orders_count']),
          _line('Avis', seller['reviews_count']),
          _line('Note moyenne', seller['average_rating']),
        ]),
        const SizedBox(height: 12),
        _section('Conformité KYC', [
          _line('Statut profil', _label(kyc['status'])),
          _line('Dossier récent', _label(kyc['submission_status'])),
          _line('Référence', kyc['reference']),
          _line('Motif de refus', kyc['rejection_reason']),
        ]),
        if (finances.isNotEmpty) ...[
          const SizedBox(height: 12),
          _section('Finances · accès autorisé', [
            _line('Commission', finances['commission_rate']),
            _line('Solde disponible', finances['available_balance']),
            _line('Solde en attente', finances['pending_balance']),
            _line('Chiffre d’affaires', finances['total_revenue']),
            _line('Compte de paiement', finances['payout_account_masked']),
          ]),
        ],
        const SizedBox(height: 12),
        if (_canViewHistory)
          _section(
            'Historique administratif',
            _history.isEmpty
                ? [const Text('Aucune action enregistrée.')]
                : _history.take(10).map((entry) {
                    final actor = _asMap(entry['actor']);
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(_label(entry['action'])),
                      subtitle: Text(
                        '${actor['name'] ?? 'Personnel'} · ${entry['created_at'] ?? ''}',
                      ),
                      dense: true,
                    );
                  }).toList(),
          ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (canUpdate)
              OutlinedButton.icon(
                onPressed: _editStore,
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Modifier'),
              ),
            if (canFeature)
              OutlinedButton.icon(
                onPressed: () => _setFeatured(store['is_featured'] != true),
                icon: Icon(
                  store['is_featured'] == true ? Icons.star : Icons.star_border,
                ),
                label: Text(
                  store['is_featured'] == true
                      ? 'Retirer de la sélection'
                      : 'Mettre en avant',
                ),
              ),
            if (storeSuspended && canActivate)
              FilledButton.tonal(
                onPressed: _unsuspend,
                child: const Text('Lever la suspension'),
              )
            else if (!storeSuspended && canSuspend)
              FilledButton.tonal(
                onPressed: _suspend,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.warningLight,
                ),
                child: const Text('Suspendre la boutique'),
              ),
            if (storeActive && canSuspend)
              OutlinedButton(
                onPressed: _deactivate,
                child: const Text('Désactiver'),
              )
            else if (!storeActive && !storeSuspended && canActivate)
              OutlinedButton(
                onPressed: _activate,
                child: const Text('Activer'),
              ),
          ],
        ),
      ],
    );
  }

  Widget _section(String title, List<Widget> children) {
    return Card(
      color: Colors.white,
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
            ),
            const SizedBox(height: 10),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _line(String label, dynamic value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 130,
          child: Text(
            label,
            style: const TextStyle(color: AppColors.textSecondary),
          ),
        ),
        Expanded(child: Text(value == null || value == '' ? '—' : '$value')),
      ],
    ),
  );

  Future<void> _editStore() async {
    final store = _asMap(_seller?['store']);
    final name = TextEditingController(text: store['name'] as String? ?? '');
    final phone = TextEditingController(text: store['phone'] as String? ?? '');
    final email = TextEditingController(text: store['email'] as String? ?? '');
    final city = TextEditingController(text: store['city'] as String? ?? '');
    final address = TextEditingController(
      text: store['address'] as String? ?? '',
    );
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Modifier la boutique'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _editField(name, 'Nom de la boutique'),
              _editField(email, 'Email'),
              _editField(phone, 'Téléphone'),
              _editField(city, 'Ville'),
              _editField(address, 'Adresse'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, {
              'shop_name': name.text.trim(),
              'email': email.text.trim(),
              'phone': phone.text.trim(),
              'city': city.text.trim(),
              'address': address.text.trim(),
            }),
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );
    name.dispose();
    phone.dispose();
    email.dispose();
    city.dispose();
    address.dispose();
    if (result == null) return;
    await _runAction(() => _api.updateSeller(widget.sellerId, result));
  }

  Widget _editField(TextEditingController controller, String label) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: TextField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
    ),
  );

  Future<void> _suspend() async {
    final reason = await _reasonDialog('Motif de suspension');
    if (reason != null) {
      await _runAction(() => _api.suspendStore(widget.sellerId, reason));
    }
  }

  Future<String?> _reasonDialog(String title) async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          minLines: 2,
          maxLines: 4,
          decoration: const InputDecoration(
            hintText:
                'Expliquez clairement la décision (5 caractères minimum).',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () {
              final value = controller.text.trim();
              if (value.length < 5) return;
              Navigator.pop(context, value);
            },
            child: const Text('Confirmer'),
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }

  Future<void> _setFeatured(bool featured) =>
      _runAction(() => _api.setStoreFeatured(widget.sellerId, featured));

  Future<void> _activate() =>
      _runAction(() => _api.activateStore(widget.sellerId));

  Future<void> _deactivate() =>
      _runAction(() => _api.deactivateStore(widget.sellerId));

  Future<void> _unsuspend() =>
      _runAction(() => _api.unsuspendStore(widget.sellerId));

  Future<void> _runAction(Future<void> Function() action) async {
    try {
      await action();
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Modification enregistrée.')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Action impossible : $error')));
      }
    }
  }
}

Map<String, dynamic> _asMap(dynamic value) =>
    value is Map ? Map<String, dynamic>.from(value) : const {};

String _label(dynamic value) {
  switch (value) {
    case 'active':
    case 'verified':
      return 'Actif / vérifié';
    case 'deactivated':
    case 'inactive':
      return 'Désactivé';
    case 'suspended':
    case 'under_review':
      return 'Suspendu / en revue';
    case 'pending':
    case 'submitted':
      return 'En attente';
    case 'rejected':
      return 'Refusé';
    case 'banned':
      return 'Banni';
    case 'correction_requested':
      return 'Correction demandée';
    default:
      return value?.toString() ?? 'Non défini';
  }
}

String _initials(String? name) {
  final parts = (name ?? '').trim().split(RegExp(r'\s+'));
  if (parts.isEmpty || parts.first.isEmpty) return 'V';
  if (parts.length > 1) return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  return parts.first[0].toUpperCase();
}

class _MessageState extends StatelessWidget {
  const _MessageState({required this.message, this.action, this.onPressed});

  final String message;
  final String? action;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message, textAlign: TextAlign.center),
          if (action != null) ...[
            const SizedBox(height: 12),
            TextButton(onPressed: onPressed, child: Text(action!)),
          ],
        ],
      ),
    ),
  );
}
