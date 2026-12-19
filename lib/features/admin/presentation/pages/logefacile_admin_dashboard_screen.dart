import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../routes/app_routes.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../widgets/admin_scaffold.dart';
import '../../domain/entities/logefacile_admin.dart';
import '../providers/logefacile_admin_provider.dart';

class LogeFacileAdminDashboardScreen extends StatefulWidget {
  const LogeFacileAdminDashboardScreen({super.key, this.initialTab = 0});

  /// 0 = vue générale, 1 = utilisateurs, 2 = annonces.
  final int initialTab;

  @override
  State<LogeFacileAdminDashboardScreen> createState() =>
      _LogeFacileAdminDashboardScreenState();
}

class _LogeFacileAdminDashboardScreenState
    extends State<LogeFacileAdminDashboardScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  late final List<_AdminDashboardTab> _availableTabs;
  late final bool _canViewDashboard;
  late final bool _canViewUsers;
  late final bool _canViewListings;
  late final bool _canSuspendUsers;
  late final bool _canActivateUsers;
  late final bool _canModerateListings;

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().user;
    final permissions = user?.permissions.toSet() ?? <String>{};
    final isAdministrator = user?.isAdmin == true;

    _canViewDashboard =
        isAdministrator ||
        permissions.contains('admin.dashboard.view') ||
        permissions.contains('admin.reports.view');
    _canViewUsers =
        isAdministrator || permissions.contains('admin.users.view');
    _canViewListings =
        isAdministrator || permissions.contains('admin.listings.view');
    _canSuspendUsers =
        isAdministrator || permissions.contains('admin.users.suspend');
    _canActivateUsers =
        isAdministrator || permissions.contains('admin.users.update');
    _canModerateListings =
        isAdministrator ||
        permissions.contains('admin.listings.moderate') ||
        permissions.contains('admin.listings.manage');

    _availableTabs = [
      if (_canViewDashboard)
        const _AdminDashboardTab('overview', 'Vue générale'),
      if (_canViewUsers) const _AdminDashboardTab('users', 'Utilisateurs'),
      if (_canViewListings) const _AdminDashboardTab('listings', 'Annonces'),
    ];

    final requestedKey = switch (widget.initialTab) {
      1 => 'users',
      2 => 'listings',
      _ => 'overview',
    };
    final requestedIndex =
        _availableTabs.indexWhere((tab) => tab.key == requestedKey);
    _tabs = TabController(
      length: _availableTabs.isEmpty ? 1 : _availableTabs.length,
      vsync: this,
      initialIndex: requestedIndex < 0 ? 0 : requestedIndex,
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<LogeFacileAdminProvider>().loadAvailable(
        canViewDashboard: _canViewDashboard,
        canViewUsers: _canViewUsers,
        canViewListings: _canViewListings,
      );
    });
  }

  String get _currentRoute => switch (widget.initialTab) {
    1 => AppRoutes.adminUsers,
    2 => AppRoutes.adminListings,
    _ => AppRoutes.adminDashboard,
  };

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AdminScaffold(
      title: switch (widget.initialTab) {
        1 => 'Utilisateurs',
        2 => 'Annonces',
        _ => 'Vue générale',
      },
      subtitle: 'Administration LogeFacile',
      currentRoute: _currentRoute,
      onNavigate: (route) {
        if (route != _currentRoute) {
          Navigator.of(context).pushReplacementNamed(route);
        }
      },
      child: Column(
        children: [
          Material(
            color: Theme.of(context).colorScheme.surface,
            child: TabBar(
              controller: _tabs,
              isScrollable: true,
              tabs: [
                for (final tab in _availableTabs) Tab(text: tab.label),
              ],
            ),
          ),
          Expanded(
            child: Consumer<LogeFacileAdminProvider>(
              builder: (context, provider, _) {
                if (provider.loading &&
                    provider.dashboard == null &&
                    provider.users.isEmpty &&
                    provider.listings.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (provider.error != null &&
                    provider.dashboard == null &&
                    provider.users.isEmpty &&
                    provider.listings.isEmpty) {
                  return _ErrorState(
                    message: provider.error!,
                    onRetry: () => provider.loadAvailable(
                      canViewDashboard: _canViewDashboard,
                      canViewUsers: _canViewUsers,
                      canViewListings: _canViewListings,
                    ),
                  );
                }
                return TabBarView(
                  controller: _tabs,
                  children: [
                    for (final tab in _availableTabs)
                      switch (tab.key) {
                        'overview' => _OverviewTab(provider: provider),
                        'users' => _UsersTab(
                          provider: provider,
                          canSuspendUsers: _canSuspendUsers,
                          canActivateUsers: _canActivateUsers,
                        ),
                        'listings' => _ListingsTab(
                          provider: provider,
                          canModerate: _canModerateListings,
                        ),
                        _ => const SizedBox.shrink(),
                      },
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminDashboardTab {
  final String key;
  final String label;

  const _AdminDashboardTab(this.key, this.label);
}

class _OverviewTab extends StatelessWidget {
  final LogeFacileAdminProvider provider;

  const _OverviewTab({required this.provider});

  @override
  Widget build(BuildContext context) {
    final dashboard = provider.dashboard;
    if (dashboard == null) return const SizedBox.shrink();
    return RefreshIndicator(
      onRefresh: () => provider.loadAvailable(
        canViewDashboard: true,
        canViewUsers: false,
        canViewListings: false,
      ),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _StatCard('Utilisateurs', dashboard.totalUsers),
              _StatCard('Propriétaires', dashboard.totalOwners),
              _StatCard('Locataires', dashboard.totalTenants),
              _StatCard('Annonces', dashboard.totalListings),
              _StatCard('Publiées', dashboard.publishedListings),
              _StatCard('Disponibles', dashboard.availableListings),
              _StatCard('Loués', dashboard.rentedListings),
              _StatCard('Retirées', dashboard.removedListings),
            ],
          ),
        ],
      ),
    );
  }
}

class _UsersTab extends StatefulWidget {
  final LogeFacileAdminProvider provider;
  final bool canSuspendUsers;
  final bool canActivateUsers;

  const _UsersTab({
    required this.provider,
    required this.canSuspendUsers,
    required this.canActivateUsers,
  });

  @override
  State<_UsersTab> createState() => _UsersTabState();
}

class _UsersTabState extends State<_UsersTab> {
  String _search = '';
  String _status = '';

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: widget.provider.loadUsers,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            decoration: const InputDecoration(
              labelText: 'Rechercher un compte',
              prefixIcon: Icon(Icons.search),
            ),
            onSubmitted: (value) {
              _search = value.trim();
              widget.provider.loadUsers(search: _search, status: _status);
            },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _status,
            decoration: const InputDecoration(labelText: 'Statut'),
            items: const [
              DropdownMenuItem(value: '', child: Text('Tous')),
              DropdownMenuItem(value: 'active', child: Text('Actifs')),
              DropdownMenuItem(value: 'deactivated', child: Text('Désactivés')),
            ],
            onChanged: (value) {
              _status = value ?? '';
              widget.provider.loadUsers(search: _search, status: _status);
            },
          ),
          const SizedBox(height: 12),
          ...widget.provider.users.map(
            (user) => Card(
              child: ListTile(
                title: Text(user.name),
                subtitle: Text(
                  '${user.email}\n${user.roles.join(", ")} • ${user.accountStatus}',
                ),
                isThreeLine: true,
                trailing: (user.isActive
                        ? widget.canSuspendUsers
                        : widget.canActivateUsers)
                    ? ElevatedButton(
                        onPressed: widget.provider.actionLoading
                            ? null
                            : () => widget.provider.toggleUser(user),
                        child: Text(user.isActive ? 'Désactiver' : 'Réactiver'),
                      )
                    : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ListingsTab extends StatefulWidget {
  final LogeFacileAdminProvider provider;
  final bool canModerate;

  const _ListingsTab({required this.provider, required this.canModerate});

  @override
  State<_ListingsTab> createState() => _ListingsTabState();
}

class _ListingsTabState extends State<_ListingsTab> {
  String _search = '';
  String _moderationStatus = '';

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: widget.provider.loadListings,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            decoration: const InputDecoration(
              labelText: 'Rechercher une annonce',
              prefixIcon: Icon(Icons.search),
            ),
            onSubmitted: (value) {
              _search = value.trim();
              widget.provider.loadListings(
                search: _search,
                moderationStatus: _moderationStatus,
              );
            },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _moderationStatus,
            decoration: const InputDecoration(labelText: 'Modération'),
            items: const [
              DropdownMenuItem(value: '', child: Text('Tous')),
              DropdownMenuItem(value: 'normal', child: Text('Normal')),
              DropdownMenuItem(value: 'flagged', child: Text('Signalé')),
              DropdownMenuItem(value: 'removed', child: Text('Retiré')),
            ],
            onChanged: (value) {
              _moderationStatus = value ?? '';
              widget.provider.loadListings(
                search: _search,
                moderationStatus: _moderationStatus,
              );
            },
          ),
          const SizedBox(height: 12),
          ...widget.provider.listings.map(
            (listing) => Card(
              child: ListTile(
                title: Text(listing.title),
                subtitle: Text(
                  '${listing.neighborhood} • ${listing.monthlyRent > 0 ? '${listing.monthlyRent.toStringAsFixed(0)} ${listing.currency}' : 'Loyer à compléter'}\n'
                  '${listing.status} • modération: ${listing.moderationStatus}',
                ),
                isThreeLine: true,
                onTap: () => Navigator.pushNamed(
                  context,
                  AppRoutes.adminListingDetail,
                  arguments: {'listingId': listing.id},
                ),
                trailing: !widget.canModerate
                    ? null
                    : listing.moderationStatus == 'removed'
                    ? TextButton(
                        onPressed: widget.provider.actionLoading
                            ? null
                            : () => widget.provider.moderateListing(
                                listing,
                                'normal',
                                null,
                              ),
                        child: const Text('Restaurer'),
                      )
                    : TextButton(
                        onPressed: widget.provider.actionLoading
                            ? null
                            : () => _confirmRemoval(
                                context,
                                widget.provider,
                                listing,
                              ),
                        child: const Text('Retirer'),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmRemoval(
    BuildContext context,
    LogeFacileAdminProvider provider,
    AdminListingSummary listing,
  ) async {
    final controller = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Retirer cette annonce ?'),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: const InputDecoration(labelText: 'Motif obligatoire'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Retirer'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (reason != null && reason.length >= 5) {
      await provider.moderateListing(listing, 'removed', reason);
    } else if (reason != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Le motif doit contenir au moins 5 caractères.'),
        ),
      );
    }
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final int value;

  const _StatCard(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 150,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('$value', style: Theme.of(context).textTheme.headlineSmall),
              Text(label),
            ],
          ),
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final Future<void> Function() onRetry;

  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: onRetry, child: const Text('Réessayer')),
          ],
        ),
      ),
    );
  }
}
