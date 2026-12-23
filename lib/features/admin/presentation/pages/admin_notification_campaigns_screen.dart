import 'dart:async';

import 'package:flutter/material.dart';
import 'package:logefacile/core/constants/app_colors.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../routes/app_routes.dart';
import '../../../shared/auth/presentation/providers/auth_provider.dart';
import '../../data/models/admin_notification_campaign_model.dart';
import '../../data/sources/admin_notification_campaign_api.dart';
import '../../domain/entities/admin_notification_campaign.dart';
import '../widgets/admin_scaffold.dart';
import '../widgets/admin_stat_card.dart';

class AdminNotificationCampaignsScreen extends StatefulWidget {
  const AdminNotificationCampaignsScreen({super.key, this.api});

  final AdminNotificationCampaignApi? api;

  @override
  State<AdminNotificationCampaignsScreen> createState() =>
      _AdminNotificationCampaignsScreenState();
}

class _AdminNotificationCampaignsScreenState
    extends State<AdminNotificationCampaignsScreen> {
  late final AdminNotificationCampaignApi _api =
      widget.api ?? AdminNotificationCampaignApi();
  final _searchController = TextEditingController();
  List<AdminNotificationCampaignModel> _campaigns = [];
  Timer? _searchDebounce;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;
  String _query = '';
  String _selectedStatus = 'all';
  String _selectedAudience = 'all';
  int _page = 1;
  int _lastPage = 1;
  int _total = 0;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load({bool reset = true}) async {
    if (!reset && (_loading || _loadingMore || _page >= _lastPage)) return;
    final requestId = ++_requestId;
    if (reset) {
      _page = 1;
      setState(() {
        _loading = true;
        _loadingMore = false;
        _error = null;
      });
    } else {
      setState(() => _loadingMore = true);
    }
    try {
      final response = await _api.getCampaignsPage(
        page: reset ? 1 : _page + 1,
        status: _selectedStatus,
        search: _query,
        audience: _selectedAudience,
      );
      final paginator = response['data'];
      final data = paginator is Map ? paginator['data'] : null;
      if (data is! List)
        throw const FormatException('Format de campagnes invalide.');
      if (!mounted || requestId != _requestId) return;
      setState(() {
        final campaigns = data
            .whereType<Map>()
            .map(
              (item) => AdminNotificationCampaignModel.fromJson(
                Map<String, dynamic>.from(item),
              ),
            )
            .toList(growable: false);
        _campaigns = reset ? campaigns : [..._campaigns, ...campaigns];
        _page =
            (paginator['current_page'] as num?)?.toInt() ??
            (reset ? 1 : _page + 1);
        _lastPage = (paginator['last_page'] as num?)?.toInt() ?? _page;
        _total = (paginator['total'] as num?)?.toInt() ?? _campaigns.length;
        _loading = false;
        _loadingMore = false;
      });
    } catch (error) {
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _error = error.toString();
        _loading = false;
        _loadingMore = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AdminScaffold(
      title: 'Campagnes',
      subtitle: 'Notifications intégrées à l’application',
      currentRoute: AppRoutes.adminNotificationCampaigns,
      onNavigate: (route) {
        if (route.isNotEmpty) Navigator.of(context).pushNamed(route);
      },
      onNotificationsTap: () {
        Navigator.of(context).pushNamed(AppRoutes.adminNotifications);
      },
      child: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 480),
            padding: const EdgeInsets.all(24),
            decoration: _cardDecoration(),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.cloud_off_outlined,
                  size: 36,
                  color: AppColors.error,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Chargement impossible',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _load,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Réessayer'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final columns = constraints.maxWidth >= 900 ? 4 : 2;
          final statWidth =
              (constraints.maxWidth - 12 * (columns - 1)) / columns;
          final campaignWidth = constraints.maxWidth >= 1000
              ? (constraints.maxWidth - 16) / 2
              : constraints.maxWidth;
          final campaigns = _campaigns;

          return SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildIntro(),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    SizedBox(
                      width: statWidth,
                      child: AdminStatCard(
                        label: 'Campagnes chargées',
                        value: '${_campaigns.length}',
                        icon: Icons.campaign_outlined,
                        iconBackgroundColor: AppColors.primarySoft,
                        iconColor: AppColors.primary,
                        variationLabel: 'dans cette liste',
                      ),
                    ),
                    SizedBox(
                      width: statWidth,
                      child: AdminStatCard(
                        label: 'Brouillons',
                        value: '${_countByStatus('draft')}',
                        icon: Icons.edit_note_rounded,
                        iconBackgroundColor: AppColors.warningLight,
                        iconColor: AppColors.warningDark,
                        variationLabel: 'à préparer',
                        onTap: () => _selectStatus('draft'),
                      ),
                    ),
                    SizedBox(
                      width: statWidth,
                      child: AdminStatCard(
                        label: 'Destinataires cumulés',
                        value:
                            '${_campaigns.fold<int>(0, (sum, item) => sum + item.totalRecipients)}',
                        icon: Icons.groups_outlined,
                        iconBackgroundColor: AppColors.surfaceMuted,
                        iconColor: AppColors.textSecondary,
                        variationLabel: 'sur les campagnes chargées',
                      ),
                    ),
                    SizedBox(
                      width: statWidth,
                      child: AdminStatCard(
                        label: 'Notifications envoyées',
                        value:
                            '${_campaigns.fold<int>(0, (sum, item) => sum + item.sentCount)}',
                        icon: Icons.mark_email_read_outlined,
                        iconBackgroundColor: AppColors.successLight,
                        iconColor: AppColors.successDark,
                        variationLabel: 'envois confirmés',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                _buildStatusChart(),
                const SizedBox(height: 22),
                _buildCampaignList(campaigns, campaignWidth),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildIntro() {
    final user = context.watch<AuthProvider>().user;
    final canManage =
        user?.isAdmin == true ||
        user?.permissions.contains('admin.notifications.campaigns.manage') ==
            true ||
        user?.permissions.contains('admin.notifications.manage') == true;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppColors.heroGradient,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppColors.elevatedShadow,
      ),
      child: Stack(
        children: [
          Positioned(
            right: -14,
            top: -19,
            child: Icon(
              Icons.notifications_active_outlined,
              size: 112,
              color: AppColors.white.withValues(alpha: 0.08),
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
                  color: AppColors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'COMMUNICATION',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Vos campagnes, en un coup d’œil',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  color: Colors.white,
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                'Préparez vos messages et suivez leur diffusion dans l’application.',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  color: AppColors.white.withValues(alpha: 0.84),
                  fontSize: 12,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.white.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.info_outline,
                      color: Colors.white,
                      size: 15,
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        'L’envoi est limité aux notifications dans l’application. Push, e-mail et SMS ne sont pas activés.',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          color: AppColors.white.withValues(alpha: 0.88),
                          fontSize: 10,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: canManage ? _createDraft : null,
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppColors.primaryDark,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.add, size: 18),
                label: const Text(
                  'Nouveau brouillon',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatusChart() {
    const statuses = [
      'draft',
      'review_pending',
      'scheduled',
      'processing',
      'sent',
      'partially_sent',
      'failed',
      'cancelled',
    ];
    final counts = statuses
        .map((status) => (status, _countByStatus(status)))
        .where((entry) => entry.$2 > 0)
        .toList();
    final maxCount = counts.isEmpty
        ? 0
        : counts.map((entry) => entry.$2).reduce((a, b) => a > b ? a : b);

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
                      'Répartition des campagnes chargées',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        color: AppColors.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'Statuts des résultats récupérés par la liste',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        color: AppColors.textTertiary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '${_campaigns.length}',
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  color: AppColors.primary,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (counts.isEmpty)
            const Text(
              'Aucune donnée à représenter pour le moment.',
              style: TextStyle(
                fontFamily: 'Poppins',
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            )
          else
            ...counts.map((entry) {
              final status = entry.$1;
              final count = entry.$2;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    SizedBox(
                      width: 88,
                      child: Text(
                        _statusLabel(status),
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
                    const SizedBox(width: 10),
                    Expanded(
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: count / maxCount),
                        duration: const Duration(milliseconds: 550),
                        curve: Curves.easeOutCubic,
                        builder: (context, value, child) => ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: LinearProgressIndicator(
                            value: value,
                            minHeight: 8,
                            backgroundColor: AppColors.surface,
                            valueColor: AlwaysStoppedAnimation(
                              _statusColor(status),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: 24,
                      child: Text(
                        '$count',
                        textAlign: TextAlign.end,
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          color: AppColors.textPrimary,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildCampaignList(
    List<AdminNotificationCampaignModel> campaigns,
    double campaignWidth,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Historique des campagnes',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      color: AppColors.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 3),
                  Text(
                    'Retrouvez vos brouillons et vos envois',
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
              '$_total résultat${_total == 1 ? '' : 's'}',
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
          onChanged: (value) {
            setState(() => _query = value);
            _searchDebounce?.cancel();
            _searchDebounce = Timer(const Duration(milliseconds: 350), _load);
          },
          style: const TextStyle(
            fontFamily: 'Poppins',
            color: AppColors.textPrimary,
            fontSize: 13,
          ),
          decoration: InputDecoration(
            hintText: 'Rechercher une campagne',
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
                      _load();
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
            _buildFilterChip('Toutes', 'all'),
            _buildFilterChip('Brouillons', 'draft'),
            _buildFilterChip('Programmées', 'scheduled'),
            _buildFilterChip('Envoyées', 'sent'),
            _buildFilterChip('Échecs', 'failed'),
            _buildFilterChip('Partielles', 'partially_sent'),
            _buildFilterChip('En vérification', 'review_pending'),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _buildAudienceChip('Tous les publics', 'all'),
            _buildAudienceChip('Locataires', 'tenant'),
            _buildAudienceChip('Propriétaires', 'owner'),
          ],
        ),
        const SizedBox(height: 16),
        if (campaigns.isEmpty)
          _buildEmptyState()
        else
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: campaigns
                .map(
                  (campaign) => SizedBox(
                    width: campaignWidth,
                    child: _campaignCard(campaign),
                  ),
                )
                .toList(),
          ),
        if (_page < _lastPage)
          Center(
            child: Padding(
              padding: const EdgeInsets.only(top: 18),
              child: OutlinedButton(
                onPressed: _loadingMore ? null : () => _load(reset: false),
                child: Text(_loadingMore ? 'Chargement…' : 'Charger plus'),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildFilterChip(String label, String status) {
    final selected = _selectedStatus == status;
    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => _selectStatus(status),
      showCheckmark: false,
      labelStyle: TextStyle(
        fontFamily: 'Poppins',
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: selected ? AppColors.black : AppColors.textSecondary,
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

  Widget _buildAudienceChip(String label, String audience) {
    final selected = _selectedAudience == audience;
    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) {
        setState(() => _selectedAudience = audience);
        _load();
      },
      showCheckmark: false,
    );
  }

  Widget _buildEmptyState() {
    final hasFilters =
        _query.trim().isNotEmpty ||
        _selectedStatus != 'all' ||
        _selectedAudience != 'all';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 30),
      decoration: _cardDecoration(),
      child: Column(
        children: [
          Icon(
            hasFilters ? Icons.search_off_rounded : Icons.campaign_outlined,
            size: 38,
            color: AppColors.textTertiary,
          ),
          const SizedBox(height: 9),
          Text(
            hasFilters ? 'Aucune campagne trouvée' : 'Aucune campagne',
            style: const TextStyle(
              fontFamily: 'Poppins',
              color: AppColors.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            hasFilters
                ? 'Essayez un autre mot-clé ou un autre statut.'
                : 'Créez un brouillon pour préparer votre premier message.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Poppins',
              color: AppColors.textSecondary,
              fontSize: 11,
            ),
          ),
          if (hasFilters)
            TextButton(
              onPressed: () {
                _searchController.clear();
                setState(() {
                  _query = '';
                  _selectedStatus = 'all';
                  _selectedAudience = 'all';
                });
                _load();
              },
              child: const Text('Effacer les filtres'),
            ),
        ],
      ),
    );
  }

  Widget _campaignCard(AdminNotificationCampaign campaign) {
    final user = context.watch<AuthProvider>().user;
    final canBroadcast =
        user?.isAdmin == true ||
        user?.permissions.contains('admin.notifications.broadcast') == true;
    final canManageCampaigns =
        user?.isAdmin == true ||
        user?.permissions.contains('admin.notifications.campaigns.manage') ==
            true ||
        user?.permissions.contains('admin.notifications.manage') == true;
    final canPreview =
        canManageCampaigns ||
        canBroadcast ||
        user?.permissions.contains('admin.notifications.campaigns.preview') ==
            true;
    final canViewRecipients =
        canBroadcast ||
        canManageCampaigns ||
        user?.permissions.contains(
              'admin.notifications.campaigns.view_recipients',
            ) ==
            true;
    final canSend =
        canBroadcast &&
        campaign.status == 'draft' &&
        (!campaign.requiresApproval || campaign.approvedAt != null);
    final canCancel =
        canBroadcast &&
        ['draft', 'review_pending', 'scheduled'].contains(campaign.status);
    final canApprove =
        canBroadcast &&
        campaign.status == 'review_pending' &&
        campaign.createdBy != user?.id;
    final progress = campaign.totalRecipients == 0
        ? 0.0
        : (campaign.sentCount / campaign.totalRecipients)
              .clamp(0.0, 1.0)
              .toDouble();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.notifications_none_rounded,
                  color: AppColors.primary,
                  size: 21,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    campaign.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      color: AppColors.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      height: 1.35,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _statusBadge(campaign.status),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            campaign.body,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 12,
              height: 1.5,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 13),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              _infoChip(
                icon: Icons.groups_outlined,
                label: _audienceLabel(campaign.audience),
              ),
              ...campaign.channels.map(
                (channel) => _infoChip(
                  icon: Icons.notifications_active_outlined,
                  label: _channelLabel(channel),
                ),
              ),
            ],
          ),
          if (campaign.totalRecipients > 0 || campaign.failedCount > 0) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Progression de diffusion',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      color: AppColors.textSecondary,
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                Text(
                  '${campaign.sentCount}/${campaign.totalRecipients} envoyées',
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    color: AppColors.textPrimary,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 7),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: progress),
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeOutCubic,
              builder: (context, value, child) => ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: LinearProgressIndicator(
                  value: value,
                  minHeight: 7,
                  backgroundColor: AppColors.surface,
                  valueColor: AlwaysStoppedAnimation(
                    campaign.failedCount > 0
                        ? AppColors.warning
                        : AppColors.success,
                  ),
                ),
              ),
            ),
            if (campaign.failedCount > 0) ...[
              const SizedBox(height: 5),
              Text(
                '${campaign.failedCount} échec${campaign.failedCount == 1 ? '' : 's'}',
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  color: AppColors.error,
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ],
          if (campaign.scheduledAt != null) ...[
            const SizedBox(height: 11),
            Row(
              children: [
                const Icon(
                  Icons.schedule_outlined,
                  size: 15,
                  color: AppColors.info,
                ),
                const SizedBox(width: 5),
                Text(
                  'Programmée le ${_formatDate(campaign.scheduledAt!)}',
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    color: AppColors.infoDark,
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ],
          if (canManageCampaigns ||
              canBroadcast ||
              campaign.totalRecipients > 0)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Column(
                children: [
                  const Divider(height: 1, color: AppColors.borderColor),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      if (canPreview && campaign.status == 'draft')
                        TextButton.icon(
                          onPressed: () => _preview(campaign.id),
                          icon: const Icon(Icons.visibility_outlined, size: 17),
                          label: const Text('Prévisualiser'),
                        ),
                      if (canManageCampaigns && campaign.status == 'draft')
                        TextButton.icon(
                          onPressed: () => _submitReview(campaign.id),
                          icon: const Icon(Icons.fact_check_outlined, size: 17),
                          label: const Text('Soumettre à validation'),
                        ),
                      if (canApprove)
                        FilledButton.tonalIcon(
                          onPressed: () => _approve(campaign.id),
                          icon: const Icon(Icons.verified_outlined, size: 17),
                          label: const Text('Approuver'),
                        ),
                      if (canApprove)
                        TextButton.icon(
                          onPressed: () => _rejectReview(campaign.id),
                          icon: const Icon(Icons.undo, size: 17),
                          label: const Text('Demander des corrections'),
                        ),
                      if (canManageCampaigns && campaign.status == 'draft')
                        TextButton.icon(
                          onPressed: () => _createDraft(
                            campaign as AdminNotificationCampaignModel,
                          ),
                          icon: const Icon(Icons.edit_outlined, size: 17),
                          label: const Text('Modifier'),
                        ),
                      if (canViewRecipients && campaign.totalRecipients > 0)
                        TextButton.icon(
                          onPressed: () => _showCampaignResults(campaign.id),
                          icon: const Icon(Icons.analytics_outlined, size: 17),
                          label: const Text('Résultats'),
                        ),
                      if (canBroadcast &&
                          [
                            'failed',
                            'partial',
                            'partially_sent',
                          ].contains(campaign.status))
                        TextButton.icon(
                          onPressed: () => _retry(campaign.id),
                          icon: const Icon(Icons.refresh, size: 17),
                          label: const Text('Reprendre'),
                        ),
                      if (canSend)
                        FilledButton.tonalIcon(
                          onPressed: () => _send(campaign.id),
                          icon: const Icon(Icons.send_outlined, size: 17),
                          label: const Text('Envoyer'),
                        ),
                      if (canSend)
                        OutlinedButton.icon(
                          onPressed: () => _schedule(campaign.id),
                          icon: const Icon(Icons.schedule, size: 17),
                          label: const Text('Programmer'),
                        ),
                      if (canCancel)
                        TextButton.icon(
                          onPressed: () => _cancel(campaign.id),
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.error,
                          ),
                          icon: const Icon(Icons.cancel_outlined, size: 17),
                          label: const Text('Annuler'),
                        ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _infoChip({required IconData icon, required String label}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.borderColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppColors.textSecondary),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              fontFamily: 'Poppins',
              color: AppColors.textSecondary,
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusBadge(String status) {
    final color = _statusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        _statusLabel(status),
        style: TextStyle(
          fontFamily: 'Poppins',
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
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

  int _countByStatus(String status) => _campaigns.where((campaign) {
    if (status == 'partially_sent')
      return ['partial', 'partially_sent'].contains(campaign.status);
    if (status == 'processing')
      return ['processing', 'sending'].contains(campaign.status);
    return campaign.status == status;
  }).length;

  void _selectStatus(String status) {
    setState(() => _selectedStatus = status);
    _load();
  }

  Color _statusColor(String status) => switch (status) {
    'sent' => AppColors.successDark,
    'failed' => AppColors.errorDark,
    'partial' => AppColors.warningDark,
    'cancelled' => AppColors.statusInactiveText,
    'scheduled' || 'processing' || 'sending' => AppColors.infoDark,
    _ => AppColors.textSecondary,
  };

  String _channelLabel(String channel) => switch (channel) {
    'in_app' => 'Dans l’application',
    'push' => 'Push',
    'email' => 'E-mail',
    'sms' => 'SMS',
    _ => channel.replaceAll('_', ' '),
  };

  Future<void> _createDraft([AdminNotificationCampaignModel? editing]) async {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController(text: editing?.name ?? '');
    final titleController = TextEditingController(text: editing?.title ?? '');
    final bodyController = TextEditingController(text: editing?.body ?? '');
    var audience = editing?.audience ?? 'all';
    final created = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(
            editing == null ? 'Nouvelle campagne' : 'Modifier le brouillon',
          ),
          content: SizedBox(
            width: 420,
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameController,
                    decoration: const InputDecoration(labelText: 'Nom interne'),
                    maxLength: 255,
                    validator: (value) => (value?.trim().length ?? 0) < 3
                        ? 'Saisissez au moins 3 caractères.'
                        : null,
                  ),
                  TextFormField(
                    controller: titleController,
                    decoration: const InputDecoration(labelText: 'Titre'),
                    maxLength: 255,
                    validator: (value) => (value?.trim().length ?? 0) < 3
                        ? 'Saisissez au moins 3 caractères.'
                        : null,
                  ),
                  TextFormField(
                    controller: bodyController,
                    decoration: const InputDecoration(labelText: 'Message'),
                    minLines: 3,
                    maxLines: 5,
                    maxLength: 10000,
                    validator: (value) => value?.trim().isEmpty == true
                        ? 'Le message est requis.'
                        : null,
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: audience,
                    decoration: const InputDecoration(
                      labelText: 'Destinataires',
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'all',
                        child: Text('Tous les utilisateurs'),
                      ),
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
                      if (value != null) setDialogState(() => audience = value);
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Fermer'),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState?.validate() ?? false) {
                  Navigator.pop(dialogContext, true);
                }
              },
              child: Text(
                editing == null ? 'Créer le brouillon' : 'Enregistrer',
              ),
            ),
          ],
        ),
      ),
    );
    if (created != true) {
      nameController.dispose();
      titleController.dispose();
      bodyController.dispose();
      return;
    }
    try {
      if (editing == null) {
        await _api.createDraft(
          name: nameController.text.trim(),
          title: titleController.text.trim(),
          body: bodyController.text.trim(),
          audience: audience,
        );
      } else {
        await _api.updateDraft(
          editing.id,
          name: nameController.text.trim(),
          title: titleController.text.trim(),
          body: bodyController.text.trim(),
          audience: audience,
        );
      }
      await _load();
      _showMessage(
        editing == null ? 'Brouillon créé.' : 'Brouillon mis à jour.',
      );
    } catch (error) {
      _showMessage(error.toString());
    } finally {
      nameController.dispose();
      titleController.dispose();
      bodyController.dispose();
    }
  }

  Future<void> _preview(int id) async {
    try {
      final response = await _api.preview(id);
      final data = response['data'];
      if (!mounted || data is! Map) return;
      showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Prévisualisation de l’audience'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Comptes correspondants : ${data['audience_count'] ?? 0}'),
              Text('Admissibles : ${data['eligible_count'] ?? 0}'),
              Text('Exclus : ${data['excluded_count'] ?? 0}'),
              Text(
                'Approbation requise : ${data['requires_approval'] == true ? 'oui' : 'non'}',
              ),
              Text('Calculé le : ${data['calculated_at'] ?? '—'}'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Fermer'),
            ),
          ],
        ),
      );
    } catch (error) {
      _showMessage(error.toString());
    }
  }

  Future<void> _submitReview(int id) async {
    if (!await _confirm('Soumettre ce contenu à une approbation distincte ?'))
      return;
    try {
      await _api.submitReview(id);
      await _load();
      _showMessage('Campagne soumise à validation.');
    } catch (error) {
      _showMessage(error.toString());
    }
  }

  Future<void> _approve(int id) async {
    if (!await _confirm(
      'Approuver cette campagne et autoriser son lancement ultérieur ?',
    ))
      return;
    try {
      await _api.approve(id);
      await _load();
      _showMessage('Campagne approuvée.');
    } catch (error) {
      _showMessage(error.toString());
    }
  }

  Future<void> _rejectReview(int id) async {
    final controller = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Demander des corrections'),
        content: TextField(
          controller: controller,
          minLines: 2,
          maxLines: 4,
          decoration: const InputDecoration(labelText: 'Motif requis'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Retour'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Confirmer'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (reason == null || reason.trim().length < 5) return;
    try {
      await _api.rejectReview(id, reason.trim());
      await _load();
      _showMessage('Campagne renvoyée en brouillon avec le motif.');
    } catch (error) {
      _showMessage(error.toString());
    }
  }

  Future<void> _retry(int id) async {
    if (!await _confirm(
      'Reprendre uniquement les destinataires non traités avec succès ?',
    ))
      return;
    try {
      await _api.retry(id);
      await _load();
      _showMessage('Reprise mise en file d’attente.');
    } catch (error) {
      _showMessage(error.toString());
    }
  }

  Future<void> _showCampaignResults(int id) async {
    try {
      final results = await Future.wait([
        _api.getStatistics(id),
        _api.getRecipients(id, perPage: 20),
      ]);
      final stats = results[0]['data'];
      final recipientPage = results[1]['data'];
      final rows = recipientPage is Map ? recipientPage['data'] : null;
      if (!mounted || stats is! Map) return;
      showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Résultats de la campagne'),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Statut : ${_statusLabel('${stats['status'] ?? ''}')}'),
                  Text(
                    'Destinataires figés : ${stats['total_recipients'] ?? 0}',
                  ),
                  Text('Envois acceptés : ${stats['sent'] ?? 0}'),
                  Text('Échecs : ${stats['failed'] ?? 0}'),
                  Text('Exclus : ${stats['skipped'] ?? 0}'),
                  const SizedBox(height: 12),
                  const Text('Destinataires (20 premiers)'),
                  if (rows is List)
                    ...rows.whereType<Map>().map(
                      (row) => ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          '${(row['user'] as Map?)?['name'] ?? 'Compte indisponible'}',
                        ),
                        subtitle: Text(
                          '${row['status'] ?? ''} • ${row['channel'] ?? ''}',
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Fermer'),
            ),
          ],
        ),
      );
    } catch (error) {
      _showMessage(error.toString());
    }
  }

  Future<void> _send(int id) async {
    if (!await _confirm(
      'Envoyer cette campagne aux destinataires sélectionnés ?',
    )) {
      return;
    }
    try {
      await _api.send(id);
      await _load();
      _showMessage('Campagne mise en file d’attente.');
    } catch (error) {
      _showMessage(error.toString());
    }
  }

  Future<void> _schedule(int id) async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      firstDate: now,
      lastDate: DateTime(now.year + 3),
      initialDate: now.add(const Duration(days: 1)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(now.add(const Duration(hours: 1))),
    );
    if (time == null || !mounted) return;
    final scheduledAt = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    if (!scheduledAt.isAfter(DateTime.now())) {
      _showMessage('Choisissez une date et une heure futures.');
      return;
    }
    try {
      await _api.schedule(id, scheduledAt);
      await _load();
      _showMessage('Campagne programmée.');
    } catch (error) {
      _showMessage(error.toString());
    }
  }

  Future<void> _cancel(int id) async {
    if (!await _confirm('Annuler cette campagne ?')) return;
    try {
      await _api.cancel(id);
      await _load();
      _showMessage('Campagne annulée.');
    } catch (error) {
      _showMessage(error.toString());
    }
  }

  Future<bool> _confirm(String message) async {
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Retour'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Confirmer'),
              ),
            ],
          ),
        ) ??
        false;
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  String _audienceLabel(String audience) => switch (audience) {
    'tenant' || 'client' => 'Locataires',
    'owner' || 'seller' => 'Propriétaires',
    'delivery_driver' => 'Ancien rôle non pris en charge',
    _ => 'Tous les utilisateurs',
  };

  String _statusLabel(String status) => switch (status) {
    'review_pending' => 'En vérification',
    'scheduled' => 'Programmée',
    'processing' || 'sending' => 'En cours',
    'sent' => 'Envoyée',
    'partial' || 'partially_sent' => 'Partielle',
    'failed' => 'Échec',
    'cancelled' => 'Annulée',
    _ => 'Brouillon',
  };

  String _formatDate(DateTime date) {
    final local = date.toLocal();
    return '${local.day.toString().padLeft(2, '0')}/${local.month.toString().padLeft(2, '0')}/${local.year} ${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
  }
}
