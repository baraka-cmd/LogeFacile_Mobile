import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/app_state_widgets.dart';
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

  Future<void> _proposeTime(Visit visit) async {
    final now = DateTime.now();
    final current =
        visit.proposedFor ?? visit.scheduledAt ?? visit.requestedFor;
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

    await _act(
      (provider) => provider.proposeTime(
        id: visit.id,
        ownerMode: widget.ownerMode,
        proposedFor: proposedFor,
      ),
      'Votre proposition a été envoyée.',
    );
  }

  Future<void> _reject(Visit visit) async {
    final reason = await _reasonDialog(
      title: 'Refuser la demande',
      hint: 'Motif du refus (facultatif)',
      confirmLabel: 'Refuser',
    );
    if (reason == null) return;
    await _act(
      (provider) => provider.rejectVisit(visit.id, reason: reason),
      'La demande a été refusée.',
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
    var noShowBy = 'unknown';
    final reasonController = TextEditingController();
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Signaler une absence'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Qui ne s’est pas présenté au rendez-vous ?',
                style: TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: noShowBy,
                decoration: const InputDecoration(
                  labelText: 'Personne concernée',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 'tenant', child: Text('Le locataire')),
                  DropdownMenuItem(value: 'owner', child: Text('Le propriétaire')),
                  DropdownMenuItem(value: 'both', child: Text('Les deux parties')),
                  DropdownMenuItem(value: 'unknown', child: Text('Non déterminé')),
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
              const SizedBox(height: 4),
              const Text(
                'Cette déclaration sera conservée dans l’historique de la visite.',
                style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Retour'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, {
                'no_show_by': noShowBy,
                'reason': reasonController.text.trim(),
              }),
              child: const Text('Confirmer le signalement'),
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
            child: const Text('Retour'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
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
          backgroundColor: AppColors.cream,
          appBar: AppBar(
            backgroundColor: Colors.white,
            elevation: 0,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Détail de la visite',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (visit != null)
                  Text(
                    visit.reference,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 10,
                      color: AppColors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          body: provider.isLoading && visit == null
              ? const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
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
              : _buildBody(visit),
          bottomNavigationBar: visit == null
              ? null
              : _buildActions(visit, provider),
        );
      },
    );
  }

  Widget _buildBody(Visit visit) {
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
          _VisitHeaderCard(visit: visit),
          const SizedBox(height: 12),
          _VisitTimeline(visit: visit),
          const SizedBox(height: 12),
          _ListingCard(visit: visit),
          const SizedBox(height: 12),
          _ParticipantCard(
            name: personName,
            phone: personPhone,
            label: widget.ownerMode ? 'LOCATAIRE' : 'PROPRIÉTAIRE',
            location: widget.ownerMode
                ? null
                : '${visit.neighborhood} · ${visit.ownerName}',
            onCall: personPhone == null ? null : () => _openPhone(personPhone),
          ),
          if (visit.message?.isNotEmpty == true) ...[
            const SizedBox(height: 12),
            _InfoCard(
              title: 'Message du locataire',
              icon: Icons.chat_bubble_outline,
              child: Text(
                visit.message!,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12,
                  height: 1.5,
                  color: AppColors.textPrimary,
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
          if (visit.cancellationReason?.isNotEmpty == true) ...[
            const SizedBox(height: 12),
            _ReasonCard(
              title: 'Motif de l’annulation',
              reason: visit.cancellationReason!,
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
        ],
      ),
    );
  }

  Widget _buildActions(Visit visit, VisitProvider provider) {
    final isBusy = provider.updatingVisitId == visit.id;
    final isPending = visit.status == 'pending';
    final needsTenantConfirmation =
        visit.status == 'awaiting_tenant_confirmation' && !widget.ownerMode;
    final needsOtherPartyConfirmation =
        visit.status == 'reschedule_pending' &&
        visit.proposedBy != (widget.ownerMode ? visit.ownerId : visit.tenantId);
    final isActive = [
      'pending',
      'awaiting_tenant_confirmation',
      'reschedule_pending',
      'confirmed',
    ].contains(visit.status);
    final canComplete =
        widget.ownerMode &&
        visit.status == 'confirmed' &&
        visit.scheduledAt?.isBefore(DateTime.now()) == true;

    final buttons = <Widget>[];
    if (widget.ownerMode && isPending) {
      buttons.add(
        _ActionButton(
          label: 'Accepter',
          icon: Icons.check_circle_outline,
          primary: true,
          isLoading: isBusy,
          onPressed: () => _act(
            (provider) => provider.acceptVisit(visit.id),
            'La date est acceptée. Le locataire doit la confirmer.',
          ),
        ),
      );
      buttons.add(
        _ActionButton(
          label: 'Refuser',
          icon: Icons.close_rounded,
          onPressed: isBusy ? null : () => _reject(visit),
        ),
      );
    }
    if (needsTenantConfirmation || needsOtherPartyConfirmation) {
      buttons.add(
        _ActionButton(
          label: 'Confirmer le créneau',
          icon: Icons.event_available_outlined,
          primary: true,
          isLoading: isBusy,
          onPressed: () => _act(
            (provider) => provider.confirmVisit(
              id: visit.id,
              ownerMode: widget.ownerMode,
            ),
            'Le créneau est confirmé.',
          ),
        ),
      );
    }
    if (isActive) {
      buttons.add(
        _ActionButton(
          label: visit.status == 'confirmed'
              ? 'Proposer une autre date'
              : 'Proposer un créneau',
          icon: Icons.edit_calendar_outlined,
          onPressed: isBusy ? null : () => _proposeTime(visit),
        ),
      );
      buttons.add(
        _ActionButton(
          label: 'Annuler la visite',
          icon: Icons.event_busy_outlined,
          onPressed: isBusy ? null : () => _cancel(visit),
        ),
      );
    }
    if (canComplete) {
      buttons.add(
        _ActionButton(
          label: 'Marquer terminée',
          icon: Icons.check_circle_outline,
          primary: true,
          isLoading: isBusy,
          onPressed: () => _act(
            (provider) => provider.completeVisit(visit.id, noShow: false),
            'La visite est terminée.',
          ),
        ),
      );
      buttons.add(
        _ActionButton(
          label: 'Visite non honorée',
          icon: Icons.person_off_outlined,
          onPressed: isBusy
              ? null
              : () => _markNoShow(visit),
        ),
      );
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
  const _VisitHeaderCard({required this.visit});

  final Visit visit;

  @override
  Widget build(BuildContext context) {
    return _CardShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  visit.reference,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              VisitStatusBadge(visit: visit),
            ],
          ),
          const SizedBox(height: 9),
          Row(
            children: [
              const Icon(
                Icons.schedule_rounded,
                size: 15,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Demandée ${formatVisitDateTime(visit.requestedAt)}',
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.event_outlined,
                  size: 18,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    formatVisitDateTime(visit.displayDateTime),
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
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
                color: AppColors.textSecondary,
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
    final color = current ? AppColors.primary : AppColors.textTertiary;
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
                        ? AppColors.primary
                        : AppColors.primary.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    current ? Icons.check_rounded : Icons.circle,
                    size: current ? 14 : 7,
                    color: current ? Colors.white : AppColors.primary,
                  ),
                ),
                if (!last)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: AppColors.primary.withValues(alpha: 0.18),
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
                      color: current ? AppColors.textPrimary : color,
                    ),
                  ),
                  if (event.createdAt != null)
                    Text(
                      formatVisitDateTime(event.createdAt),
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 10,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  if (event.reason?.isNotEmpty == true)
                    Text(
                      event.reason!,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 10,
                        color: AppColors.textSecondary,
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
  const _ListingCard({required this.visit});

  final Visit visit;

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
                  ? const ColoredBox(
                      color: AppColors.surface,
                      child: Icon(
                        Icons.home_work_outlined,
                        color: AppColors.primary,
                      ),
                    )
                  : Image.network(
                      visit.photoUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const ColoredBox(
                        color: AppColors.surface,
                        child: Icon(
                          Icons.home_work_outlined,
                          color: AppColors.primary,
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
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${visit.neighborhood} · ${visit.propertyTypeLabel}',
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
                if (visit.monthlyRent != null) ...[
                  const SizedBox(height: 5),
                  Text(
                    '${formatVisitMoney(visit.monthlyRent, visit.currency)} / mois',
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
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
  });

  final String name;
  final String label;
  final String? phone;
  final String? location;
  final VoidCallback? onCall;

  @override
  Widget build(BuildContext context) {
    return _InfoCard(
      title: label,
      icon: Icons.person_outline,
      trailing: onCall == null
          ? null
          : IconButton(
              tooltip: 'Appeler',
              onPressed: onCall,
              icon: const Icon(Icons.call_outlined, color: AppColors.primary),
            ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 21,
            backgroundColor: AppColors.primary.withValues(alpha: 0.1),
            child: Text(
              name.isEmpty ? '?' : name.trim()[0].toUpperCase(),
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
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
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (location != null && location!.isNotEmpty)
                  Text(
                    location!,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 10,
                      color: AppColors.textSecondary,
                    ),
                  ),
                if (phone != null && phone!.isNotEmpty)
                  Text(
                    phone!,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 11,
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
      style: const TextStyle(
        fontFamily: 'Poppins',
        fontSize: 11,
        color: AppColors.textPrimary,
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
    return _CardShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 17, color: AppColors.primary),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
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
      color: Colors.white,
      borderRadius: BorderRadius.circular(17),
      border: Border.all(color: AppColors.borderColor.withValues(alpha: 0.6)),
      boxShadow: AppColors.softShadow,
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
        const TextStyle(fontFamily: 'Poppins', fontSize: 10),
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
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          );
    return primary
        ? FilledButton(onPressed: onPressed, style: style, child: child)
        : OutlinedButton(onPressed: onPressed, style: style, child: child);
  }
}
