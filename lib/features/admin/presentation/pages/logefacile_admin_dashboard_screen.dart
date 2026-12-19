import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../routes/app_routes.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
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
  String _publicationStatus = '';
  String _availabilityStatus = '';
  String _propertyType = '';
  String _neighborhood = '';
  String _ownerSearch = '';
  String _sort = 'created_at';
  String _direction = 'desc';
  String _currency = 'USD';
  String _reportStatus = '';
  String _lifecycleStatus = '';
  DateTime? _fromDate;
  DateTime? _toDate;

  Map<String, String> get _filters => {
    if (_search.isNotEmpty) 'search': _search,
    if (_moderationStatus.isNotEmpty) 'moderation_status': _moderationStatus,
    if (_publicationStatus.isNotEmpty) 'publication_status': _publicationStatus,
    if (_availabilityStatus.isNotEmpty) 'availability_status': _availabilityStatus,
    if (_propertyType.isNotEmpty) 'property_type': _propertyType,
    if (_neighborhood.isNotEmpty) 'neighborhood': _neighborhood,
    if (_ownerSearch.isNotEmpty) 'owner_search': _ownerSearch,
    if (_reportStatus.isNotEmpty) 'report_status': _reportStatus,
    if (_lifecycleStatus.isNotEmpty) 'lifecycle_status': _lifecycleStatus,
    if (_fromDate != null) 'from': _dateParam(_fromDate!),
    if (_toDate != null) 'to': _dateParam(_toDate!),
    'sort': _sort,
    'direction': _direction,
    if (_sort == 'monthly_rent') 'currency': _currency,
  };

  bool _can(String permission) {
    final auth = context.read<AuthProvider>();
    return auth.isAdmin ||
        auth.user?.permissions.contains(permission) == true ||
        auth.user?.permissions.contains('admin.listings.manage') == true;
  }

  Future<void> _applyFilters() => widget.provider.loadListings(filters: _filters);

  Future<void> _pickDate({required bool isFrom}) async {
    final selected = await showDatePicker(
      context: context,
      initialDate: (isFrom ? _fromDate : _toDate) ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (selected == null) return;
    setState(() {
      if (isFrom) {
        _fromDate = selected;
      } else {
        _toDate = selected;
      }
    });
    _applyFilters();
  }

  String _dateParam(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final provider = widget.provider;
    final stats = provider.listingStatistics;
    return RefreshIndicator(
      onRefresh: _applyFilters,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _ListingStat('Total', stats['total'] ?? provider.listingTotal),
              _ListingStat('Actives', stats['active'] ?? 0),
              _ListingStat('Archivées', stats['archived'] ?? 0),
              _ListingStat('Publiées', stats['published'] ?? 0),
              _ListingStat('En attente', stats['pending'] ?? 0),
              _ListingStat('Ancien état', stats['legacy_unreviewed'] ?? 0),
              _ListingStat('Signalées', stats['flagged'] ?? 0),
              _ListingStat('En examen', stats['under_review'] ?? 0),
              _ListingStat('Retirées', stats['removed'] ?? 0),
              _ListingStat('Signalements ouverts', stats['open_reports'] ?? 0),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            decoration: const InputDecoration(
              labelText: 'Rechercher titre, quartier ou propriétaire',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(),
            ),
            onSubmitted: (value) {
              _search = value.trim();
              _applyFilters();
            },
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              SizedBox(
                width: 210,
                child: DropdownButtonFormField<String>(
                  initialValue: _moderationStatus,
                  decoration: const InputDecoration(
                    labelText: 'Modération',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: '', child: Text('Tous')),
                    DropdownMenuItem(value: 'pending', child: Text('En attente')),
                    DropdownMenuItem(value: 'normal', child: Text('Ancien état')),
                    DropdownMenuItem(value: 'compliant', child: Text('Conforme')),
                    DropdownMenuItem(value: 'flagged', child: Text('Signalé')),
                    DropdownMenuItem(value: 'under_review', child: Text('En examen')),
                    DropdownMenuItem(value: 'removed', child: Text('Retiré')),
                    DropdownMenuItem(value: 'reinstated', child: Text('Rétabli')),
                  ],
                  onChanged: (value) {
                    _moderationStatus = value ?? '';
                    _applyFilters();
                  },
                ),
              ),
              SizedBox(
                width: 190,
                child: DropdownButtonFormField<String>(
                  initialValue: _publicationStatus,
                  decoration: const InputDecoration(
                    labelText: 'Publication',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: '', child: Text('Toutes')),
                    DropdownMenuItem(value: 'draft', child: Text('Brouillons')),
                    DropdownMenuItem(value: 'published', child: Text('Publiées')),
                  ],
                  onChanged: (value) {
                    _publicationStatus = value ?? '';
                    _applyFilters();
                  },
                ),
              ),
              SizedBox(
                width: 190,
                child: DropdownButtonFormField<String>(
                  initialValue: _availabilityStatus,
                  decoration: const InputDecoration(
                    labelText: 'Disponibilité',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: '', child: Text('Toutes')),
                    DropdownMenuItem(value: 'available', child: Text('Disponibles')),
                    DropdownMenuItem(value: 'rented', child: Text('Loués')),
                  ],
                  onChanged: (value) {
                    _availabilityStatus = value ?? '';
                    _applyFilters();
                  },
                ),
              ),
              SizedBox(
                width: 190,
                child: DropdownButtonFormField<String>(
                  initialValue: _lifecycleStatus,
                  decoration: const InputDecoration(
                    labelText: 'Cycle de vie',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: '', child: Text('Tous')),
                    DropdownMenuItem(value: 'active', child: Text('Actives')),
                    DropdownMenuItem(value: 'archived', child: Text('Archivées')),
                  ],
                  onChanged: (value) {
                    _lifecycleStatus = value ?? '';
                    _applyFilters();
                  },
                ),
              ),
              SizedBox(
                width: 190,
                child: DropdownButtonFormField<String>(
                  initialValue: _reportStatus,
                  decoration: const InputDecoration(
                    labelText: 'Signalements',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: '', child: Text('Tous')),
                    DropdownMenuItem(value: 'open', child: Text('En attente')),
                    DropdownMenuItem(value: 'in_review', child: Text('En examen')),
                    DropdownMenuItem(value: 'resolved', child: Text('Résolus')),
                    DropdownMenuItem(value: 'dismissed', child: Text('Classés')),
                  ],
                  onChanged: (value) {
                    _reportStatus = value ?? '';
                    _applyFilters();
                  },
                ),
              ),
              SizedBox(
                width: 190,
                child: DropdownButtonFormField<String>(
                  initialValue: _propertyType,
                  decoration: const InputDecoration(
                    labelText: 'Type de logement',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: '', child: Text('Tous les types')),
                    DropdownMenuItem(value: 'apartment', child: Text('Appartement')),
                    DropdownMenuItem(value: 'house', child: Text('Maison')),
                    DropdownMenuItem(value: 'studio', child: Text('Studio')),
                    DropdownMenuItem(value: 'villa', child: Text('Villa')),
                  ],
                  onChanged: (value) {
                    _propertyType = value ?? '';
                    _applyFilters();
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              SizedBox(
                width: 190,
                child: DropdownButtonFormField<String>(
                  initialValue: _sort,
                  decoration: const InputDecoration(
                    labelText: 'Trier par',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'created_at', child: Text('Date de création')),
                    DropdownMenuItem(value: 'published_at', child: Text('Date de publication')),
                    DropdownMenuItem(value: 'monthly_rent', child: Text('Loyer mensuel')),
                    DropdownMenuItem(value: 'moderation_status', child: Text('Modération')),
                  ],
                  onChanged: (value) {
                    _sort = value ?? 'created_at';
                    _applyFilters();
                  },
                ),
              ),
              SizedBox(
                width: 150,
                child: DropdownButtonFormField<String>(
                  initialValue: _direction,
                  decoration: const InputDecoration(
                    labelText: 'Ordre',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'desc', child: Text('Décroissant')),
                    DropdownMenuItem(value: 'asc', child: Text('Croissant')),
                  ],
                  onChanged: (value) {
                    _direction = value ?? 'desc';
                    _applyFilters();
                  },
                ),
              ),
              if (_sort == 'monthly_rent')
                SizedBox(
                  width: 130,
                  child: DropdownButtonFormField<String>(
                    initialValue: _currency,
                    decoration: const InputDecoration(
                      labelText: 'Devise',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'USD', child: Text('USD')),
                      DropdownMenuItem(value: 'CDF', child: Text('CDF')),
                    ],
                    onChanged: (value) {
                      _currency = value ?? 'USD';
                      _applyFilters();
                    },
                  ),
                ),
              OutlinedButton.icon(
                onPressed: () => _pickDate(isFrom: true),
                icon: const Icon(Icons.calendar_today_outlined),
                label: Text(_fromDate == null ? 'Depuis' : 'Depuis ${_dateParam(_fromDate!)}'),
              ),
              OutlinedButton.icon(
                onPressed: () => _pickDate(isFrom: false),
                icon: const Icon(Icons.event_outlined),
                label: Text(_toDate == null ? 'Jusqu’au' : 'Jusqu’au ${_dateParam(_toDate!)}'),
              ),
              if (_fromDate != null || _toDate != null)
                TextButton(
                  onPressed: () {
                    _fromDate = null;
                    _toDate = null;
                    _applyFilters();
                  },
                  child: const Text('Effacer les dates'),
                ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            decoration: const InputDecoration(
              labelText: 'Filtrer par quartier',
              prefixIcon: Icon(Icons.location_on_outlined),
              border: OutlineInputBorder(),
            ),
            onSubmitted: (value) {
              _neighborhood = value.trim();
              _applyFilters();
            },
          ),
          const SizedBox(height: 10),
          TextField(
            decoration: const InputDecoration(
              labelText: 'Propriétaire (nom, email ou identifiant)',
              prefixIcon: Icon(Icons.person_search_outlined),
              border: OutlineInputBorder(),
            ),
            onSubmitted: (value) {
              _ownerSearch = value.trim();
              _applyFilters();
            },
          ),
          const SizedBox(height: 12),
          if (_can('admin.listings.reports.view'))
            Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton.icon(
                onPressed: () => Navigator.pushNamed(
                  context,
                  AppRoutes.adminListingReports,
                ),
                icon: const Icon(Icons.report_outlined),
                label: const Text('Ouvrir les signalements'),
              ),
            ),
          const SizedBox(height: 8),
          if (provider.loading && provider.listings.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (provider.listings.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: Text('Aucune annonce pour ces critères.')),
            )
          else
            ...provider.listings.map(
              (listing) => Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(10),
                  leading: listing.photoUrl == null
                      ? const CircleAvatar(child: Icon(Icons.home_outlined))
                      : ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.network(
                            listing.photoUrl!,
                            width: 58,
                            height: 58,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const SizedBox(
                              width: 58,
                              height: 58,
                              child: Icon(Icons.broken_image_outlined),
                            ),
                          ),
                        ),
                  title: Text(listing.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 5),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${listing.neighborhood} • ${listing.monthlyRent.toStringAsFixed(0)} ${listing.currency}',
                        ),
                        Text('Propriétaire : ${listing.ownerName ?? 'Non renseigné'}'),
                        const SizedBox(height: 5),
                        Wrap(
                          spacing: 5,
                          runSpacing: 3,
                          children: [
                            _StatusPill('Pub. ${listing.status}'),
                            _StatusPill('Logement ${listing.availabilityStatus}'),
                            _StatusPill('Mod. ${listing.moderationStatus}'),
                            _StatusPill('Cycle ${listing.lifecycleStatus}'),
                            if (listing.openReportsCount > 0)
                              _StatusPill('${listing.openReportsCount} signalement(s) ouvert(s)'),
                          ],
                        ),
                      ],
                    ),
                  ),
                  isThreeLine: true,
                  onTap: () {
                    if (!_can('admin.listings.view_details')) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Vous ne disposez pas du droit de consulter le détail des annonces.'),
                        ),
                      );
                      return;
                    }
                    Navigator.pushNamed(
                      context,
                      AppRoutes.adminListingDetail,
                      arguments: {'listingId': listing.id},
                    );
                  },
                  trailing: const Icon(Icons.chevron_right),
                ),
              ),
            ),
          if (provider.listingHasMore)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: OutlinedButton(
                onPressed: provider.loading
                    ? null
                    : () => provider.loadMoreListings(filters: _filters),
                child: const Text('Charger la page suivante'),
              ),
            ),
          if (provider.error != null)
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(
                provider.error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
        ],
      ),
    );
  }
}

class _ListingStat extends StatelessWidget {
  const _ListingStat(this.label, this.value);

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return Chip(label: Text('$label : $value'));
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Chip(
      visualDensity: VisualDensity.compact,
      label: Text(label, style: const TextStyle(fontSize: 10)),
    );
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
