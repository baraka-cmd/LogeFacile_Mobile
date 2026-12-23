import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../../shared/auth/presentation/providers/auth_provider.dart';

import '../../data/models/admin_visit_model.dart';
import '../providers/admin_visit_provider.dart';
import '../../../../../routes/app_routes.dart';
import '../../../presentation/widgets/admin_scaffold.dart';

class AdminVisitDetailScreen extends StatefulWidget {
  final int visitId;
  const AdminVisitDetailScreen({super.key, required this.visitId});

  @override
  State<AdminVisitDetailScreen> createState() => _AdminVisitDetailScreenState();
}

class _AdminVisitDetailScreenState extends State<AdminVisitDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AdminVisitProvider>().loadVisit(widget.visitId);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AdminScaffold(
      title: 'Détail de la visite',
      currentRoute: AppRoutes.adminVisitDetail,
      onNavigate: (route) {
        if (route.isNotEmpty) Navigator.pushNamed(context, route);
      },
      child: Consumer<AdminVisitProvider>(
        builder: (context, provider, _) {
          if (provider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (provider.errorMessage != null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(provider.errorMessage!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: () => provider.loadVisit(widget.visitId),
                      child: const Text('Réessayer'),
                    ),
                  ],
                ),
              ),
            );
          }
          final visit = provider.selectedVisit;
          if (visit == null) {
            return const Center(child: Text('Visite introuvable.'));
          }
          return _content(context, visit);
        },
      ),
    );
  }

  Widget _content(BuildContext context, AdminVisitModel visit) {
    final listing = visit.listing ?? {};
    final user = context.watch<AuthProvider>().user;
    final canOpenDispute =
        user?.isAdmin == true ||
        (user?.permissions.contains('admin.visit_disputes.open') ?? false);
    final verification = visit.owner?['verification'] is Map
        ? Map<String, dynamic>.from(visit.owner!['verification'] as Map)
        : null;
    return RefreshIndicator(
      onRefresh: () =>
          context.read<AdminVisitProvider>().loadVisit(widget.visitId),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _visitHeader(context, visit),
          _section(context, 'Référence et état', [
            _line('Référence', visit.reference),
            _line('Statut métier', _status(visit.status)),
            _line('Créée le', _date(visit.createdAt)),
            _line('Demandée pour', _date(visit.requestedFor)),
            _line('Proposition', _date(visit.proposedFor)),
            _line('Créneau confirmé', _date(visit.scheduledAt)),
            _line('Confirmation enregistrée', _date(visit.confirmedAt)),
            _line('Fin déclarée', _date(visit.completedAt)),
            _line('Annulation enregistrée', _date(visit.cancelledAt)),
            if (visit.rejectionReason != null)
              _line('Motif de refus', visit.rejectionReason!),
            if (visit.cancellationReason != null)
              _line('Motif d’annulation', visit.cancellationReason!),
            if (visit.noShowReason != null)
              _line('Motif d’absence', visit.noShowReason!),
          ]),
          _section(context, 'Logement', [
            _line('Annonce', listing['title']?.toString() ?? 'Non disponible'),
            _line('Type', listing['property_type']?.toString() ?? '—'),
            _line('Quartier', listing['neighborhood']?.toString() ?? '—'),
            _line(
              'Loyer',
              listing['monthly_rent'] == null
                  ? '—'
                  : '${listing['monthly_rent']} ${listing['currency'] ?? ''}',
            ),
            _line('Chambres', listing['bedrooms']?.toString() ?? '—'),
            _line(
              'Localité',
              [
                listing['commune'],
                listing['territory'],
                listing['city'],
                listing['province'],
              ].where((v) => v != null && v.toString().isNotEmpty).join(', '),
            ),
            _line(
              'Disponibilité',
              listing['availability_status']?.toString() ?? '—',
            ),
            _line(
              'Publication',
              listing['publication_status']?.toString() ?? '—',
            ),
            _line(
              'Modération',
              listing['moderation_status']?.toString() ?? '—',
            ),
            if (listing['id'] != null)
              OutlinedButton.icon(
                onPressed: () => Navigator.pushNamed(
                  context,
                  AppRoutes.adminListingDetail,
                  arguments: {'listingId': (listing['id'] as num).toInt()},
                ),
                icon: const Icon(Icons.open_in_new),
                label: const Text(
                  'Consulter la fiche administrative du logement',
                ),
              ),
          ]),
          _participantSections(context, visit, verification),
          if ((visit.message ?? '').isNotEmpty)
            _section(context, 'Message initial', [Text(visit.message!)]),
          _section(context, 'Chronologie métier', [
            if (!visit.historyAvailable)
              const Text(
                'Votre rôle ne dispose pas de la permission de consulter l’historique.',
              )
            else if (visit.history.isEmpty)
              const Text('Aucun événement historique enregistré.')
            else
              ...visit.history.reversed.map(
                (event) => _historyTile(context, event),
              ),
          ]),
          _section(context, 'Contestations associées', [
            if (!visit.disputesAvailable)
              const Text(
                'Votre rôle ne dispose pas de la permission de consulter les contestations.',
              )
            else if (visit.disputes.isEmpty)
              const Text('Aucune contestation enregistrée.')
            else
              ...visit.disputes.map((d) => _disputeCard(context, d)),
            if (visit.disputesAvailable && canOpenDispute)
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => _openDispute(context, visit),
                  icon: const Icon(Icons.add_circle_outline),
                  label: const Text('Ouvrir un dossier de contestation'),
                ),
              ),
            if (visit.disputesAvailable)
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.pushNamed(
                    context,
                    AppRoutes.adminVisitDisputes,
                    arguments: {'visit_id': visit.id},
                  ),
                  icon: const Icon(Icons.folder_open),
                  label: const Text('Ouvrir le centre des contestations'),
                ),
              ),
          ]),
        ],
      ),
    );
  }

  Widget _disputeCard(BuildContext context, Map<String, dynamic> dispute) {
    final id = (dispute['id'] as num?)?.toInt();
    final status = dispute['status']?.toString() ?? 'open';
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(13),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
        leading: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppColors.accentSoft,
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.gavel_outlined, size: 18),
        ),
        title: Text(
          'Dossier #${dispute['id']} · ${_disputeCategory(dispute['category']?.toString())}',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Wrap(
            spacing: 8,
            runSpacing: 5,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _miniStatus(context, _disputeStatus(status)),
              if (dispute['created_at'] != null)
                Text(
                  _date(DateTime.tryParse(dispute['created_at'].toString())),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: id == null
            ? null
            : () => Navigator.pushNamed(
                context,
                AppRoutes.adminVisitDisputeDetail,
                arguments: {'dispute_id': id},
              ),
      ),
    );
  }

  String _disputeCategory(String? value) =>
      const {
        'completion_contested': 'Fin contestée',
        'no_show_contested': 'Absence contestée',
        'cancellation_contested': 'Annulation contestée',
        'reschedule_contested': 'Créneau contesté',
        'abusive_behavior': 'Comportement abusif',
        'other': 'Autre incident',
      }[value] ??
      value ??
      'Incident';

  String _disputeStatus(String value) =>
      const {
        'open': 'Ouverte',
        'under_review': 'En cours d’examen',
        'awaiting_response': 'Réponse attendue',
        'awaiting_evidence': 'Preuve attendue',
        'resolved': 'Résolue',
        'dismissed': 'Clôturée sans suite',
        'escalated': 'Escaladée',
      }[value] ??
      value;

  Widget _visitHeader(BuildContext context, AdminVisitModel visit) {
    final theme = Theme.of(context);
    final photo = visit.listingPhotoUrl;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.colorScheme.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.045),
            blurRadius: 18,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            height: 210,
            child: photo == null || photo.isEmpty
                ? Container(
                    color: AppColors.accentSoft,
                    alignment: Alignment.center,
                    child: const Icon(Icons.home_work_outlined, size: 48),
                  )
                : Image.network(
                    photo,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      color: AppColors.accentSoft,
                      alignment: Alignment.center,
                      child: const Icon(Icons.home_work_outlined, size: 48),
                    ),
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _statusChip(context, visit.status),
                    _metaPill(
                      Icons.confirmation_number_outlined,
                      visit.reference,
                    ),
                  ],
                ),
                const SizedBox(height: 11),
                Text(
                  visit.listingTitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.35,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  [
                    visit.neighborhood,
                    visit.ownerName,
                  ].where((value) => value.isNotEmpty).join(' · '),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _factPill(
                      context,
                      Icons.event_outlined,
                      'Créneau',
                      _date(
                        visit.scheduledAt ??
                            visit.proposedFor ??
                            visit.requestedFor,
                      ),
                    ),
                    _factPill(
                      context,
                      Icons.person_outline_rounded,
                      'Locataire',
                      visit.tenantName,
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

  Widget _participantSections(
    BuildContext context,
    AdminVisitModel visit,
    Map<String, dynamic>? verification,
  ) => LayoutBuilder(
    builder: (context, constraints) {
      final tenant = _section(context, 'Locataire', [
        _line('Nom', visit.tenant?['name']?.toString() ?? '—'),
        _line('Identifiant', visit.tenant?['id']?.toString() ?? '—'),
        _line(
          'Téléphone autorisé',
          visit.tenant?['phone']?.toString() ??
              'Non accessible avec vos permissions',
        ),
        _line('Compte', visit.tenant?['account_status']?.toString() ?? '—'),
      ]);
      final owner = _section(context, 'Propriétaire', [
        _line('Nom', visit.owner?['name']?.toString() ?? '—'),
        _line('Identifiant', visit.owner?['id']?.toString() ?? '—'),
        _line(
          'Téléphone autorisé',
          visit.owner?['phone']?.toString() ??
              'Non accessible avec vos permissions',
        ),
        _line('Compte', visit.owner?['account_status']?.toString() ?? '—'),
        _line(
          'Vérification du propriétaire',
          visit.owner?['verification_access'] != true
              ? 'Accès non autorisé avec vos permissions'
              : verification == null
              ? 'Données de vérification indisponibles'
              : _verificationStatus(verification['status']?.toString()),
        ),
        if (verification != null &&
            visit.owner?['verification_access'] == true) ...[
          _line(
            'Identité',
            _verificationStatus(verification['identity_status']?.toString()),
          ),
          _line(
            'Droit de publier',
            _verificationStatus(verification['authority_status']?.toString()),
          ),
        ],
      ]);
      if (constraints.maxWidth < 760) {
        return Column(children: [tenant, owner]);
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: tenant),
          const SizedBox(width: 12),
          Expanded(child: owner),
        ],
      );
    },
  );

  Widget _metaPill(IconData icon, String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
    decoration: BoxDecoration(
      color: AppColors.surfaceMuted,
      borderRadius: BorderRadius.circular(30),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: AppColors.textSecondary),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
        ),
      ],
    ),
  );

  Widget _factPill(
    BuildContext context,
    IconData icon,
    String label,
    String value,
  ) {
    final theme = Theme.of(context);
    return Container(
      constraints: const BoxConstraints(maxWidth: 360),
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 17, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 7),
          Text(
            '$label · ',
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          Flexible(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusChip(BuildContext context, String status) {
    final label = _status(status);
    final pending = [
      'pending',
      'awaiting_tenant_confirmation',
      'reschedule_pending',
    ].contains(status);
    final alert = ['rejected', 'no_show'].contains(status);
    final color = alert
        ? AppColors.danger
        : pending
        ? AppColors.accentPressed
        : Theme.of(context).colorScheme.onSurface;
    final background = alert
        ? AppColors.dangerSoft
        : pending
        ? AppColors.accentSoft
        : AppColors.surfaceMuted;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Future<void> _openDispute(BuildContext context, AdminVisitModel visit) async {
    final provider = context.read<AdminVisitProvider>();
    const categories = <String, String>{
      'completion_contested': 'Fin de visite contestée',
      'no_show_contested': 'Absence contestée',
      'cancellation_contested': 'Annulation contestée',
      'reschedule_contested': 'Changement de créneau contesté',
      'abusive_behavior': 'Comportement abusif',
      'other': 'Autre incident',
    };
    final description = TextEditingController();
    String category = 'other';
    int? subjectUserId;
    final selectedEvents = <int>{};
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          icon: const Icon(Icons.gavel_outlined),
          title: const Text('Ouvrir une contestation'),
          contentPadding: const EdgeInsets.fromLTRB(24, 12, 24, 8),
          content: SizedBox(
            width: 520,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: category,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Catégorie'),
                    items: categories.entries
                        .map(
                          (e) => DropdownMenuItem(
                            value: e.key,
                            child: Text(e.value),
                          ),
                        )
                        .toList(),
                    onChanged: (value) =>
                        setState(() => category = value ?? category),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<int?>(
                    initialValue: subjectUserId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Participant concerné (facultatif)',
                    ),
                    items: [
                      const DropdownMenuItem<int?>(
                        value: null,
                        child: Text('Non précisé'),
                      ),
                      if (visit.tenant?['id'] is num)
                        DropdownMenuItem<int?>(
                          value: (visit.tenant!['id'] as num).toInt(),
                          child: Text(
                            'Locataire · ${visit.tenant?['name'] ?? ''}',
                          ),
                        ),
                      if (visit.owner?['id'] is num)
                        DropdownMenuItem<int?>(
                          value: (visit.owner!['id'] as num).toInt(),
                          child: Text(
                            'Propriétaire · ${visit.owner?['name'] ?? ''}',
                          ),
                        ),
                    ],
                    onChanged: (value) => setState(() => subjectUserId = value),
                  ),
                  if (visit.historyAvailable && visit.history.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Événements concernés',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 3, bottom: 5),
                        child: Text(
                          'Sélection facultative · ${selectedEvents.length}/10',
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                        ),
                      ),
                    ),
                    ...visit.history.where((e) => e['id'] is num).map((event) {
                      final eventId = (event['id'] as num).toInt();
                      return CheckboxListTile(
                        dense: true,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(11),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 8,
                        ),
                        value: selectedEvents.contains(eventId),
                        title: Text(
                          '#$eventId · ${event['action'] ?? 'Événement'}',
                        ),
                        onChanged: (selected) {
                          if (selected == true && selectedEvents.length >= 10) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Vous pouvez associer au maximum 10 événements.',
                                ),
                              ),
                            );
                            return;
                          }
                          setState(() {
                            if (selected == true) {
                              selectedEvents.add(eventId);
                            } else {
                              selectedEvents.remove(eventId);
                            }
                          });
                        },
                      );
                    }),
                  ],
                  const SizedBox(height: 10),
                  TextField(
                    controller: description,
                    maxLines: 5,
                    maxLength: 3000,
                    decoration: const InputDecoration(
                      labelText: 'Motif détaillé (20 caractères minimum)',
                      helperText:
                          'Décris les faits observés sans conclure à la place de l’enquête.',
                      border: OutlineInputBorder(),
                    ),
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
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Créer le dossier'),
            ),
          ],
        ),
      ),
    );
    if (result != true) {
      description.dispose();
      return;
    }
    if (description.text.trim().length < 20) {
      description.dispose();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Le motif doit contenir au moins 20 caractères.'),
          ),
        );
      }
      return;
    }
    try {
      final id = await provider.createDispute(
        visit.id,
        category,
        description.text.trim(),
        subjectUserId: subjectUserId,
        contestedEventIds: selectedEvents.toList(),
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Dossier de contestation ouvert.')),
        );
        Navigator.pushNamed(
          context,
          AppRoutes.adminVisitDisputeDetail,
          arguments: {'dispute_id': id},
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } finally {
      description.dispose();
    }
  }

  Widget _historyTile(BuildContext context, Map<String, dynamic> event) {
    final theme = Theme.of(context);
    final oldStatus = event['old_status']?.toString();
    final newStatus = event['new_status']?.toString();
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.7),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.accentSoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.history_rounded, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _eventLabel(event['action']?.toString()),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${event['actor_name'] ?? 'Acteur inconnu'} · ${_sourceLabel(event['source']?.toString())}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                if (oldStatus != null || newStatus != null) ...[
                  const SizedBox(height: 7),
                  Wrap(
                    spacing: 6,
                    runSpacing: 5,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (oldStatus != null)
                        _miniStatus(context, _status(oldStatus)),
                      if (oldStatus != null && newStatus != null)
                        const Icon(Icons.arrow_forward_rounded, size: 14),
                      if (newStatus != null)
                        _miniStatus(context, _status(newStatus)),
                    ],
                  ),
                ],
                if (event['reason'] != null &&
                    event['reason'].toString().trim().isNotEmpty) ...[
                  const SizedBox(height: 7),
                  Text(
                    event['reason'].toString(),
                    style: theme.textTheme.bodySmall,
                  ),
                ],
                const SizedBox(height: 7),
                Text(
                  _date(
                    DateTime.tryParse(event['created_at']?.toString() ?? ''),
                  ),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                if (event['correlation_id'] != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Référence technique : ${event['correlation_id']}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniStatus(BuildContext context, String value) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      value,
      style: Theme.of(
        context,
      ).textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w600),
    ),
  );

  String _eventLabel(String? action) =>
      const {
        'created': 'Demande créée',
        'requested': 'Demande créée',
        'owner_accepted': 'Demande acceptée par le propriétaire',
        'accepted': 'Visite acceptée',
        'confirmed': 'Créneau confirmé',
        'rescheduled': 'Créneau proposé',
        'proposal_owner': 'Nouveau créneau proposé par le propriétaire',
        'proposal_tenant': 'Nouveau créneau proposé par le locataire',
        'proposal_declined': 'Proposition de créneau refusée',
        'proposal_expired': 'Proposition expirée, ancien créneau conservé',
        'completed': 'Visite déclarée terminée',
        'cancelled': 'Visite annulée',
        'rejected': 'Demande refusée',
        'no_show': 'Absence déclarée',
        'expired': 'Demande expirée',
      }[action] ??
      action ??
      'Événement de visite';

  String _sourceLabel(String? source) =>
      const {
        'participant': 'Participant',
        'system': 'Système',
        'administration': 'Administration',
      }[source] ??
      'Non précisée';

  Widget _section(BuildContext context, String title, List<Widget> children) {
    final theme = Theme.of(context);
    final icon = switch (title) {
      'Référence et état' => Icons.event_note_outlined,
      'Logement' => Icons.home_work_outlined,
      'Locataire' => Icons.person_outline_rounded,
      'Propriétaire' => Icons.badge_outlined,
      'Message initial' => Icons.sticky_note_2_outlined,
      'Chronologie métier' => Icons.timeline_rounded,
      'Contestations associées' => Icons.gavel_outlined,
      _ => Icons.info_outline_rounded,
    };
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.8),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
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
                  color: AppColors.accentSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          ...children,
        ],
      ),
    );
  }

  Widget _line(String label, String value) => LayoutBuilder(
    builder: (context, constraints) {
      if (value.trim().isEmpty || value == '—') return const SizedBox.shrink();
      final theme = Theme.of(context);
      final labelWidth = (constraints.maxWidth * 0.39)
          .clamp(112.0, 156.0)
          .toDouble();
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: labelWidth,
              child: Text(
                label,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                value,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      );
    },
  );

  String _status(String value) =>
      const {
        'pending': 'En attente',
        'awaiting_tenant_confirmation': 'Confirmation du locataire attendue',
        'reschedule_pending': 'Changement de créneau en attente',
        'confirmed': 'Confirmée',
        'rejected': 'Refusée',
        'cancelled': 'Annulée',
        'completed': 'Terminée',
        'no_show': 'Absence déclarée',
        'expired': 'Expirée',
      }[value] ??
      value;

  String _verificationStatus(String? value) =>
      const {
        'not_submitted': 'Aucun dossier soumis',
        'draft': 'Brouillon',
        'submitted': 'Soumis',
        'under_review': 'En cours d’examen',
        'correction_required': 'Correction demandée',
        'resubmitted': 'Renvoyé après correction',
        'approved': 'Approuvé',
        'rejected': 'Rejeté',
        'withdrawn': 'Retiré',
        'pending': 'En attente',
      }[value] ??
      value ??
      '—';

  String _date(DateTime? value) {
    if (value == null) return '—';
    final d = value.toLocal();
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year} ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }
}
