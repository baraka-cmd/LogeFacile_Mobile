import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../routes/app_routes.dart';
import '../../domain/entities/logefacile_admin.dart';
import '../widgets/admin_scaffold.dart';
import '../providers/logefacile_admin_provider.dart';

class AdminListingDetailScreen extends StatefulWidget {
  final int listingId;

  const AdminListingDetailScreen({super.key, required this.listingId});

  @override
  State<AdminListingDetailScreen> createState() =>
      _AdminListingDetailScreenState();
}

class _AdminListingDetailScreenState extends State<AdminListingDetailScreen> {
  AdminListingSummary? _listing;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final listing = await context
        .read<LogeFacileAdminProvider>()
        .getListingDetail(widget.listingId);
    if (!mounted) return;
    setState(() {
      _listing = listing;
      _error = context.read<LogeFacileAdminProvider>().error;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AdminScaffold(
      title: 'Détail de l’annonce',
      subtitle: 'Gestion immobilière',
      currentRoute: AppRoutes.adminListingDetail,
      onNavigate: (route) => Navigator.of(context).pushReplacementNamed(route),
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_error!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: _load,
                      child: const Text('Réessayer'),
                    ),
                  ],
                ),
              ),
            )
          : _listing == null
          ? const SizedBox.shrink()
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  _listing!.title,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 12),
                Text('Quartier : ${_listing!.neighborhood}'),
                Text(
                  'Loyer : ${_listing!.monthlyRent.toStringAsFixed(0)} ${_listing!.currency}',
                ),
                Text('Chambres : ${_listing!.bedrooms}'),
                const SizedBox(height: 12),
                Text('Publication : ${_listing!.status}'),
                Text('Modération : ${_listing!.moderationStatus}'),
                if (_listing!.moderationReason != null &&
                    _listing!.moderationReason!.isNotEmpty)
                  Text('Motif : ${_listing!.moderationReason}'),
                if (_listing!.ownerName != null)
                  Text('Propriétaire : ${_listing!.ownerName}'),
              ],
            ),
    );
  }
}
