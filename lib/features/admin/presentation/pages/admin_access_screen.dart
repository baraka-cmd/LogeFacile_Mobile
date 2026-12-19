import 'package:dio/dio.dart';
import 'package:provider/provider.dart';
import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../routes/app_routes.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/sources/admin_marketplace_api.dart';
import '../../data/sources/admin_governance_api.dart';
import '../widgets/admin_scaffold.dart';

class AdminAccessScreen extends StatefulWidget {
  const AdminAccessScreen({super.key});

  @override
  State<AdminAccessScreen> createState() => _AdminAccessScreenState();
}

class _AdminAccessScreenState extends State<AdminAccessScreen> {
  final _api = AdminMarketplaceApi();
  final _historyApi = AdminGovernanceApi();
  final _staffSearchController = TextEditingController();
  List<Map<String, dynamic>> _permissions = [];
  List<Map<String, dynamic>> _roles = [];
  List<Map<String, dynamic>> _staff = [];
  List<Map<String, dynamic>> _history = [];
  bool _historyLoading = false;
  String? _historyError;
  final Set<String> _selected = {};
  int _assignedUsers = 0;
  int? _staffRoleVersion;
  bool _loading = true;
  bool _saving = false;
  bool _staffLoading = false;
  bool _staffHasMore = false;
  int _staffPage = 1;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _staffSearchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final values = await Future.wait([
        _api.getManageablePermissions(),
        _api.getStaffRole(),
        _api.getAccessRoles(),
      ]);
      final role = values[1] as Map<String, dynamic>;
      final roles = values[2] as List<Map<String, dynamic>>;
      final mergedPermissions = <String, Map<String, dynamic>>{};

      for (final item in (values[0] as List).whereType<Map>()) {
        final permission = Map<String, dynamic>.from(item);
        final name = permission['name'] as String?;
        if (name != null) mergedPermissions[name] = permission;
      }

      for (final source in [role, ...roles]) {
        for (final item in (source['permissions'] as List? ?? const [])
            .whereType<Map>()) {
          final permission = Map<String, dynamic>.from(item);
          final name = permission['name'] as String?;
          if (name == null) continue;
          mergedPermissions.putIfAbsent(name, () => {
                ...permission,
                'assignable': permission['assignable'] == true &&
                    permission['is_active'] != false,
                'known': permission['known'] == true,
                'legacy': permission['legacy'] == true ||
                    permission['known'] != true,
              });
        }
      }

      final allPermissions = mergedPermissions.values.toList()
        ..sort((a, b) {
          final groupOrder = (a['group'] as String? ?? '')
              .compareTo(b['group'] as String? ?? '');
          return groupOrder != 0
              ? groupOrder
              : (a['name'] as String? ?? '')
                  .compareTo(b['name'] as String? ?? '');
        });
      final assignedPermissions = (role['permissions'] as List? ?? const [])
          .whereType<Map>()
          .map((item) => item['name'])
          .whereType<String>()
          .toSet();

      if (!mounted) return;
      setState(() {
        _permissions = allPermissions;
        _selected
          ..clear()
          ..addAll(assignedPermissions);
        _assignedUsers = (role['assigned_users_count'] as num?)?.toInt() ?? 0;
        _staffRoleVersion = (role['lock_version'] as num?)?.toInt();
        _roles = roles;
        _loading = false;
      });
      await _searchStaff();
      if (mounted) await _loadHistory();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = _friendlyAccessError(error);
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final grouped = <String, List<Map<String, dynamic>>>{};
    for (final permission in _permissions) {
      final group = permission['group'] as String? ?? 'other';
      grouped.putIfAbsent(group, () => []).add(permission);
    }

    return AdminScaffold(
      title: 'Droits du personnel',
      subtitle: 'Configurer le rôle administratif limité',
      currentRoute: AppRoutes.adminAccess,
      onNavigate: (route) {
        if (route.isNotEmpty) Navigator.of(context).pushNamed(route);
      },
      child: DefaultTabController(
        length: 4,
        child: ColoredBox(
          color: AppColors.surfaceAlt,
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
              ? _message(_error!, action: 'Réessayer', onPressed: _load)
              : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                    child: _accessSummary(),
                  ),
                  Container(
                    margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.borderColor),
                    ),
                    child: TabBar(
                      isScrollable: true,
                      tabAlignment: TabAlignment.start,
                      dividerColor: Colors.transparent,
                      indicatorSize: TabBarIndicatorSize.tab,
                      indicatorPadding: const EdgeInsets.all(3),
                      indicator: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      labelColor: AppColors.primary,
                      unselectedLabelColor: AppColors.textSecondary,
                      labelStyle: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                      unselectedLabelStyle: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                      tabs: const [
                        Tab(text: 'Personnel'),
                        Tab(text: 'Rôles personnalisés'),
                        Tab(text: 'Affectations'),
                        Tab(text: 'Historique'),
                      ],
                    ),
                  ),
                  Expanded(
                    child: TabBarView(
                      children: [
                        _staffRolePermissions(grouped),
                        _customRolesTab(),
                        _staffAssignmentsTab(),
                        _historyTab(),
                      ],
                    ),
                  ),
                ],
              ),
        ),
      ),
    );
  }

  Widget _accessSummary() {
    final progress = _permissions.isEmpty
        ? 0.0
        : (_selected.length / _permissions.length).clamp(0.0, 1.0).toDouble();

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderColor),
        boxShadow: AppColors.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.admin_panel_settings_outlined,
                  color: AppColors.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Accès du personnel',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$_assignedUsers comptes concernés',
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surfaceAlt,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${_selected.length}/${_permissions.length}',
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: progress),
              duration: const Duration(milliseconds: 400),
              curve: Curves.easeOutCubic,
              builder: (context, value, child) => LinearProgressIndicator(
                value: value,
                minHeight: 7,
                backgroundColor: AppColors.surface,
                color: AppColors.primary,
              ),
            ),
          ),
          const SizedBox(height: 7),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Droits sélectionnés',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 10,
                    color: AppColors.textTertiary,
                  ),
                ),
              ),
              Text(
                '${_permissions.length} disponibles',
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 10,
                  color: AppColors.textTertiary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _staffRolePermissions(
    Map<String, List<Map<String, dynamic>>> grouped,
  ) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'Permissions accessibles',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Text(
                '${_selected.length} droit${_selected.length > 1 ? 's' : ''} actif${_selected.length > 1 ? 's' : ''}',
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ),
        Container(
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
          decoration: BoxDecoration(
            color: AppColors.primarySoft.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.primary.withValues(alpha: 0.12)),
          ),
          child: const Row(
            children: [
              Icon(
                Icons.info_outline_rounded,
                size: 19,
                color: AppColors.primary,
              ),
              SizedBox(width: 9),
              Expanded(
                child: Text(
                  'Les administrateurs principaux conservent tous les accès.',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 10,
                    height: 1.4,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: grouped.isEmpty
              ? _message('Aucun droit configurable pour le moment.')
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  children: grouped.entries.map((entry) {
                    final selectedCount = entry.value
                        .where(
                          (permission) => _selected.contains(
                            permission['name'] as String? ?? '',
                          ),
                        )
                        .length;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.fromLTRB(13, 13, 13, 8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(17),
                        border: Border.all(color: AppColors.borderColor),
                        boxShadow: AppColors.softShadow,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceAlt,
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                child: Icon(
                                  _groupIcon(entry.key),
                                  size: 18,
                                  color: AppColors.primary,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  _groupLabel(entry.key),
                                  style: const TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                              Text(
                                '$selectedCount/${entry.value.length}',
                                style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textTertiary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          ...entry.value.map(_permissionTile),
                        ],
                      ),
                    );
                  }).toList(),
                ),
        ),
        SafeArea(
          top: false,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(
                top: BorderSide(color: AppColors.borderColor.withValues(alpha: 0.8)),
              ),
            ),
            child: FilledButton.icon(
              onPressed: _saving ? null : _save,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(
                _saving
                    ? 'Enregistrement...'
                    : 'Enregistrer les droits',
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _customRolesTab() {
    final customRoles = _roles
        .where((role) => (role['name'] as String? ?? '').startsWith('admin_custom_'))
        .toList();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Rôles sur mesure',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${customRoles.length} rôle${customRoles.length > 1 ? 's' : ''} créé${customRoles.length > 1 ? 's' : ''}',
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              FilledButton.tonalIcon(
                onPressed: () => _editRole(),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Créer'),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  textStyle: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: customRoles.isEmpty
              ? _message('Aucun rôle personnalisé pour le moment.')
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 2, 16, 20),
                  itemCount: customRoles.length,
                  itemBuilder: (context, index) {
                    return _customRoleCard(customRoles[index]);
                  },
                ),
        ),
      ],
    );
  }

  Widget _customRoleCard(Map<String, dynamic> role) {
    final permissions = (role['permissions'] as List? ?? const [])
        .whereType<Map>()
        .length;
    final assignedUsers = role['assigned_users_count']?.toString() ?? '0';
    final isActive = role['is_active'] == true;
    final description = role['description'] as String? ?? '';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: AppColors.borderColor),
        boxShadow: AppColors.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.shield_outlined,
                  color: AppColors.primary,
                  size: 21,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        role['display_name'] as String? ?? 'Rôle sans nom',
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (description.trim().isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          description,
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 10,
                            color: AppColors.textSecondary,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Actions sur le rôle',
                onSelected: (action) {
                  if (action == 'edit') _editRole(role);
                  if (action == 'delete') _deleteRole(role);
                },
                icon: const Icon(
                  Icons.more_horiz_rounded,
                  color: AppColors.textSecondary,
                ),
                itemBuilder: (context) => const [
                  PopupMenuItem(value: 'edit', child: Text('Modifier')),
                  PopupMenuItem(value: 'delete', child: Text('Supprimer')),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              _accessTag(
                icon: Icons.key_outlined,
                label:
                    '$permissions droit${permissions > 1 ? 's' : ''}',
                color: AppColors.primary,
                background: AppColors.primarySoft,
              ),
              _accessTag(
                icon: Icons.people_outline_rounded,
                label:
                    '$assignedUsers membre${assignedUsers == '1' ? '' : 's'}',
                color: AppColors.infoDark,
                background: AppColors.infoLight,
              ),
              _accessTag(
                icon: isActive
                    ? Icons.check_circle_outline_rounded
                    : Icons.pause_circle_outline_rounded,
                label: isActive ? 'Actif' : 'Inactif',
                color: isActive
                    ? AppColors.successDark
                    : AppColors.textSecondary,
                background: isActive
                    ? AppColors.successLight
                    : AppColors.surface,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _accessTag({
    required IconData icon,
    required String label,
    required Color color,
    required Color background,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _loadHistory() async {
    if (mounted) {
      setState(() {
        _historyLoading = true;
        _historyError = null;
      });
    }
    try {
      final entries = await _historyApi.getAuditLogs(
        'logs',
        filters: {'module': 'users', 'per_page': 100},
      );
      final accessActions = entries.where((entry) {
        final action = entry['action']?.toString() ?? '';
        return action == 'update_staff_permissions' ||
            action == 'create_admin_role' ||
            action == 'update_admin_role' ||
            action == 'delete_admin_role' ||
            action == 'update_admin_staff_roles';
      }).toList();
      if (!mounted) return;
      setState(() {
        _history = accessActions;
        _historyLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _historyError = _friendlyAccessError(error);
        _historyLoading = false;
      });
    }
  }

  Widget _historyTab() {
    if (_historyLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_historyError != null) {
      return _message(
        'Impossible de charger l’historique des accès : $_historyError',
        action: 'Réessayer',
        onPressed: _loadHistory,
      );
    }
    if (_history.isEmpty) {
      return _message('Aucune modification des accès administratifs enregistrée.');
    }

    return RefreshIndicator(
      onRefresh: _loadHistory,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
        itemCount: _history.length,
        itemBuilder: (context, index) {
          final entry = _history[index];
          final action = entry['action']?.toString() ?? 'Modification d’accès';
          final actor = entry['actor']?.toString() ?? 'Compte inconnu';
          final description = entry['description']?.toString() ?? '';
          final targetType = entry['target_type']?.toString() ?? '';
          final targetId = entry['target_id']?.toString() ?? '';
          final createdAt = DateTime.tryParse(
            entry['created_at']?.toString() ?? '',
          );
          final successful = entry['is_successful'] == true;

          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: AppColors.borderColor),
              boxShadow: AppColors.softShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        action.replaceAll('_', ' '),
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    _permissionTag(successful ? 'Réussi' : 'Échec',
                        isCritical: !successful),
                  ],
                ),
                if (description.isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Text(
                    description,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 10,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  'Acteur : $actor',
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 10,
                    color: AppColors.textSecondary,
                  ),
                ),
                if (targetType.isNotEmpty || targetId.isNotEmpty)
                  Text(
                    'Cible : $targetType #$targetId',
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 9,
                      color: AppColors.textTertiary,
                    ),
                  ),
                if (createdAt != null)
                  Text(
                    'Date : ${createdAt.toLocal().toString().substring(0, 16)}',
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 9,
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

  Widget _staffAssignmentsTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Membres du personnel',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  Text(
                    '${_staff.length} chargé${_staff.length == 1 ? '' : 's'}',
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textTertiary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _staffSearchController,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _searchStaff(),
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12,
                  color: AppColors.textPrimary,
                ),
                decoration: InputDecoration(
                  hintText: 'Rechercher par nom ou e-mail',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: IconButton(
                    tooltip: 'Rechercher',
                    onPressed: _searchStaff,
                    icon: const Icon(Icons.arrow_forward_rounded),
                  ),
                  filled: true,
                  fillColor: Colors.white,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 13),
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
            ],
          ),
        ),
        Expanded(
          child: _staffLoading
              ? const Center(child: CircularProgressIndicator())
              : _staff.isEmpty
              ? _message('Aucun membre du personnel administratif.')
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 2, 16, 20),
                  itemCount: _staff.length + (_staffHasMore ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == _staff.length) {
                      return Padding(
                        padding: const EdgeInsets.only(top: 4, bottom: 12),
                        child: OutlinedButton.icon(
                          onPressed: _staffLoading
                              ? null
                              : () => _searchStaff(loadMore: true),
                          icon: const Icon(Icons.expand_more_rounded),
                          label: const Text('Charger plus de personnel'),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(46),
                            side: const BorderSide(
                              color: AppColors.borderColor,
                            ),
                            foregroundColor: AppColors.textSecondary,
                          ),
                        ),
                      );
                    }
                    final staff = _staff[index];
                    final roles = (staff['roles'] as List? ?? const [])
                        .whereType<Map>()
                        .map((role) => role['display_name'] as String? ?? '')
                        .where((name) => name.isNotEmpty)
                        .toList();
                    final name = staff['name'] as String? ?? 'Personnel';
                    final email =
                        staff['email'] as String? ?? 'Adresse e-mail non renseignée';

                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(13),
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
                              CircleAvatar(
                                radius: 21,
                                backgroundColor: AppColors.primarySoft,
                                child: Text(
                                  _initials(name),
                                  style: const TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      name,
                                      style: const TextStyle(
                                        fontFamily: 'Poppins',
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textPrimary,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      email,
                                      style: const TextStyle(
                                        fontFamily: 'Poppins',
                                        fontSize: 10,
                                        color: AppColors.textSecondary,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 4),
                              IconButton.filledTonal(
                                tooltip: 'Gérer les rôles',
                                onPressed: () => _assignRoles(staff),
                                icon: const Icon(
                                  Icons.manage_accounts_outlined,
                                  size: 19,
                                ),
                                style: IconButton.styleFrom(
                                  foregroundColor: AppColors.primary,
                                  backgroundColor: AppColors.primarySoft,
                                  fixedSize: const Size(40, 40),
                                ),
                              ),
                            ],
                          ),
                          if (roles.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 7,
                              runSpacing: 7,
                              children: roles
                                  .map(
                                    (role) => _accessTag(
                                      icon: Icons.badge_outlined,
                                      label: role,
                                      color: AppColors.infoDark,
                                      background: AppColors.infoLight,
                                    ),
                                  )
                                  .toList(),
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _permissionTile(Map<String, dynamic> permission) {
    final name = permission['name'] as String? ?? '';
    final isSelected = _selected.contains(name);
    final sensitivity = permission['sensitivity'] as String? ?? 'normal';
    final isLegacy = permission['legacy'] == true;
    final isAssignable = permission['assignable'] == true &&
        permission['is_active'] != false;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      margin: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(
        color: isSelected
            ? AppColors.primarySoft.withValues(alpha: 0.4)
            : AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: isSelected
              ? AppColors.primary.withValues(alpha: 0.25)
              : AppColors.borderColor.withValues(alpha: 0.7),
        ),
      ),
      child: CheckboxListTile(
        value: isSelected,
        dense: true,
        visualDensity: const VisualDensity(vertical: -1),
        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        controlAffinity: ListTileControlAffinity.leading,
        activeColor: AppColors.primary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
        title: Text(
          permission['display_name'] as String? ?? name,
          style: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              name,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 9,
                color: AppColors.textTertiary,
              ),
            ),
            if (sensitivity != 'normal' || isLegacy)
              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Wrap(
                  spacing: 5,
                  runSpacing: 3,
                  children: [
                    if (sensitivity != 'normal')
                      _permissionTag(
                        sensitivity == 'critical' ? 'Droit critique' : 'Droit sensible',
                        isCritical: sensitivity == 'critical',
                      ),
                    if (permission['known'] == false)
                      _permissionTag('Permission inconnue', isCritical: true),
                    if (isLegacy) _permissionTag('Permission héritée'),
                  ],
                ),
              ),
          ],
        ),
        onChanged: isAssignable
            ? (selected) {
                setState(() {
                  if (selected == true) {
                    _selected.add(name);
                  } else {
                    _selected.remove(name);
                  }
                });
              }
            : null,
      ),
    );
  }

  Future<bool> _confirmSensitivePermissions(Iterable<String> names) async {
    final selectedNames = names.toSet();
    final sensitive = _permissions.where((permission) {
      final name = permission['name'] as String? ?? '';
      return selectedNames.contains(name) &&
          (permission['sensitivity'] as String? ?? 'normal') != 'normal';
    }).toList();

    if (sensitive.isEmpty) return true;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmer les droits sensibles'),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Les permissions suivantes donnent accès à des opérations ou données sensibles :',
              ),
              const SizedBox(height: 10),
              ...sensitive.map((permission) {
                final label = permission['display_name'] as String? ??
                    permission['name'] as String? ??
                    'Permission';
                final level = permission['sensitivity'] == 'critical'
                    ? 'Critique'
                    : 'Sensible';
                return Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text('• $label — $level'),
                );
              }),
              const SizedBox(height: 8),
              const Text('Confirmez-vous explicitement cette attribution ?'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirmer les droits'),
          ),
        ],
      ),
    );

    return confirmed == true;
  }

  Widget _permissionTag(String label, {bool isCritical = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: isCritical
            ? AppColors.error.withValues(alpha: 0.09)
            : AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 8,
          fontWeight: FontWeight.w600,
          color: isCritical ? AppColors.error : AppColors.textSecondary,
        ),
      ),
    );
  }

  String _groupLabel(String group) {
    switch (group) {
      case 'dashboard':
        return 'Tableau de bord';
      case 'listings':
        return 'Annonces immobilières';
      case 'listing_reviews':
        return 'Avis et signalements';
      case 'notifications':
        return 'Notifications';
      case 'content':
        return 'Contenu de la plateforme';
      case 'reports':
        return 'Rapports';
      case 'settings':
        return 'Paramètres';
      case 'banners':
        return 'Bannières';
      case 'legal':
        return 'Documents légaux';
      case 'faq':
        return 'Questions fréquentes';
      case 'sellers':
        return 'Propriétaires et profils';
      case 'kyc':
        return 'Conformité KYC';
      case 'users':
        return 'Utilisateurs';
      case 'audit':
        return 'Journal administratif';
      default:
        if (group == 'other') return 'Autres permissions';
        return group;
    }
  }

  IconData _groupIcon(String group) {
    switch (group) {
      case 'dashboard':
        return Icons.dashboard_outlined;
      case 'listings':
        return Icons.home_work_outlined;
      case 'listing_reviews':
        return Icons.rate_review_outlined;
      case 'notifications':
        return Icons.notifications_outlined;
      case 'content':
        return Icons.article_outlined;
      case 'reports':
        return Icons.analytics_outlined;
      case 'settings':
        return Icons.settings_outlined;
      case 'banners':
        return Icons.image_outlined;
      case 'legal':
        return Icons.gavel_outlined;
      case 'faq':
        return Icons.help_outline_rounded;
      case 'sellers':
        return Icons.storefront_outlined;
      case 'kyc':
        return Icons.verified_user_outlined;
      case 'users':
        return Icons.people_outline_rounded;
      case 'audit':
        return Icons.fact_check_outlined;
      default:
        return Icons.tune_rounded;
    }
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((part) => part.isNotEmpty);
    final values = parts.take(2).map((part) => part[0].toUpperCase()).join();
    return values.isEmpty ? '?' : values;
  }

  Future<void> _refreshCurrentProfile() async {
    if (!mounted) return;
    await context.read<AuthProvider>().refreshProfile();
  }

  String _friendlyAccessError(Object error) {
    if (error is DioException) {
      final status = error.response?.statusCode;
      switch (status) {
        case 401:
          return 'Votre session a expiré. Reconnectez-vous.';
        case 403:
          return 'Votre compte ne possède pas les autorisations nécessaires.';
        case 409:
          return 'Les accès ont changé depuis leur chargement. Rechargez la page avant de réessayer.';
        case 422:
          return 'Certaines permissions ne sont plus disponibles. Rechargez les données.';
        case 500:
          return 'Une erreur du serveur est survenue. Réessayez plus tard.';
      }

      final data = error.response?.data;
      if (data is Map && data['message'] is String) {
        return data['message'] as String;
      }
    }

    return error.toString();
  }

  Widget _message(String message, {String? action, VoidCallback? onPressed}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(22),
              ),
              child: const Icon(
                Icons.admin_panel_settings_outlined,
                size: 31,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 13,
                height: 1.5,
                color: AppColors.textSecondary,
              ),
            ),
            if (action != null) ...[
              const SizedBox(height: 12),
              FilledButton.tonal(
                onPressed: onPressed,
                child: Text(action),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _searchStaff({bool loadMore = false}) async {
    setState(() => _staffLoading = true);
    try {
      final response = await _api.getAdminStaff(
        search: _staffSearchController.text,
        page: loadMore ? _staffPage + 1 : 1,
      );
      final records = response['data'];
      if (records is! List) {
        throw const FormatException('Format de liste du personnel invalide.');
      }
      final staff = records
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
      if (mounted) {
        setState(() {
          _staff = loadMore ? [..._staff, ...staff] : staff;
          _staffPage = (response['current_page'] as num?)?.toInt() ?? 1;
          _staffHasMore =
              (response['current_page'] as num?)?.toInt() !=
              (response['last_page'] as num?)?.toInt();
        });
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Recherche impossible : ${_friendlyAccessError(error)}')),
        );
      }
    } finally {
      if (mounted) setState(() => _staffLoading = false);
    }
  }

  Future<void> _editRole([Map<String, dynamic>? role]) async {
    final displayNameController = TextEditingController(
      text: role?['display_name'] as String? ?? '',
    );
    final descriptionController = TextEditingController(
      text: role?['description'] as String? ?? '',
    );
    final slugController = TextEditingController();
    final selected = (role?['permissions'] as List? ?? const [])
        .whereType<Map>()
        .map((item) => item['name'])
        .whereType<String>()
        .toSet();
    var active = role?['is_active'] as bool? ?? true;

    final payload = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(role == null ? 'Créer un rôle' : 'Modifier le rôle'),
          content: SizedBox(
            width: 520,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: displayNameController,
                    decoration: const InputDecoration(labelText: 'Nom du rôle'),
                  ),
                  if (role == null)
                    TextField(
                      controller: slugController,
                      decoration: const InputDecoration(
                        labelText: 'Identifiant (ex. gestion-commandes)',
                      ),
                    ),
                  TextField(
                    controller: descriptionController,
                    decoration: const InputDecoration(labelText: 'Description'),
                    maxLines: 2,
                  ),
                  if (role != null)
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Rôle actif'),
                      value: active,
                      onChanged: (value) =>
                          setDialogState(() => active = value),
                    ),
                  const Divider(),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Permissions',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  SizedBox(
                    height: 280,
                    child: ListView(
                      shrinkWrap: true,
                      children: _permissions.map((permission) {
                        final name = permission['name'] as String? ?? '';
                        return CheckboxListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          value: selected.contains(name),
                          title: Text(
                            permission['display_name'] as String? ?? name,
                            style: const TextStyle(fontSize: 13),
                          ),
                          subtitle: (permission['sensitivity'] == 'normal' &&
                                  permission['legacy'] != true)
                              ? null
                              : Text(
                                  [
                                    if (permission['sensitivity'] == 'critical')
                                      'Droit critique',
                                    if (permission['sensitivity'] == 'high')
                                      'Droit sensible',
                                    if (permission['known'] == false)
                                      'Permission inconnue — conservée',
                                    if (permission['legacy'] == true)
                                      'Permission héritée',
                                  ].join(' · '),
                                  style: const TextStyle(fontSize: 10),
                                ),
                          onChanged: permission['assignable'] == true &&
                                  permission['is_active'] != false
                              ? (value) => setDialogState(() {
                                  if (value == true) {
                                    selected.add(name);
                                  } else {
                                    selected.remove(name);
                                  }
                                })
                              : null,
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () {
                final value = <String, dynamic>{
                  'display_name': displayNameController.text.trim(),
                  'description': descriptionController.text.trim(),
                  'permission_names': selected
                      .where((name) => _permissions.any((permission) =>
                          permission['name'] == name &&
                          permission['assignable'] == true &&
                          permission['is_active'] != false))
                      .toList()
                    ..sort(),
                };
                if (role == null) {
                  value['slug'] = slugController.text.trim();
                } else {
                  value['is_active'] = active;
                  value['expected_version'] =
                      (role['lock_version'] as num?)?.toInt() ?? 0;
                }
                Navigator.pop(context, value);
              },
              child: const Text('Enregistrer'),
            ),
          ],
        ),
      ),
    );
    displayNameController.dispose();
    descriptionController.dispose();
    slugController.dispose();
    if (payload == null) return;
    final permissionNames = (payload['permission_names'] as List).cast<String>();
    if (!await _confirmSensitivePermissions(permissionNames)) return;

    setState(() => _saving = true);
    try {
      if (role == null) {
        await _api.createAccessRole(payload);
      } else {
        await _api.updateAccessRole(role['id'] as int, payload);
      }
      await _refreshCurrentProfile();
      await _load();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Enregistrement impossible : ${_friendlyAccessError(error)}')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _deleteRole(Map<String, dynamic> role) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer ce rôle ?'),
        content: Text(
          'Le rôle « ${role['display_name']} » sera supprimé définitivement '
          'de la liste des rôles disponibles.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _api.deleteAccessRole(role['id'] as int);
      await _refreshCurrentProfile();
      await _load();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Suppression impossible : ${_friendlyAccessError(error)}')),
        );
      }
    }
  }

  Future<void> _assignRoles(Map<String, dynamic> staff) async {
    final customRoles = _roles
        .where(
          (role) =>
              (role['name'] as String? ?? '').startsWith('admin_custom_') &&
              role['is_active'] == true,
        )
        .toList();
    final selected = (staff['roles'] as List? ?? const [])
        .whereType<Map>()
        .map((role) => role['name'])
        .whereType<String>()
        .toSet();
    final result = await showDialog<Set<String>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Rôles de ${staff['name']}'),
          content: SizedBox(
            width: 420,
            child: customRoles.isEmpty
                ? const Text('Créez d’abord un rôle personnalisé.')
                : ListView(
                    shrinkWrap: true,
                    children: customRoles.map((role) {
                      final name = role['name'] as String;
                      return CheckboxListTile(
                        value: selected.contains(name),
                        title: Text(role['display_name'] as String? ?? name),
                        onChanged: (value) => setDialogState(() {
                          if (value == true) {
                            selected.add(name);
                          } else {
                            selected.remove(name);
                          }
                        }),
                      );
                    }).toList(),
                  ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, selected),
              child: const Text('Enregistrer'),
            ),
          ],
        ),
      ),
    );
    if (result == null) return;

    try {
      await _api.updateAdminStaffRoles(
        staff['id'] as int,
        result.toList()..sort(),
      );
      await _refreshCurrentProfile();
      await _searchStaff();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Affectation impossible : ${_friendlyAccessError(error)}')),
        );
      }
    }
  }

  Future<void> _save() async {
    final selectedAssignable = _permissions
        .where((permission) =>
            _selected.contains(permission['name']) &&
            permission['assignable'] == true &&
            permission['is_active'] != false)
        .map((permission) => permission['name'] as String)
        .toList()
      ..sort();
    final expectedVersion = _staffRoleVersion;
    if (expectedVersion == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Version des droits indisponible. Rechargez la page.')),
      );
      return;
    }
    if (!await _confirmSensitivePermissions(selectedAssignable)) return;
    setState(() => _saving = true);
    try {
      await _api.updateStaffPermissions(
        selectedAssignable,
        expectedVersion: expectedVersion,
      );
      await _refreshCurrentProfile();
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Droits du personnel enregistrés.')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Enregistrement impossible : ${_friendlyAccessError(error)}')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

}
