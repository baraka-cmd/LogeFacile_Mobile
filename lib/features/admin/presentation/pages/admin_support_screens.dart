import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:open_filex/open_filex.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../routes/app_routes.dart';
import '../../../shared/auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/admin_support.dart';
import '../providers/admin_support_provider.dart';
import '../widgets/admin_scaffold.dart';

class AdminSupportInboxScreen extends StatefulWidget {
  const AdminSupportInboxScreen({super.key});

  @override
  State<AdminSupportInboxScreen> createState() =>
      _AdminSupportInboxScreenState();
}

class _AdminSupportInboxScreenState extends State<AdminSupportInboxScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<AdminSupportProvider>().loadInbox();
      context.read<AdminSupportProvider>().loadStats();
      context.read<AdminSupportProvider>().loadAgents();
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
      title: 'Centre de support',
      subtitle: 'Demandes des locataires et propriétaires',
      currentRoute: AppRoutes.adminSupportInbox,
      onNavigate: (route) {
        if (route.isNotEmpty) Navigator.of(context).pushNamed(route);
      },
      child: Consumer<AdminSupportProvider>(
        builder: (context, provider, _) {
          final stats = provider.stats;
          return RefreshIndicator(
            onRefresh: () async {
              await Future.wait([provider.loadInbox(), provider.loadStats()]);
            },
            child: LayoutBuilder(
              builder: (context, constraints) {
                final pagePadding = constraints.maxWidth < 600 ? 12.0 : 24.0;
                return ListView(
                  key: const ValueKey('admin-support-inbox-list'),
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    pagePadding,
                    16,
                    pagePadding,
                    24,
                  ),
                  children: [
                    _SupportOverview(stats: stats),
                    const SizedBox(height: 18),
                    _supportFilters(provider),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Demandes',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        if (provider.tickets.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.accentSoft,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              '${provider.tickets.length} / ${provider.totalTickets}',
                              style: Theme.of(context).textTheme.labelMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                      ],
                    ),
                    if (provider.tickets.isNotEmpty && provider.lastPage > 1)
                      Padding(
                        padding: const EdgeInsets.only(top: 3, bottom: 6),
                        child: Text(
                          'Page ${provider.currentPage} sur ${provider.lastPage}',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: AppColors.textSecondary),
                        ),
                      ),
                    const SizedBox(height: 8),
                    if (provider.error != null)
                      _InlineError(
                        message: provider.error!,
                        onRetry: () => provider.loadInbox(),
                      ),
                    if (provider.loading && provider.tickets.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(36),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (provider.tickets.isEmpty)
                      const _EmptySupportState()
                    else
                      ...provider.tickets.map(
                        (ticket) => _SupportTicketTile(
                          ticket: ticket,
                          onTap: () => Navigator.of(context).pushNamed(
                            AppRoutes.adminSupportDetail,
                            arguments: {'ticket_id': ticket.id},
                          ),
                        ),
                      ),
                    if (provider.hasMore)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        child: OutlinedButton.icon(
                          onPressed: provider.loadingMore
                              ? null
                              : () => provider.loadInbox(reset: false),
                          icon: provider.loadingMore
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.expand_more),
                          label: Text(
                            provider.loadingMore
                                ? 'Chargement…'
                                : 'Charger plus de tickets',
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          );
        },
      ),
    );
  }

  Widget _supportFilters(AdminSupportProvider provider) {
    final filters = provider.filters;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.accentSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.tune_rounded, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Rechercher et filtrer',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'Affinez la liste des demandes',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: filters.isEmpty
                    ? null
                    : () {
                        _searchController.clear();
                        provider.clearFilters();
                      },
                icon: const Icon(Icons.restart_alt_rounded, size: 18),
                label: const Text('Effacer'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _searchController,
            textInputAction: TextInputAction.search,
            onSubmitted: (value) => provider.setFilter('search', value.trim()),
            decoration: InputDecoration(
              hintText: 'N° ticket, sujet, auteur, e-mail ou annonce',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: IconButton(
                tooltip: 'Rechercher',
                onPressed: () =>
                    provider.setFilter('search', _searchController.text.trim()),
                icon: const Icon(Icons.arrow_forward_rounded),
              ),
              filled: true,
              fillColor: Theme.of(context).colorScheme.surfaceContainerLowest,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              isDense: true,
            ),
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 760
                  ? 4
                  : constraints.maxWidth >= 270
                  ? 2
                  : 1;
              final fieldWidth =
                  (constraints.maxWidth - (columns - 1) * 8) / columns;
              Widget filterField({
                required String keyName,
                required String label,
                required Map<String, String> items,
              }) => SizedBox(
                width: fieldWidth,
                child: _filter<String>(
                  label: label,
                  value: filters[keyName],
                  items: items,
                  onChanged: (value) => provider.setFilter(keyName, value),
                ),
              );

              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  filterField(
                    keyName: 'status',
                    label: 'Statut',
                    items: const {
                      'open': 'Ouverts',
                      'pending': 'En attente',
                      'in_progress': 'En cours',
                      'waiting_user': 'Attente utilisateur',
                      'resolved': 'Résolus',
                      'closed': 'Fermés',
                      'reopened': 'Rouverts',
                    },
                  ),
                  filterField(
                    keyName: 'priority',
                    label: 'Priorité',
                    items: const {
                      'urgent': 'Urgente',
                      'high': 'Élevée',
                      'medium': 'Normale',
                      'low': 'Faible',
                    },
                  ),
                  filterField(
                    keyName: 'category',
                    label: 'Catégorie',
                    items: const {
                      'listing_problem': 'Annonce',
                      'fraud_suspicion': 'Suspicion de fraude',
                      'owner_problem': 'Propriétaire',
                      'account_problem': 'Compte',
                      'favorite_problem': 'Favoris',
                      'visit_problem': 'Visite',
                      'technical_problem': 'Technique',
                      'other': 'Autre',
                      'order': 'Ancienne · commande',
                      'payment': 'Ancienne · paiement',
                      'delivery': 'Ancienne · livraison',
                      'product': 'Ancienne · produit',
                      'account': 'Ancienne · compte',
                      'technical': 'Ancienne · technique',
                    },
                  ),
                  filterField(
                    keyName: 'assigned_to',
                    label: 'Agent affecté',
                    items: {
                      for (final agent in provider.agents)
                        '${agent.id}': agent.name,
                    },
                  ),
                  SizedBox(
                    width: fieldWidth,
                    height: 48,
                    child: OutlinedButton.icon(
                      onPressed: () => _chooseDateRange(context, provider),
                      icon: const Icon(Icons.calendar_month_outlined, size: 18),
                      label: Text(
                        filters['date_from'] == null
                            ? 'Période'
                            : '${filters['date_from']!.substring(0, 10)} – '
                                  '${(filters['date_to'] ?? filters['date_from']!).substring(0, 10)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 8),
          Text(
            'Filtres rapides',
            style: Theme.of(
              context,
            ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            runSpacing: 0,
            children: [
              FilterChip(
                avatar: const Icon(Icons.priority_high_rounded, size: 17),
                label: const Text('Urgents'),
                selected: filters['urgent_only'] == '1',
                onSelected: (value) => provider.setFlag('urgent_only', value),
              ),
              FilterChip(
                avatar: const Icon(Icons.person_off_outlined, size: 17),
                label: const Text('Non affectés'),
                selected: filters['unassigned_only'] == '1',
                onSelected: (value) =>
                    provider.setFlag('unassigned_only', value),
              ),
              FilterChip(
                avatar: const Icon(Icons.mark_email_unread_outlined, size: 17),
                label: const Text('Messages non lus'),
                selected: filters['unread_only'] == '1',
                onSelected: (value) => provider.setFlag('unread_only', value),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _chooseDateRange(
    BuildContext context,
    AdminSupportProvider provider,
  ) async {
    final now = DateTime.now();
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: now.add(const Duration(days: 1)),
      initialDateRange: provider.filters['date_from'] != null
          ? DateTimeRange(
              start: DateTime.parse(provider.filters['date_from']!),
              end: DateTime.parse(provider.filters['date_to']!),
            )
          : null,
    );
    if (range != null) provider.setDateRange(range.start, range.end);
  }

  Widget _filter<T>({
    required String label,
    required T? value,
    required Map<T, String> items,
    required ValueChanged<T?> onChanged,
  }) {
    return DropdownButtonFormField<T?>(
      key: ValueKey('$label:${value ?? ''}'),
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: Theme.of(context).colorScheme.surfaceContainerLowest,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        isDense: true,
      ),
      items: [
        DropdownMenuItem<T?>(value: null, child: Text('Tous')),
        for (final entry in items.entries)
          DropdownMenuItem<T?>(
            value: entry.key,
            child: Text(entry.value, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: onChanged,
    );
  }
}

class AdminSupportDetailScreen extends StatefulWidget {
  const AdminSupportDetailScreen({super.key, required this.ticketId});

  final int ticketId;

  @override
  State<AdminSupportDetailScreen> createState() =>
      _AdminSupportDetailScreenState();
}

class _AdminSupportDetailScreenState extends State<AdminSupportDetailScreen> {
  final TextEditingController _messageController = TextEditingController();
  String? _attachmentPath;
  String? _attachmentName;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<AdminSupportProvider>().loadTicket(widget.ticketId);
      context.read<AdminSupportProvider>().loadAgents();
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  bool _hasPermission(BuildContext context, String permission) {
    final user = context.read<AuthProvider>().user;
    return user?.isAdmin == true ||
        (user?.permissions.contains(permission) ?? false);
  }

  @override
  Widget build(BuildContext context) {
    return AdminScaffold(
      title: 'Détail du ticket',
      subtitle: 'Traitement confidentiel du support',
      currentRoute: AppRoutes.adminSupportDetail,
      onNavigate: (route) {
        if (route.isNotEmpty) Navigator.of(context).pushNamed(route);
      },
      child: Consumer<AdminSupportProvider>(
        builder: (context, provider, _) {
          final ticket = provider.selectedTicket;
          if (provider.loading && ticket == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (ticket == null) {
            return _InlineError(
              message: provider.error ?? 'Ticket introuvable.',
              onRetry: () => provider.loadTicket(widget.ticketId),
            );
          }

          final canAssign =
              _hasPermission(context, 'admin.support.assign') ||
              _hasPermission(context, 'admin.support.manage');
          final canChangePriority =
              _hasPermission(context, 'admin.support.change_priority') ||
              _hasPermission(context, 'admin.support.manage');
          final allowedStatuses = <String>{
            if (_hasPermission(context, 'admin.support.manage') ||
                _hasPermission(context, 'admin.support.change_status')) ...[
              'open',
              'pending',
              'in_progress',
              'waiting_user',
            ],
            if (_hasPermission(context, 'admin.support.manage') ||
                _hasPermission(context, 'admin.support.resolve'))
              'resolved',
            if (_hasPermission(context, 'admin.support.manage') ||
                _hasPermission(context, 'admin.support.close'))
              'closed',
            if (_hasPermission(context, 'admin.support.manage') ||
                _hasPermission(context, 'admin.support.reopen'))
              'reopened',
          };
          final canChangeStatus = allowedStatuses.isNotEmpty;
          final canReply = _hasPermission(context, 'admin.support.reply');
          final canViewAttachments =
              _hasPermission(context, 'admin.support.view_attachments') ||
              _hasPermission(context, 'admin.support.manage');

          return Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _TicketHeading(ticket: ticket),
                      const SizedBox(height: 14),
                      _TicketContext(
                        ticket: ticket,
                        canViewAttachments: canViewAttachments,
                      ),
                      const SizedBox(height: 14),
                      if (canAssign || canChangePriority || canChangeStatus)
                        _TicketActions(
                          ticket: ticket,
                          agents: provider.agents,
                          canAssign: canAssign,
                          canChangePriority: canChangePriority,
                          allowedStatuses: allowedStatuses,
                          onAssign: (agentId) =>
                              provider.assignTicket(ticket.id, agentId),
                          onPriority: (priority) =>
                              provider.updatePriority(ticket.id, priority),
                          onStatus: (status) =>
                              _changeStatus(provider, ticket, status),
                        ),
                      const SizedBox(height: 18),
                      Text(
                        'Conversation',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      _InitialDescription(ticket: ticket),
                      const SizedBox(height: 10),
                      if (ticket.messages.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(20),
                          child: Text('Aucun message supplémentaire.'),
                        )
                      else
                        ...ticket.messages.map(
                          (message) => _MessageBubble(
                            message: message,
                            onAttachment:
                                !canViewAttachments ||
                                    message.attachmentUrl == null
                                ? null
                                : () => _openAttachment(
                                    context,
                                    provider,
                                    message.attachmentUrl!,
                                  ),
                          ),
                        ),
                      if (ticket.events.isNotEmpty) ...[
                        const SizedBox(height: 18),
                        Text(
                          'Historique administratif',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 8),
                        Card(
                          child: Column(
                            children: [
                              for (final event in ticket.events)
                                ListTile(
                                  leading: const Icon(Icons.history),
                                  title: Text(
                                    event.description.isEmpty
                                        ? event.action
                                        : event.description,
                                  ),
                                  subtitle: Text(
                                    [
                                      '${event.actor} • ${_date(event.createdAt)}',
                                      _eventChangeSummary(event),
                                    ].where((value) => value.isNotEmpty).join('\n'),
                                  ),
                                  isThreeLine: true,
                                ),
                            ],
                          ),
                        ),
                      ],
                      if (provider.error != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            provider.error!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (canReply &&
                  ticket.status != 'closed' &&
                  ticket.status != 'resolved')
                _ReplyComposer(
                  controller: _messageController,
                  attachmentName: _attachmentName,
                  sending: provider.actionLoading,
                  onPickAttachment: _pickAttachment,
                  onRemoveAttachment: () => setState(() {
                    _attachmentPath = null;
                    _attachmentName = null;
                  }),
                  onSend: () => _sendReply(provider, ticket.id),
                ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _pickAttachment() async {
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['jpg', 'jpeg', 'png', 'webp'],
      );
      if (!mounted || file == null) return;

      final fileSize = await file.length();
      if (!mounted) return;
      if (fileSize > 2 * 1024 * 1024 || file.path == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'La pièce jointe doit être une image et ne pas dépasser 2 Mo.',
            ),
          ),
        );
        return;
      }

      setState(() {
        _attachmentPath = file.path;
        _attachmentName = file.name;
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Impossible de sélectionner cette pièce jointe.'),
        ),
      );
    }
  }

  Future<void> _sendReply(AdminSupportProvider provider, int ticketId) async {
    final message = _messageController.text.trim();
    if (message.length < 5) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('La réponse doit contenir au moins 5 caractères.'),
        ),
      );
      return;
    }
    final success = await provider.reply(
      ticketId,
      message: message,
      attachmentPath: _attachmentPath,
    );
    if (!mounted || !success) return;
    _messageController.clear();
    setState(() {
      _attachmentPath = null;
      _attachmentName = null;
    });
  }

  Future<void> _changeStatus(
    AdminSupportProvider provider,
    AdminSupportTicket ticket,
    String status,
  ) async {
    String? note;
    if (status == 'reopened') {
      final controller = TextEditingController();
      note = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Motif de réouverture'),
          content: TextField(
            controller: controller,
            minLines: 2,
            maxLines: 4,
            decoration: const InputDecoration(
              hintText: 'Expliquez pourquoi le ticket est rouvert',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, controller.text.trim()),
              child: const Text('Confirmer'),
            ),
          ],
        ),
      );
      controller.dispose();
      if (note == null || note.trim().isEmpty) return;
    }
    await provider.updateStatus(ticket.id, status, note: note);
  }

  Future<void> _openAttachment(
    BuildContext context,
    AdminSupportProvider provider,
    String url,
  ) async {
    try {
      final path = await provider.downloadAttachment(url);
      await OpenFilex.open(path);
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    }
  }
}

class _TicketActions extends StatelessWidget {
  const _TicketActions({
    required this.ticket,
    required this.agents,
    required this.canAssign,
    required this.canChangePriority,
    required this.allowedStatuses,
    required this.onAssign,
    required this.onPriority,
    required this.onStatus,
  });

  final AdminSupportTicket ticket;
  final List<AdminSupportAgent> agents;
  final bool canAssign;
  final bool canChangePriority;
  final Set<String> allowedStatuses;
  final ValueChanged<int?> onAssign;
  final ValueChanged<String> onPriority;
  final ValueChanged<String> onStatus;

  List<String> _transitions(String status) => switch (status) {
    'open' => ['in_progress', 'waiting_user', 'pending', 'resolved'],
    'pending' => ['open', 'in_progress', 'waiting_user', 'resolved'],
    'in_progress' => ['waiting_user', 'pending', 'resolved'],
    'waiting_user' => ['in_progress', 'resolved'],
    'resolved' => ['reopened', 'closed'],
    'closed' => ['reopened'],
    'reopened' => ['in_progress', 'waiting_user', 'resolved'],
    _ => [],
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final currentAgentId = (ticket.assignedAgent?['id'] as num?)?.toInt();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Actions de traitement', style: theme.textTheme.titleMedium),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                if (canAssign)
                  SizedBox(
                    width: 240,
                    child: DropdownButtonFormField<int?>(
                      initialValue: (ticket.assignedAgent?['id'] as num?)
                          ?.toInt(),
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Agent responsable',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        const DropdownMenuItem<int?>(
                          value: null,
                          child: Text('Non affecté'),
                        ),
                        if (currentAgentId != null &&
                            !agents.any((agent) => agent.id == currentAgentId))
                          DropdownMenuItem<int?>(
                            value: currentAgentId,
                            child: Text(
                              '${ticket.assignedAgentName} (à vérifier)',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        for (final agent in agents)
                          DropdownMenuItem<int?>(
                            value: agent.id,
                            child: Text(
                              agent.name,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: onAssign,
                    ),
                  ),
                if (canChangePriority)
                  SizedBox(
                    width: 170,
                    child: DropdownButtonFormField<String>(
                      initialValue: ticket.priority,
                      decoration: const InputDecoration(
                        labelText: 'Priorité',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        if (ticket.category != 'fraud_suspicion')
                          const DropdownMenuItem(
                            value: 'low',
                            child: Text('Faible'),
                          ),
                        if (ticket.category != 'fraud_suspicion')
                          const DropdownMenuItem(
                            value: 'medium',
                            child: Text('Normale'),
                          ),
                        if (ticket.category != 'fraud_suspicion')
                          const DropdownMenuItem(
                            value: 'high',
                            child: Text('Élevée'),
                          ),
                        const DropdownMenuItem(
                          value: 'urgent',
                          child: Text('Urgente'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null && value != ticket.priority) {
                          onPriority(value);
                        }
                      },
                    ),
                  ),
                if (allowedStatuses.isNotEmpty &&
                    _transitions(ticket.status).any(allowedStatuses.contains))
                  SizedBox(
                    width: 220,
                    child: DropdownButtonFormField<String>(
                      initialValue: ticket.status,
                      decoration: const InputDecoration(
                        labelText: 'Statut',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        DropdownMenuItem(
                          value: ticket.status,
                          child: Text(ticket.statusLabel),
                        ),
                        for (final status in _transitions(
                          ticket.status,
                        ).where(allowedStatuses.contains))
                          DropdownMenuItem(
                            value: status,
                            child: Text(_statusLabel(status)),
                          ),
                      ],
                      onChanged: (value) {
                        if (value != null && value != ticket.status) {
                          onStatus(value);
                        }
                      },
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'L’API vérifie à nouveau les droits et les transitions avant toute modification.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _statusLabel(String value) => switch (value) {
    'open' => 'Ouvert',
    'pending' => 'En attente de traitement',
    'in_progress' => 'En cours',
    'waiting_user' => 'Attente utilisateur',
    'resolved' => 'Résolu',
    'closed' => 'Fermé',
    'reopened' => 'Rouvrir',
    _ => value,
  };
}

class _TicketHeading extends StatelessWidget {
  const _TicketHeading({required this.ticket});
  final AdminSupportTicket ticket;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(ticket.ticketNumber, style: theme.textTheme.labelLarge),
            const SizedBox(height: 5),
            Text(ticket.subject, style: theme.textTheme.titleLarge),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _Pill(label: ticket.statusLabel),
                _Pill(
                  label: ticket.priorityLabel,
                  urgent: ticket.priority == 'urgent',
                ),
                _Pill(label: ticket.categoryLabel),
                if (ticket.unreadUserMessagesCount > 0)
                  _Pill(label: '${ticket.unreadUserMessagesCount} non lu(s)'),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Créé le ${_date(ticket.createdAt)} • Activité : ${_date(ticket.lastActivityAt)}',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _TicketContext extends StatelessWidget {
  const _TicketContext({
    required this.ticket,
    required this.canViewAttachments,
  });
  final AdminSupportTicket ticket;
  final bool canViewAttachments;

  @override
  Widget build(BuildContext context) {
    final author = ticket.user ?? const <String, dynamic>{};
    final listing = ticket.listing;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Demandeur', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 6),
            Text(ticket.authorName),
            Text('Identifiant : ${author['id'] ?? ticket.userId}'),
            Text(
              'Compte : ${author['account_type'] == 'owner'
                  ? 'Propriétaire'
                  : author['account_type'] == 'tenant'
                  ? 'Locataire'
                  : 'Autre'}',
            ),
            Text(
              'État du compte : ${author['account_status'] ?? (author['is_active'] == true ? 'Actif' : 'Inactif')}',
            ),
            if ((author['email']?.toString() ?? '').isNotEmpty)
              Text('E-mail : ${author['email']}'),
            if ((author['phone']?.toString() ?? '').isNotEmpty)
              Text('Téléphone : ${author['phone']}'),
            if (ticket.visit != null) ...[
              const Divider(height: 22),
              Text(
                'Visite liée',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Text('Référence : ${ticket.visit?['reference'] ?? '—'}'),
              Text('Statut : ${ticket.visit?['status'] ?? '—'}'),
              Text(
                'Date prévue : ${_date(DateTime.tryParse(ticket.visit?['scheduled_at']?.toString() ?? ''))}',
              ),
            ],
            if (listing != null) ...[
              const Divider(height: 22),
              Text(
                'Annonce concernée',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Text(listing['title']?.toString() ?? 'Annonce'),
              Text(
                'Propriétaire : ${(listing['owner'] as Map?)?['name'] ?? '—'}',
              ),
              Text('Quartier : ${listing['neighborhood'] ?? '—'}'),
              Text('Disponibilité : ${listing['status'] ?? '—'}'),
              Text('Modération : ${listing['moderation_status'] ?? '—'}'),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => Navigator.of(context).pushNamed(
                    AppRoutes.adminListingDetail,
                    arguments: {'listingId': (listing['id'] as num).toInt()},
                  ),
                  icon: const Icon(Icons.open_in_new, size: 16),
                  label: const Text('Ouvrir dans la gestion des annonces'),
                ),
              ),
            ],
            const Divider(height: 22),
            Text('Agent : ${ticket.assignedAgentName}'),
            if (ticket.assignedAt != null)
              Text('Affecté le ${_date(ticket.assignedAt)}'),
            if (canViewAttachments && ticket.attachmentUrl != null)
              TextButton.icon(
                onPressed: () async {
                  try {
                    final provider = context.read<AdminSupportProvider>();
                    final path = await provider.downloadAttachment(
                      ticket.attachmentUrl!,
                    );
                    await OpenFilex.open(path);
                  } catch (error) {
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text(error.toString())));
                  }
                },
                icon: const Icon(Icons.attach_file),
                label: const Text('Télécharger la pièce jointe initiale'),
              ),
          ],
        ),
      ),
    );
  }
}

class _InitialDescription extends StatelessWidget {
  const _InitialDescription({required this.ticket});
  final AdminSupportTicket ticket;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Description initiale',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Text(ticket.description),
          ],
        ),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message, this.onAttachment});
  final AdminSupportMessage message;
  final VoidCallback? onAttachment;

  @override
  Widget build(BuildContext context) {
    final isAdmin = message.senderType == 'admin';
    return Align(
      alignment: isAdmin ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: Card(
          color: isAdmin
              ? Theme.of(context).colorScheme.primaryContainer
              : Theme.of(context).colorScheme.surface,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${message.senderName} • ${_date(message.createdAt)}',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
                const SizedBox(height: 5),
                Text(message.message),
                if (onAttachment != null)
                  TextButton.icon(
                    onPressed: onAttachment,
                    icon: const Icon(Icons.attachment, size: 16),
                    label: const Text('Ouvrir la pièce jointe'),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ReplyComposer extends StatelessWidget {
  const _ReplyComposer({
    required this.controller,
    required this.attachmentName,
    required this.sending,
    required this.onPickAttachment,
    required this.onRemoveAttachment,
    required this.onSend,
  });

  final TextEditingController controller;
  final String? attachmentName;
  final bool sending;
  final VoidCallback onPickAttachment;
  final VoidCallback onRemoveAttachment;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 5,
      color: Theme.of(context).colorScheme.surface,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              if (attachmentName != null)
                Row(
                  children: [
                    const Icon(Icons.attach_file, size: 18),
                    Expanded(
                      child: Text(
                        attachmentName!,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      onPressed: onRemoveAttachment,
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              TextField(
                controller: controller,
                minLines: 2,
                maxLines: 5,
                decoration: const InputDecoration(
                  hintText: 'Écrire une réponse visible par le demandeur…',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: sending ? null : onPickAttachment,
                    icon: const Icon(Icons.attach_file),
                    label: const Text('Joindre une image'),
                  ),
                  const Spacer(),
                  FilledButton.icon(
                    onPressed: sending ? null : onSend,
                    icon: sending
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.send),
                    label: const Text('Envoyer'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SupportOverview extends StatelessWidget {
  const _SupportOverview({required this.stats});

  final AdminSupportStats? stats;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final metrics = <(String, int, IconData, Color)>[
      ('Total', stats?.total ?? 0, Icons.inbox_outlined, scheme.primary),
      (
        'Ouverts',
        stats?.open ?? 0,
        Icons.mark_email_unread_outlined,
        scheme.secondary,
      ),
      (
        'Urgents',
        stats?.urgent ?? 0,
        Icons.priority_high_rounded,
        scheme.error,
      ),
      (
        'En cours',
        stats?.inProgress ?? 0,
        Icons.timelapse_rounded,
        scheme.tertiary,
      ),
      (
        'Attente utilisateur',
        stats?.waitingUser ?? 0,
        Icons.hourglass_bottom_rounded,
        scheme.outline,
      ),
      (
        'Non affectés',
        stats?.unassigned ?? 0,
        Icons.person_off_outlined,
        scheme.primary,
      ),
      (
        'Résolus',
        stats?.resolved ?? 0,
        Icons.task_alt_rounded,
        scheme.secondary,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Vue d’ensemble',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 940
                ? 4
                : constraints.maxWidth >= 290
                ? 2
                : 1;
            final width = (constraints.maxWidth - (columns - 1) * 10) / columns;
            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final metric in metrics)
                  SizedBox(
                    width: width,
                    child: _SupportStat(
                      label: metric.$1,
                      value: metric.$2,
                      icon: metric.$3,
                      color: metric.$4,
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _SupportTicketTile extends StatelessWidget {
  const _SupportTicketTile({required this.ticket, required this.onTap});
  final AdminSupportTicket ticket;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final statusColor = switch (ticket.status) {
      'resolved' || 'closed' => scheme.secondary,
      'waiting_user' => scheme.tertiary,
      'pending' => scheme.outline,
      _ => scheme.primary,
    };
    final priorityColor = switch (ticket.priority) {
      'urgent' => scheme.error,
      'high' => scheme.tertiary,
      'low' => scheme.outline,
      _ => scheme.secondary,
    };
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      ticket.ticketNumber,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: AppColors.textMuted,
                  ),
                ],
              ),
              const SizedBox(height: 7),
              Text(
                ticket.subject,
                style: Theme.of(
                  context,
                ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _Pill(label: ticket.statusLabel, color: statusColor),
                  _Pill(
                    label: ticket.priorityLabel,
                    urgent: ticket.priority == 'urgent',
                    color: priorityColor,
                  ),
                  _Pill(label: ticket.categoryLabel),
                  if (ticket.unreadUserMessagesCount > 0)
                    _Pill(
                      label: '${ticket.unreadUserMessagesCount} non lu(s)',
                      color: scheme.primary,
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 12,
                runSpacing: 5,
                children: [
                  _TicketMeta(
                    icon: Icons.person_outline_rounded,
                    label: ticket.authorName,
                  ),
                  _TicketMeta(
                    icon: Icons.support_agent_rounded,
                    label: ticket.assignedAgentName,
                  ),
                  _TicketMeta(
                    icon: Icons.schedule_rounded,
                    label: _date(ticket.lastActivityAt),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SupportStat extends StatelessWidget {
  const _SupportStat({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });
  final String label;
  final int value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(icon, size: 18, color: color),
                ),
                const Spacer(),
                Text(
                  '$value',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TicketMeta extends StatelessWidget {
  const _TicketMeta({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 15, color: AppColors.textMuted),
      const SizedBox(width: 4),
      ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 170),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(
            context,
          ).textTheme.labelSmall?.copyWith(color: AppColors.textSecondary),
        ),
      ),
    ],
  );
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, this.urgent = false, this.color});
  final String label;
  final bool urgent;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final color =
        this.color ??
        (urgent
            ? Theme.of(context).colorScheme.error
            : Theme.of(context).colorScheme.secondary);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _InlineError extends StatelessWidget {
  const _InlineError({required this.message, required this.onRetry});
  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Réessayer'),
          ),
        ],
      ),
    );
  }
}

class _EmptySupportState extends StatelessWidget {
  const _EmptySupportState();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(36),
      child: Column(
        children: [
          Icon(Icons.support_agent_outlined, size: 42),
          SizedBox(height: 10),
          Text('Aucun ticket ne correspond aux filtres sélectionnés.'),
        ],
      ),
    );
  }
}

String _eventChangeSummary(AdminSupportEvent event) {
  final oldData = event.oldData ?? const <String, dynamic>{};
  final newData = event.newData ?? const <String, dynamic>{};
  final changes = <String>[];

  for (final key in ['status', 'priority', 'assigned_to']) {
    if (oldData.containsKey(key) || newData.containsKey(key)) {
      final oldValue = oldData[key]?.toString() ?? '—';
      final newValue = newData[key]?.toString() ?? '—';
      if (oldValue != newValue) {
        final label = switch (key) {
          'status' => 'Statut',
          'priority' => 'Priorité',
          _ => 'Agent',
        };
        changes.add('$label : $oldValue → $newValue');
      }
    }
  }

  final reason = newData['reason']?.toString();
  if (reason != null && reason.isNotEmpty) changes.add('Motif : $reason');
  return changes.join(' • ');
}

String _date(DateTime? value) => value == null
    ? '—'
    : DateFormat('dd/MM/yyyy HH:mm').format(value.toLocal());
