import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/app_theme_extensions.dart';
import '../../../../core/widgets/app_state_widgets.dart';
import '../../../../routes/app_routes.dart';
import '../../../messaging/presentation/providers/messaging_provider.dart';
import '../../domain/entities/visit.dart';
import '../providers/visit_provider.dart';
import '../widgets/visit_format.dart';
import '../widgets/visit_status_badge.dart';

class VisitDetailScreen extends StatefulWidget {
  const VisitDetailScreen({
    super.key,
    required this.visitId,
    required this.ownerMode,
  });

  final int visitId;
  final bool ownerMode;

  @override
  State<VisitDetailScreen> createState() => _VisitDetailScreenState();
}

class _VisitDetailScreenState extends State<VisitDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<VisitProvider>().loadVisit(
          id: widget.visitId,
          ownerMode: widget.ownerMode,
        );
      }
    });
  }

  Future<void> _act(
    Future<bool> Function(VisitProvider provider) action,
    String successMessage,
  ) async {
    final provider = context.read<VisitProvider>();
    final success = await action(provider);
    if (!mounted) return;
    final message = success
        ? successMessage
        : provider.errorMessage ?? 'Une erreur est survenue.';
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _openConversation(Visit visit) async {
    final provider = context.read<MessagingProvider>();
    final conversation = await provider.startConversation(visitId: visit.id);
    if (!mounted) return;
    if (conversation == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            provider.error ?? 'Impossible d’ouvrir la conversation.',
          ),
        ),
      );
      return;
    }
    Navigator.of(context).pushNamed(
      AppRoutes.conversationChat,
      arguments: {'conversation_uuid': conversation.uuid},
    );
  }

  Future<void> _proposeTime(Visit visit) async {
    final now = DateTime.now();
    final current = visit.displayDateTime;
    final initialDate = current?.isAfter(now) == true
        ? current!
        : now.add(const Duration(days: 1));
    final date = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 2),
      helpText: 'Choisir une nouvelle date',
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: current == null
          ? const TimeOfDay(hour: 14, minute: 0)
          : TimeOfDay.fromDateTime(current),
      helpText: 'Choisir une nouvelle heure',
    );
    if (time == null || !mounted) return;
    final proposedFor = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    if (!proposedFor.isAfter(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Choisissez une date et heure futures.')),
      );
      return;
    }

    final reason = await _reasonDialog(
      title: 'Préciser le changement de créneau',
      hint: 'Commentaire facultatif',
      confirmLabel: 'Envoyer la proposition',
    );
    if (reason == null) return;

    await _act(
      (provider) => provider.proposeTime(
        id: visit.id,
        ownerMode: widget.ownerMode,
        proposedFor: proposedFor,
        reason: reason,
      ),
      'Votre proposition a été envoyée.',
    );
  }

  Future<bool> _confirmAction({
    required String title,
    required String message,
    required String confirmLabel,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text('Retour'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  Future<void> _reject(Visit visit) async {
    final reason = await _reasonDialog(
      title: 'Refuser la demande',
      hint: 'Expliquez brièvement le motif du refus',
      confirmLabel: 'Refuser',
      isRequired: true,
    );
    if (reason == null) return;
    await _act(
      (provider) => provider.rejectVisit(visit.id, reason: reason),
      'La demande a été refusée.',
    );
  }

  Future<void> _declineProposal(Visit visit) async {
    final reason = await _reasonDialog(
      title: 'Refuser ce créneau',
      hint: 'Motif facultatif',
      confirmLabel: 'Refuser la proposition',
    );
    if (reason == null) return;
    await _act(
      (provider) => provider.declineProposal(
        id: visit.id,
        ownerMode: widget.ownerMode,
        reason: reason,
      ),
      visit.scheduledAt == null
          ? 'La demande est revenue à traiter par le propriétaire.'
          : 'Le rendez-vous précédent est conservé.',
    );
  }

  Future<void> _cancel(Visit visit) async {
    final reason = await _reasonDialog(
      title: 'Annuler cette visite',
      hint: 'Motif de l’annulation (facultatif)',
      confirmLabel: 'Annuler la visite',
    );
    if (reason == null) return;
    await _act(
      (provider) => provider.cancelVisit(
        id: visit.id,
        ownerMode: widget.ownerMode,
        reason: reason,
      ),
      'La visite a été annulée.',
    );
  }

  Future<void> _markNoShow(Visit visit) async {
    final reasonController = TextEditingController();
    var noShowBy = 'tenant';
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text('Signaler une absence'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Qui ne s’est pas présenté au rendez-vous ?'),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: noShowBy,
                decoration: const InputDecoration(
                  labelText: 'Personne concernée',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(
                    value: 'tenant',
                    child: Text('Le locataire'),
                  ),
                  DropdownMenuItem(
                    value: 'owner',
                    child: Text('Le propriétaire'),
                  ),
                  DropdownMenuItem(
                    value: 'both',
                    child: Text('Les deux parties'),
                  ),
                  DropdownMenuItem(
                    value: 'unknown',
                    child: Text('Non déterminée'),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) setDialogState(() => noShowBy = value);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: reasonController,
                maxLines: 3,
                maxLength: 1000,
                decoration: const InputDecoration(
                  labelText: 'Précision (facultative)',
                  border: OutlineInputBorder(),
                ),
              ),
              Text(
                'Cette déclaration sera conservée dans l’historique de la visite.',
                style: Theme.of(dialogContext).textTheme.bodySmall,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text('Retour'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, {
                'no_show_by': noShowBy,
                'reason': reasonController.text.trim(),
              }),
              child: Text('Confirmer le signalement'),
            ),
          ],
        ),
      ),
    );
    reasonController.dispose();
    if (result == null || !mounted) return;
    await _act(
      (provider) => provider.completeVisit(
        visit.id,
        noShow: true,
        noShowBy: result['no_show_by'],
        reason: result['reason'],
      ),
      'L’absence a été enregistrée dans l’historique.',
    );
  }

  Future<String?> _reasonDialog({
    required String title,
    required String hint,
    required String confirmLabel,
    bool isRequired = false,
  }) async {
    final controller = TextEditingController();
    final result = await showDialog<String?>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          maxLines: 3,
          maxLength: 1000,
          decoration: InputDecoration(
            hintText: hint,
            border: const OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Retour'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    controller.dispose();
    if (isRequired && (result == null || result.trim().length < 3)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Un motif de refus d’au moins 3 caractères est obligatoire.',
            ),
          ),
        );
      }
      return null;
    }
    return result;
  }

  Future<void> _openWhatsApp(String phone) async {
    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return;
    final uri = Uri.https('wa.me', '/$digits');
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication) &&
        mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible d’ouvrir WhatsApp.')),
      );
    }
  }

  Future<void> _openPhone(String? phone) async {
    if (phone == null || phone.trim().isEmpty) return;
    final uri = Uri(scheme: 'tel', path: phone);
    if (!await launchUrl(uri) && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Impossible d’ouvrir l’application téléphone.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<VisitProvider>(
      builder: (context, provider, _) {
        final visit = provider.currentVisit;
        return Scaffold(
          backgroundColor: Theme.of(context).colorScheme.surfaceContainerLowest,
          appBar: AppBar(
            backgroundColor: Theme.of(
              context,
            ).colorScheme.surfaceContainerLowest,
            elevation: 0,
            scrolledUnderElevation: 0,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Détail de la visite',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                if (visit != null)
                  Text(
                    visit.reference,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 10,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
          body: provider.isLoading && visit == null
              ? Center(
                  child: CircularProgressIndicator(
                    color: Theme.of(context).colorScheme.primary,
                  ),
                )
              : provider.errorMessage != null && visit == null
              ? AppErrorState(
                  message: provider.errorMessage!,
                  onRetry: () => provider.loadVisit(
                    id: widget.visitId,
                    ownerMode: widget.ownerMode,
                  ),
                )
              : visit == null
              ? const SizedBox.shrink()
              : _buildBody(context, visit),
          bottomNavigationBar: visit == null
              ? null
              : _buildActions(context, visit, provider),
        );
      },
    );
  }

  Widget _buildBody(BuildContext context, Visit visit) {
    final personName = widget.ownerMode ? visit.tenantName : visit.ownerName;
    final personPhone = widget.ownerMode ? visit.tenantPhone : visit.ownerPhone;
    return RefreshIndicator(
      onRefresh: () => context.read<VisitProvider>().loadVisit(
        id: visit.id,
        ownerMode: widget.ownerMode,
      ),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        children: [
          _VisitHeaderCard(visit: visit, ownerMode: widget.ownerMode),
          const SizedBox(height: 8),
          _NextActionHint(visit: visit, ownerMode: widget.ownerMode),
          const SizedBox(height: 12),
          _VisitTimeline(visit: visit),
          const SizedBox(height: 12),
          _ListingCard(
            visit: visit,
            onOpen: widget.ownerMode
                ? null
                : () => Navigator.of(context).pushNamed(
                    AppRoutes.listingDetail,
                    arguments: {'listingId': visit.listingId},
                  ),
          ),
          const SizedBox(height: 12),
          _ParticipantCard(
            name: personName,
            phone: personPhone,
            label: widget.ownerMode ? 'LOCATAIRE' : 'PROPRIÉTAIRE',
            location: widget.ownerMode
                ? null
                : '${visit.neighborhood} · ${visit.ownerName}',
            onCall: personPhone == null ? null : () => _openPhone(personPhone),
            onWhatsApp: personPhone == null
                ? null
                : () => _openWhatsApp(personPhone),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => _openConversation(visit),
              icon: const Icon(Icons.forum_outlined),
              label: Text(
                widget.ownerMode
                    ? 'Écrire au locataire'
                    : 'Écrire au propriétaire',
              ),
            ),
          ),
          if (visit.proposedFor != null &&
              visit.status == 'reschedule_pending') ...[
            const SizedBox(height: 12),
            _InfoCard(
              title: 'Nouvelle date proposée',
              icon: Icons.event_repeat_outlined,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    formatVisitDateTime(visit.proposedFor),
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  if (visit.proposedByName != null)
                    Text(
                      'Proposée par ${visit.proposedByName}',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 10,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  if (visit.scheduledAt != null)
                    Text(
                      'Ancien rendez-vous : ${formatVisitDateTime(visit.scheduledAt)}',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 10,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
          ],
          if (visit.message?.isNotEmpty == true) ...[
            const SizedBox(height: 12),
            _InfoCard(
              title: 'Message du locataire',
              icon: Icons.chat_bubble_outline,
              child: Text(
                visit.message!,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12,
                  height: 1.5,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ),
          ],
          if (visit.rejectionReason?.isNotEmpty == true) ...[
            const SizedBox(height: 12),
            _ReasonCard(
              title: 'Motif du refus',
              reason: visit.rejectionReason!,
            ),
          ],
          if (visit.status == 'no_show') ...[
            const SizedBox(height: 12),
            _ReasonCard(
              title: 'Absence déclarée',
              reason: [
                'Personne concernée : ${switch (visit.noShowBy) {
                  'tenant' => 'le locataire',
                  'owner' => 'le propriétaire',
                  'both' => 'les deux parties',
                  _ => 'non déterminée',
                }}',
                if (visit.noShowReason?.isNotEmpty == true) visit.noShowReason!,
              ].join('\\n'),
            ),
          ],
          if (visit.cancellationReason?.isNotEmpty == true) ...[
            const SizedBox(height: 12),
            _ReasonCard(
              title: 'Motif de l’annulation',
              reason: visit.cancellationReason!,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildActions(
    BuildContext context,
    Visit visit,
    VisitProvider provider,
  ) {
    final isBusy = provider.updatingVisitId == visit.id;
    final canConfirm = visit.permissions['can_confirm'] == true;
    final canDeclineProposal =
        visit.permissions['can_decline_proposal'] == true;
    final canAccept = visit.permissions['can_accept'] == true;
    final canReject = visit.permissions['can_reject'] == true;
    final canProposeTime = visit.permissions['can_propose_time'] == true;
    final canCancel = visit.permissions['can_cancel'] == true;
    final canComplete = visit.permissions['can_complete'] == true;
    final canMarkNoShow = visit.permissions['can_mark_no_show'] == true;

    final buttons = <Widget>[];
    if (canAccept) {
      buttons.add(
        _ActionButton(
          label: 'Accepter',
          icon: Icons.check_circle_outline,
          primary: true,
          isLoading: isBusy,
          onPressed: () async {
            if (!await _confirmAction(
              title: 'Accepter la demande ?',
              message:
                  'Le créneau demandé sera transmis au locataire pour confirmation.',
              confirmLabel: 'Accepter',
            )) {
              return;
            }
            await _act(
              (provider) => provider.acceptVisit(visit.id),
              'La date est acceptée. Le locataire doit la confirmer.',
            );
          },
        ),
      );
      if (canReject) {
        buttons.add(
          _ActionButton(
            label: 'Refuser',
            icon: Icons.close_rounded,
            onPressed: isBusy ? null : () => _reject(visit),
          ),
        );
      }
    }
    if (canConfirm) {
      buttons.add(
        _ActionButton(
          label: 'Confirmer le créneau',
          icon: Icons.event_available_outlined,
          primary: true,
          isLoading: isBusy,
          onPressed: () async {
            if (!await _confirmAction(
              title: 'Confirmer ce rendez-vous ?',
              message: 'La date proposée deviendra le rendez-vous confirmé.',
              confirmLabel: 'Confirmer',
            )) {
              return;
            }
            await _act(
              (provider) => provider.confirmVisit(
                id: visit.id,
                ownerMode: widget.ownerMode,
              ),
              'Le créneau est confirmé.',
            );
          },
        ),
      );
    }
    if (canDeclineProposal) {
      buttons.add(
        _ActionButton(
          label: 'Refuser ce créneau',
          icon: Icons.event_busy_outlined,
          onPressed: isBusy ? null : () => _declineProposal(visit),
        ),
      );
    }
    if (canProposeTime) {
      buttons.add(
        _ActionButton(
          label: visit.status == 'confirmed'
              ? 'Proposer une autre date'
              : 'Proposer un créneau',
          icon: Icons.edit_calendar_outlined,
          onPressed: isBusy ? null : () => _proposeTime(visit),
        ),
      );
    }
    if (canCancel) {
      buttons.add(
        _ActionButton(
          label: 'Annuler la visite',
          icon: Icons.event_busy_outlined,
          onPressed: isBusy ? null : () => _cancel(visit),
        ),
      );
    }
    if (canComplete || canMarkNoShow) {
      if (canComplete) {
        buttons.add(
          _ActionButton(
            label: 'Marquer terminée',
            icon: Icons.check_circle_outline,
            primary: true,
            isLoading: isBusy,
            onPressed: () async {
              if (!await _confirmAction(
                title: 'Clôturer la visite ?',
                message: 'Confirmez-vous que le rendez-vous a bien eu lieu ?',
                confirmLabel: 'Terminer la visite',
              )) {
                return;
              }
              await _act(
                (provider) => provider.completeVisit(visit.id, noShow: false),
                'La visite est terminée.',
              );
            },
          ),
        );
      }
      if (canMarkNoShow) {
        buttons.add(
          _ActionButton(
            label: 'Visite non honorée',
            icon: Icons.person_off_outlined,
            onPressed: isBusy ? null : () => _markNoShow(visit),
          ),
        );
      }
    }
    if (buttons.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: buttons.length == 1
            ? buttons.first
            : Wrap(
                spacing: 8,
                runSpacing: 8,
                children: buttons
                    .map(
                      (button) => SizedBox(
                        width: (MediaQuery.sizeOf(context).width - 40) / 2,
                        child: button,
                      ),
                    )
                    .toList(),
              ),
      ),
    );
  }
}

class _VisitHeaderCard extends StatelessWidget {
  const _VisitHeaderCard({required this.visit, required this.ownerMode});

  final Visit visit;
  final bool ownerMode;

  @override
  Widget build(BuildContext context) {
    return _CardShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.accentSoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.event_note_rounded,
                  color: AppColors.accentPressed,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'RÉFÉRENCE',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        letterSpacing: .8,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      visit.reference,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          VisitStatusBadge(visit: visit, ownerMode: ownerMode),
          const SizedBox(height: 14),
          Divider(
            height: 1,
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(
                Icons.schedule_rounded,
                size: 16,
                color: AppColors.accentPressed,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Demandée ${formatVisitDateTime(visit.requestedAt)}',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          if (visit.requestedFor != null) ...[
            const SizedBox(height: 8),
            Text(
              'Date initialement demandée : ${formatVisitDateTime(visit.requestedFor)}',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 10,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
            decoration: BoxDecoration(
              color: AppColors.accentSoft,
              borderRadius: BorderRadius.circular(15),
            ),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: AppColors.accent.withValues(alpha: .5),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: const Icon(
                    Icons.calendar_month_rounded,
                    size: 18,
                    color: AppColors.black,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'CRÉNEAU DE VISITE',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          letterSpacing: .6,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        formatVisitDateTime(visit.displayDateTime),
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NextActionHint extends StatelessWidget {
  const _NextActionHint({required this.visit, required this.ownerMode});

  final Visit visit;
  final bool ownerMode;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final waitingForMe = visit.nextActionBy == (ownerMode ? 'owner' : 'tenant');
    final message = visit.nextActionBy == 'none'
        ? 'Aucune action en attente.'
        : waitingForMe
        ? 'Une action est attendue de votre part.'
        : 'En attente de la réponse de l’autre participant.';
    final detail =
        visit.status == 'reschedule_pending' && visit.proposedByName != null
        ? 'Créneau proposé par ${visit.proposedByName}.'
        : null;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(
        color: waitingForMe ? AppColors.accentSoft : theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: waitingForMe
              ? AppColors.accent.withValues(alpha: .35)
              : theme.colorScheme.outlineVariant,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            waitingForMe
                ? Icons.notifications_active_outlined
                : Icons.hourglass_top_rounded,
            color: waitingForMe
                ? AppColors.accentPressed
                : AppColors.textSecondary,
            size: 19,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  message,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                if (detail != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    detail,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 10,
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
}

class _NextActionHint extends StatelessWidget {
  const _NextActionHint({required this.visit, required this.ownerMode});

  final Visit visit;
  final bool ownerMode;

  @override
  Widget build(BuildContext context) {
    final waitingForMe = visit.nextActionBy == (ownerMode ? 'owner' : 'tenant');
    final message = visit.nextActionBy == 'none'
        ? 'Aucune action en attente.'
        : waitingForMe
            ? 'Une action est attendue de votre part.'
            : 'En attente de la réponse de l’autre participant.';
    final detail = visit.status == 'reschedule_pending' && visit.proposedByName != null
        ? 'Créneau proposé par ${visit.proposedByName}.'
        : null;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: waitingForMe ? AppColors.warning.withValues(alpha: 0.10) : AppColors.primary.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(message, style: const TextStyle(fontFamily: 'Poppins', fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
        if (detail != null) ...[
          const SizedBox(height: 3),
          Text(detail, style: const TextStyle(fontFamily: 'Poppins', fontSize: 10, color: AppColors.textSecondary)),
        ],
      ]),
    );
  }
}

class _VisitTimeline extends StatelessWidget {
  const _VisitTimeline({required this.visit});

  final Visit visit;

  @override
  Widget build(BuildContext context) {
    final events = visit.history.reversed.toList(growable: false);
    return _InfoCard(
      title: 'Suivi de la visite',
      icon: Icons.timeline_rounded,
      child: events.isEmpty
          ? Text(
              'Aucun changement de statut enregistré.',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 11,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            )
          : Column(
              children: [
                for (var index = 0; index < events.length; index++)
                  _TimelineEvent(
                    event: events[index],
                    last: index == events.length - 1,
                    current: index == 0,
                  ),
              ],
            ),
    );
  }
}

class _TimelineEvent extends StatelessWidget {
  const _TimelineEvent({
    required this.event,
    required this.last,
    required this.current,
  });

  final VisitHistoryEvent event;
  final bool last;
  final bool current;

  @override
  Widget build(BuildContext context) {
    final color = current
        ? Theme.of(context).colorScheme.primary
        : Theme.of(context).colorScheme.onSurfaceVariant;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 30,
            child: Column(
              children: [
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: current
                        ? Theme.of(context).colorScheme.primary
                        : Theme.of(
                            context,
                          ).colorScheme.primary.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    current ? Icons.check_rounded : Icons.circle,
                    size: current ? 14 : 7,
                    color: current
                        ? Colors.white
                        : Theme.of(context).colorScheme.primary,
                  ),
                ),
                if (!last)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: Theme.of(
                        context,
                      ).colorScheme.primary.withValues(alpha: 0.18),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: last ? 0 : 17),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event.label,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: current
                          ? Theme.of(context).colorScheme.onSurface
                          : color,
                    ),
                  ),
                  if (event.actorName?.isNotEmpty == true)
                    Text(
                      'Par ${event.actorName}',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 10,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  if (event.proposedFor != null)
                    Text(
                      'Créneau proposé : ${formatVisitDateTime(event.proposedFor)}',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 10,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  if (event.previousScheduledAt != null)
                    Text(
                      'Ancien rendez-vous : ${formatVisitDateTime(event.previousScheduledAt)}',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 10,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  if (event.createdAt != null)
                    Text(
                      formatVisitDateTime(event.createdAt),
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 10,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  if (event.reason?.isNotEmpty == true)
                    Text(
                      event.reason!,
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 10,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ListingCard extends StatelessWidget {
  const _ListingCard({required this.visit, this.onOpen});

  final Visit visit;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    return _InfoCard(
      title: 'Logement concerné',
      icon: Icons.home_work_outlined,
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(11),
            child: SizedBox(
              width: 66,
              height: 66,
              child: visit.photoUrl == null || visit.photoUrl!.isEmpty
                  ? ColoredBox(
                      color: Theme.of(context).colorScheme.surfaceContainerHigh,
                      child: Icon(
                        Icons.home_work_outlined,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    )
                  : Image.network(
                      visit.photoUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => ColoredBox(
                        color: Theme.of(
                          context,
                        ).colorScheme.surfaceContainerHigh,
                        child: Icon(
                          Icons.home_work_outlined,
                          color: Theme.of(context).colorScheme.primary,
                        ),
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
                  visit.listingTitle,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${visit.neighborhood} · ${visit.propertyTypeLabel}'
                  '${visit.bedrooms == null ? '' : ' · ${visit.bedrooms} chambres'}',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                if (visit.availabilityStatus != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    visit.availabilityStatus == 'available'
                        ? 'Logement disponible'
                        : 'Disponibilité : ${visit.availabilityStatus}',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 10,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
                if (visit.monthlyRent != null) ...[
                  const SizedBox(height: 5),
                  Text(
                    '${formatVisitMoney(visit.monthlyRent, visit.currency)} / mois',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ],
                if (onOpen != null) ...[
                  const SizedBox(height: 4),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: onOpen,
                      icon: Icon(Icons.open_in_new_rounded, size: 14),
                      label: Text('Voir l’annonce'),
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                  ),
                ],
                if (onOpen != null) ...[
                  const SizedBox(height: 4),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: onOpen,
                      icon: const Icon(Icons.open_in_new_rounded, size: 14),
                      label: const Text('Voir l’annonce'),
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        visualDensity: VisualDensity.compact,
                      ),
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
}

class _ParticipantCard extends StatelessWidget {
  const _ParticipantCard({
    required this.name,
    required this.label,
    this.phone,
    this.location,
    this.onCall,
    this.onWhatsApp,
  });

  final String name;
  final String label;
  final String? phone;
  final String? location;
  final VoidCallback? onCall;
  final VoidCallback? onWhatsApp;

  @override
  Widget build(BuildContext context) {
    return _InfoCard(
      title: label,
      icon: Icons.person_outline,
      trailing: onCall == null && onWhatsApp == null
          ? null
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (onWhatsApp != null)
                  IconButton(
                    tooltip: 'WhatsApp',
                    onPressed: onWhatsApp,
                    icon: Icon(
                      Icons.chat_outlined,
                      color: context.semanticColors.success,
                    ),
                  ),
                if (onCall != null)
                  IconButton(
                    tooltip: 'Appeler',
                    onPressed: onCall,
                    icon: Icon(
                      Icons.call_outlined,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
              ],
            ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 21,
            backgroundColor: Theme.of(
              context,
            ).colorScheme.primary.withValues(alpha: 0.1),
            child: Text(
              name.isEmpty ? '?' : name.trim()[0].toUpperCase(),
              style: TextStyle(
                fontFamily: 'Poppins',
                fontWeight: FontWeight.w700,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name.isEmpty ? 'Utilisateur' : name,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                if (location != null && location!.isNotEmpty)
                  Text(
                    location!,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 10,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                if (phone != null && phone!.isNotEmpty)
                  Text(
                    phone!,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 11,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReasonCard extends StatelessWidget {
  const _ReasonCard({required this.title, required this.reason});

  final String title;
  final String reason;

  @override
  Widget build(BuildContext context) => _InfoCard(
    title: title,
    icon: Icons.info_outline,
    child: Text(
      reason,
      style: TextStyle(
        fontFamily: 'Poppins',
        fontSize: 11,
        color: Theme.of(context).colorScheme.onSurface,
      ),
    ),
  );
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.title,
    required this.icon,
    required this.child,
    this.trailing,
  });

  final String title;
  final IconData icon;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return _CardShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppColors.accentSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 17, color: AppColors.accentPressed),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _CardShell extends StatelessWidget {
  const _CardShell({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(
        color: Theme.of(
          context,
        ).colorScheme.outlineVariant.withValues(alpha: 0.6),
      ),
      boxShadow: AppColors.cardShadow,
    ),
    child: child,
  );
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.primary = false,
    this.isLoading = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool primary;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final style = ButtonStyle(
      minimumSize: WidgetStateProperty.all(const Size.fromHeight(48)),
      padding: WidgetStateProperty.all(
        const EdgeInsets.symmetric(horizontal: 8),
      ),
      textStyle: WidgetStateProperty.all(
        TextStyle(fontFamily: 'Poppins', fontSize: 10),
      ),
    );
    final child = isLoading
        ? const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          );
    return primary
        ? FilledButton(onPressed: onPressed, style: style, child: child)
        : OutlinedButton(onPressed: onPressed, style: style, child: child);
  }
}
