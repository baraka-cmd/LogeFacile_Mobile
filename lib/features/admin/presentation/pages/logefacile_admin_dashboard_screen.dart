import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../routes/app_routes.dart';
import '../../domain/entities/logefacile_admin.dart';
import '../providers/logefacile_admin_provider.dart';

class LogeFacileAdminDashboardScreen extends StatefulWidget {
  const LogeFacileAdminDashboardScreen({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  State<LogeFacileAdminDashboardScreen> createState() =>
      _LogeFacileAdminDashboardScreenState();
}

class _LogeFacileAdminDashboardScreenState
    extends State<LogeFacileAdminDashboardScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(
      length: 3,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 2).toInt(),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<LogeFacileAdminProvider>().loadAll();
    });
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Administration LogeFacile'),
        actions: [
          IconButton(
            tooltip: 'Superviser les avis des logements',
            onPressed: () => Navigator.pushNamed(context, AppRoutes.adminListingReviews),
            icon: const Icon(Icons.rate_review_outlined),
          ),
        ],
        bottom: TabBar(
          controller: _tabs,
          tabs: const [
            Tab(text: 'Vue globale'),
            Tab(text: 'Utilisateurs'),
            Tab(text: 'Annonces'),
          ],
        ),
      ),
      body: Consumer<LogeFacileAdminProvider>(
        builder: (context, provider, _) {
          if (provider.loading && provider.dashboard == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (provider.error != null && provider.dashboard == null) {
            return _ErrorState(
              message: provider.error!,
              onRetry: provider.loadAll,
            );
          }
          return TabBarView(
            controller: _tabs,
            children: [
              _OverviewTab(provider: provider),
              _UsersTab(provider: provider),
              _ListingsTab(provider: provider),
            ],
          );
        },
      ),
    );
  }
}

class _OverviewTab extends StatelessWidget {
  final LogeFacileAdminProvider provider;

  const _OverviewTab({required this.provider});

  @override
  Widget build(BuildContext context) {
    final dashboard = provider.dashboard;
    if (dashboard == null) return const SizedBox.shrink();
    return RefreshIndicator(
      onRefresh: provider.loadAll,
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

  const _UsersTab({required this.provider});

  @override
  State<_UsersTab> createState() => _UsersTabState();
}

class _UsersTabState extends State<_UsersTab> {
  String _search = '';
  String _status = '';

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: widget.provider.loadAll,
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
                trailing: ElevatedButton(
                  onPressed: widget.provider.actionLoading
                      ? null
                      : () => widget.provider.toggleUser(user),
                  child: Text(user.isActive ? 'Désactiver' : 'Réactiver'),
                ),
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

  const _ListingsTab({required this.provider});

  @override
  State<_ListingsTab> createState() => _ListingsTabState();
}

class _ListingsTabState extends State<_ListingsTab> {
  String _search = '';
  String _moderationStatus = '';

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: widget.provider.loadAll,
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
                trailing: listing.moderationStatus == 'removed'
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
