import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../../../routes/app_routes.dart';
import '../../../../shared/auth/domain/entities/user.dart';
import '../../../../shared/auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/admin_backup.dart';
import '../providers/admin_backup_provider.dart';
import '../../../presentation/widgets/admin_error_state.dart';
import '../../../presentation/widgets/admin_loading_state.dart';
import '../../../presentation/widgets/admin_scaffold.dart';

class AdminBackupsScreen extends StatefulWidget {
  const AdminBackupsScreen({super.key});

  @override
  State<AdminBackupsScreen> createState() => _AdminBackupsScreenState();
}

class _AdminBackupsScreenState extends State<AdminBackupsScreen> {
  Timer? _pollTimer;
  bool _polling = false;
  BackupSchedule? _scheduleDraft;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AdminBackupProvider>().load();
    });
    _pollTimer = Timer.periodic(const Duration(seconds: 5), (_) async {
      if (!mounted || _polling) return;
      final provider = context.read<AdminBackupProvider>();
      if (!provider.hasActiveOperations) return;
      _polling = true;
      try {
        await provider.pollActiveOperations();
      } finally {
        _polling = false;
      }
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  bool _can(User? user, String permission) =>
      user?.isAdmin == true || user?.permissions.contains(permission) == true;

  @override
  Widget build(BuildContext context) {
    return AdminScaffold(
      title: 'Sauvegardes',
      subtitle: 'Continuité des données et contrôles de restauration',
      currentRoute: AppRoutes.adminBackups,
      onNavigate: (route) {
        if (route.isNotEmpty) Navigator.of(context).pushNamed(route);
      },
      onNotificationsTap: () => Navigator.of(context).pushNamed(AppRoutes.adminNotifications),
      child: Consumer<AdminBackupProvider>(
        builder: (context, provider, _) {
          if (provider.isLoading && provider.overview == null) {
            return const Center(child: AdminLoadingState(type: AdminLoadingType.cards));
          }
          if (provider.errorMessage != null && provider.overview == null) {
            return AdminErrorState(message: provider.errorMessage!, onRetry: provider.load);
          }

          final user = context.watch<AuthProvider>().user;
          _scheduleDraft ??= provider.schedule;
          final overview = provider.overview;
          return RefreshIndicator(
            onRefresh: () => provider.pollActiveOperations(),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              children: [
                if (provider.errorMessage != null) _MessageBanner(message: provider.errorMessage!, isError: true),
                if (provider.actionMessage != null) _MessageBanner(message: provider.actionMessage!),
                if (overview == null)
                  const _SectionCard(child: Text('Les indicateurs de sauvegarde sont indisponibles.'))
                else ...[
                  _OverviewGrid(overview: overview),
                  const SizedBox(height: 14),
                  _ProtectionCard(protection: overview.protection),
                ],
                const SizedBox(height: 16),
                _ScheduleCard(
                  schedule: _scheduleDraft,
                  saving: provider.isSavingSchedule,
                  canManage: _can(user, 'admin.backups.manage_schedule'),
                  onSave: _saveSchedule,
                ),
                const SizedBox(height: 16),
                _SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text('Historique', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                          ),
                          if (_can(user, 'admin.backups.create'))
                            FilledButton.icon(
                              onPressed: provider.isCreating ? null : _createBackup,
                              icon: provider.isCreating
                                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                                  : const Icon(Icons.add),
                              label: const Text('Créer'),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (provider.backups.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 16),
                          child: Text('Aucune sauvegarde enregistrée.'),
                        )
                      else
                        for (final backup in provider.backups) ...[
                          _BackupCard(
                            backup: backup,
                            canDownload: _can(user, 'admin.backups.download'),
                            canVerify: _can(user, 'admin.backups.verify'),
                            canRestore: _can(user, 'admin.backups.restore'),
                            canDelete: _can(user, 'admin.backups.delete'),
                            onDownload: () => _download(backup),
                            onVerify: () => provider.verify(backup.uuid),
                            onRestore: () => _restore(backup),
                            onDelete: () => _delete(backup),
                          ),
                          const SizedBox(height: 10),
                        ],
                      if (provider.backups.isNotEmpty) ...[
                        const Divider(height: 20),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${provider.backupTotal} sauvegarde${provider.backupTotal > 1 ? 's' : ''} · page ${provider.currentPage}/${provider.lastPage}',
                                style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Page précédente',
                              onPressed: provider.currentPage <= 1
                                  ? null
                                  : () => provider.load(showLoading: false, page: provider.currentPage - 1),
                              icon: const Icon(Icons.chevron_left),
                            ),
                            IconButton(
                              tooltip: 'Page suivante',
                              onPressed: provider.currentPage >= provider.lastPage
                                  ? null
                                  : () => provider.load(showLoading: false, page: provider.currentPage + 1),
                              icon: const Icon(Icons.chevron_right),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                if (provider.activeRestoration != null) ...[
                  const SizedBox(height: 16),
                  _RestorationCard(restoration: provider.activeRestoration!),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _createBackup() async {
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (_) => const _CreateBackupDialog(),
    );
    if (!mounted || result == null) return;
    await context.read<AdminBackupProvider>().create(name: result['name']!, scope: result['scope']!);
  }

  Future<void> _download(AdminBackup backup) async {
    final file = await context.read<AdminBackupProvider>().download(backup.uuid);
    if (!mounted || file == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Archive chiffrée enregistrée dans le stockage privé de l’appareil.')),
    );
  }

  Future<void> _restore(AdminBackup backup) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => const _RestoreTestDialog(),
    );
    if (!mounted || reason == null) return;
    await context.read<AdminBackupProvider>().restoreIsolated(uuid: backup.uuid, reason: reason);
  }

  Future<void> _delete(AdminBackup backup) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer cette sauvegarde ?'),
        content: Text('L’archive chiffrée « ${backup.name} » et sa fiche seront supprimées. Les opérations de restauration historiques seront conservées.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Supprimer')),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    await context.read<AdminBackupProvider>().delete(backup.uuid);
  }

  Future<void> _saveSchedule(BackupSchedule schedule) async {
    final success = await context.read<AdminBackupProvider>().updateSchedule(schedule);
    if (success && mounted) setState(() => _scheduleDraft = context.read<AdminBackupProvider>().schedule);
  }
}

class _OverviewGrid extends StatelessWidget {
  const _OverviewGrid({required this.overview});
  final BackupOverview overview;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final columns = constraints.maxWidth > 900 ? 4 : 2;
      final width = (constraints.maxWidth - (columns - 1) * 10) / columns;
      return Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          _MetricCard(label: 'Archives', value: '${overview.totalBackups}', icon: Icons.inventory_2_outlined, width: width),
          _MetricCard(label: 'Valides', value: '${overview.completedBackups}', icon: Icons.verified_outlined, width: width),
          _MetricCard(label: 'À traiter', value: '${overview.pendingBackups}', icon: Icons.hourglass_top, width: width),
          _MetricCard(label: 'Espace utilisé', value: _formatBytes(overview.storageBytes), icon: Icons.storage_outlined, width: width),
        ],
      );
    },
  );
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.label, required this.value, required this.icon, required this.width});
  final String label;
  final String value;
  final IconData icon;
  final double width;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    child: _SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.accent),
          const SizedBox(height: 12),
          Text(value, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(color: AppColors.textSecondary)),
        ],
      ),
    ),
  );
}

class _ProtectionCard extends StatelessWidget {
  const _ProtectionCard({required this.protection});
  final BackupProtection protection;

  @override
  Widget build(BuildContext context) => _SectionCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('État de protection', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        _ProtectionLine(label: 'Chiffrement AES-256-GCM', valid: protection.encryptionConfigured),
        _ProtectionLine(label: 'Stockage privé', valid: protection.privateStorage),
        _ProtectionLine(label: 'Copie distante indépendante', valid: protection.remoteStorage, neutral: !protection.remoteStorage),
        _ProtectionLine(label: 'Service de restauration isolée', valid: protection.isolatedRestoreAvailable, neutral: !protection.isolatedRestoreAvailable),
        const _ProtectionLine(label: 'Restauration directe de production', valid: false, neutral: true),
        const SizedBox(height: 7),
        const Text(
          'Une copie locale ne protège pas contre la panne complète du serveur. Configurez un disque distant privé et une clé dédiée en production.',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 12, height: 1.4),
        ),
        const SizedBox(height: 4),
        const Text(
          'L’état du service confirme l’accès SQL et au client mysql; les droits de création de la base isolée sont vérifiés au lancement du test.',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 12, height: 1.4),
        ),
      ],
    ),
  );
}

class _ProtectionLine extends StatelessWidget {
  const _ProtectionLine({required this.label, required this.valid, this.neutral = false});
  final String label;
  final bool valid;
  final bool neutral;

  @override
  Widget build(BuildContext context) {
    final color = valid ? Colors.green.shade700 : neutral ? AppColors.textSecondary : Colors.red.shade700;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Icon(valid ? Icons.check_circle_outline : neutral ? Icons.info_outline : Icons.error_outline, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(child: Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w600))),
          Text(valid ? 'Actif' : neutral ? 'À configurer' : 'Inactif', style: TextStyle(color: color, fontSize: 12)),
        ],
      ),
    );
  }
}

class _ScheduleCard extends StatefulWidget {
  const _ScheduleCard({required this.schedule, required this.saving, required this.canManage, required this.onSave});
  final BackupSchedule? schedule;
  final bool saving;
  final bool canManage;
  final ValueChanged<BackupSchedule> onSave;

  @override
  State<_ScheduleCard> createState() => _ScheduleCardState();
}

class _ScheduleCardState extends State<_ScheduleCard> {
  late final TextEditingController _daily = TextEditingController();
  late final TextEditingController _weekly = TextEditingController();
  late final TextEditingController _monthly = TextEditingController();
  late final TextEditingController _manual = TextEditingController();
  bool? _enabled;
  String? _time;

  @override
  void didUpdateWidget(covariant _ScheduleCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final value = widget.schedule;
    if (value != null && _time == null) {
      _enabled = value.enabled;
      _time = value.dailyAt;
      _daily.text = '${value.dailyRetentionDays}';
      _weekly.text = '${value.weeklyRetentionWeeks}';
      _monthly.text = '${value.monthlyRetentionMonths}';
      _manual.text = '${value.manualRetentionDays}';
    }
  }

  @override
  void dispose() {
    _daily.dispose();
    _weekly.dispose();
    _monthly.dispose();
    _manual.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _SectionCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Planification et conservation', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        Text('Sauvegarde complète quotidienne à l’heure locale configurée (${widget.schedule?.timezone ?? 'UTC'}).', style: const TextStyle(color: AppColors.textSecondary)),
        if (widget.schedule == null)
          const Padding(padding: EdgeInsets.only(top: 10), child: LinearProgressIndicator())
        else ...[
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: const Text('Activer la sauvegarde automatique'),
            subtitle: Text('Dernière mise en file : ${widget.schedule!.lastDispatchedOn ?? 'jamais'}'),
            value: _enabled ?? widget.schedule!.enabled,
            onChanged: widget.canManage ? (value) => setState(() => _enabled = value) : null,
          ),
          OutlinedButton.icon(
            onPressed: !widget.canManage ? null : () async {
              final parts = (_time ?? widget.schedule!.dailyAt).split(':');
              final picked = await showTimePicker(
                context: context,
                initialTime: TimeOfDay(hour: int.tryParse(parts.first) ?? 2, minute: int.tryParse(parts.last) ?? 0),
              );
              if (picked != null) setState(() => _time = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}');
            },
            icon: const Icon(Icons.schedule),
            label: Text('Heure : ${_time ?? widget.schedule!.dailyAt}'),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              _RetentionField(controller: _daily, label: 'Quotidiennes (jours)', enabled: widget.canManage),
              _RetentionField(controller: _weekly, label: 'Hebdomadaires (semaines)', enabled: widget.canManage),
              _RetentionField(controller: _monthly, label: 'Mensuelles (mois)', enabled: widget.canManage),
              _RetentionField(controller: _manual, label: 'Manuelles (jours)', enabled: widget.canManage),
            ],
          ),
          if (widget.canManage) ...[
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                onPressed: widget.saving ? null : _save,
                icon: widget.saving
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.save_outlined),
                label: const Text('Enregistrer'),
              ),
            ),
          ],
        ],
      ],
    ),
  );

  void _save() {
    final current = widget.schedule!;
    final daily = int.tryParse(_daily.text);
    final weekly = int.tryParse(_weekly.text);
    final monthly = int.tryParse(_monthly.text);
    final manual = int.tryParse(_manual.text);
    if (daily == null || daily < 1 || daily > 90 || weekly == null || weekly < 1 || weekly > 52 || monthly == null || monthly < 1 || monthly > 24 || manual == null || manual < 1 || manual > 365) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Valeurs de rétention hors limites.')));
      return;
    }
    widget.onSave(BackupSchedule(
      enabled: _enabled ?? current.enabled,
      dailyAt: _time ?? current.dailyAt,
      timezone: current.timezone,
      dailyRetentionDays: daily,
      weeklyRetentionWeeks: weekly,
      monthlyRetentionMonths: monthly,
      manualRetentionDays: manual,
      lastDispatchedOn: current.lastDispatchedOn,
    ));
  }
}

class _RetentionField extends StatelessWidget {
  const _RetentionField({required this.controller, required this.label, required this.enabled});
  final TextEditingController controller;
  final String label;
  final bool enabled;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 180,
    child: TextField(
      controller: controller,
      enabled: enabled,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
    ),
  );
}

class _BackupCard extends StatelessWidget {
  const _BackupCard({
    required this.backup,
    required this.canDownload,
    required this.canVerify,
    required this.canRestore,
    required this.canDelete,
    required this.onDownload,
    required this.onVerify,
    required this.onRestore,
    required this.onDelete,
  });

  final AdminBackup backup;
  final bool canDownload;
  final bool canVerify;
  final bool canRestore;
  final bool canDelete;
  final VoidCallback onDownload;
  final VoidCallback onVerify;
  final VoidCallback onRestore;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AppColors.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(backup.name, style: const TextStyle(fontWeight: FontWeight.w700))),
            _StatusChip(status: backup.status),
          ],
        ),
        const SizedBox(height: 7),
        Text(
          '${_scopeLabel(backup.scope)} · ${backup.type == 'automatic' ? 'Automatique' : 'Manuelle'} · ${_formatDate(backup.createdAt)}',
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
        ),
        const SizedBox(height: 4),
        Text(
          '${backup.fileSize == null ? 'Taille en attente' : _formatBytes(backup.fileSize!)} · ${backup.encryptionStatus} · Contrôle : ${_verificationLabel(backup.verificationStatus)}',
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
        ),
        if (backup.errorMessage != null) ...[
          const SizedBox(height: 5),
          Text(backup.errorMessage!, style: TextStyle(color: Colors.red.shade700, fontSize: 12)),
        ],
        const SizedBox(height: 7),
        Wrap(
          spacing: 2,
          runSpacing: 2,
          children: [
            if (canDownload && backup.canDownload)
              IconButton(tooltip: 'Télécharger l’archive chiffrée', onPressed: onDownload, icon: const Icon(Icons.download_outlined)),
            if (canVerify && backup.canVerify)
              IconButton(tooltip: 'Vérifier l’intégrité', onPressed: onVerify, icon: const Icon(Icons.fact_check_outlined)),
            if (canRestore && backup.canRestoreIsolated)
              IconButton(tooltip: 'Tester une restauration isolée', onPressed: onRestore, icon: const Icon(Icons.restore_outlined)),
            if (canDelete)
              IconButton(tooltip: 'Supprimer', onPressed: onDelete, icon: const Icon(Icons.delete_outline)),
          ],
        ),
      ],
    ),
  );
}

class _RestorationCard extends StatelessWidget {
  const _RestorationCard({required this.restoration});
  final BackupRestoration restoration;

  @override
  Widget build(BuildContext context) => _SectionCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          const Expanded(child: Text('Dernier test de restauration', style: TextStyle(fontWeight: FontWeight.w800))),
          _StatusChip(status: restoration.status),
        ]),
        const SizedBox(height: 6),
        Text('Archive ${restoration.backupUuid}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
        if (restoration.errorMessage != null) Text(restoration.errorMessage!, style: TextStyle(color: Colors.red.shade700)),
        if (restoration.result != null)
          Text('Tables contrôlées : ${restoration.result!['tables_restored'] ?? '—'} · base de production inchangée'),
      ],
    ),
  );
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});
  final String status;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      'completed' => ('Terminée', Colors.green),
      'valid' => ('Valide', Colors.green),
      'failed' || 'invalid' => ('Échec', Colors.red),
      'running' => ('En cours', Colors.orange),
      'pending' => ('En attente', Colors.blue),
      _ => ('Non vérifiée', AppColors.textSecondary),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
      child: Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 11)),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(color: AppColors.surface, border: Border.all(color: AppColors.border), borderRadius: BorderRadius.circular(18)),
    child: child,
  );
}

class _MessageBanner extends StatelessWidget {
  const _MessageBanner({required this.message, this.isError = false});
  final String message;
  final bool isError;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isError ? Colors.red.withValues(alpha: 0.08) : AppColors.accentSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isError ? Colors.red.shade200 : AppColors.border),
      ),
      child: Text(message, style: TextStyle(color: isError ? Colors.red.shade800 : AppColors.textPrimary)),
    ),
  );
}

class _CreateBackupDialog extends StatefulWidget {
  const _CreateBackupDialog();
  @override
  State<_CreateBackupDialog> createState() => _CreateBackupDialogState();
}

class _CreateBackupDialogState extends State<_CreateBackupDialog> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController(text: 'Sauvegarde manuelle');
  String _scope = 'full';

  @override
  void dispose() { _name.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Créer une sauvegarde'),
    content: Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextFormField(
            controller: _name,
            maxLength: 120,
            decoration: const InputDecoration(labelText: 'Nom', border: OutlineInputBorder()),
            validator: (value) => value == null || value.trim().length < 3 ? 'Saisissez un nom de 3 caractères minimum.' : null,
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _scope,
            decoration: const InputDecoration(labelText: 'Périmètre', border: OutlineInputBorder()),
            items: const [
              DropdownMenuItem(value: 'full', child: Text('Base de données + fichiers')),
              DropdownMenuItem(value: 'database', child: Text('Base de données')),
              DropdownMenuItem(value: 'files', child: Text('Fichiers stockés localement')),
            ],
            onChanged: (value) => setState(() => _scope = value ?? 'full'),
          ),
          const SizedBox(height: 10),
          const Text('La tâche est mise en file. Le succès sera affiché après chiffrement et vérification de l’archive.', style: TextStyle(fontSize: 12)),
        ],
      ),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
      FilledButton(onPressed: () {
        if (!_formKey.currentState!.validate()) return;
        Navigator.pop(context, {'name': _name.text.trim(), 'scope': _scope});
      }, child: const Text('Mettre en file')),
    ],
  );
}

class _RestoreTestDialog extends StatefulWidget {
  const _RestoreTestDialog();
  @override
  State<_RestoreTestDialog> createState() => _RestoreTestDialogState();
}

class _RestoreTestDialogState extends State<_RestoreTestDialog> {
  final _reason = TextEditingController();
  final _confirmation = TextEditingController();
  @override
  void dispose() { _reason.dispose(); _confirmation.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Tester la restauration isolée'),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('L’archive sera vérifiée puis importée dans une base temporaire isolée, ensuite supprimée. La base LogeFacile de production n’est jamais ciblée.'),
          const SizedBox(height: 12),
          TextField(controller: _reason, minLines: 2, maxLines: 3, onChanged: (_) => setState(() {}), decoration: const InputDecoration(labelText: 'Motif (10 caractères minimum)', border: OutlineInputBorder())),
          const SizedBox(height: 10),
          TextField(controller: _confirmation, onChanged: (_) => setState(() {}), decoration: const InputDecoration(labelText: 'Saisir RESTORE_ISOLATED', border: OutlineInputBorder())),
        ],
      ),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
      FilledButton(
        onPressed: _reason.text.trim().length < 10 || _confirmation.text.trim() != 'RESTORE_ISOLATED'
            ? null
            : () => Navigator.pop(context, _reason.text.trim()),
        child: const Text('Lancer le test isolé'),
      ),
    ],
  );
}

String _scopeLabel(String scope) => switch (scope) {
  'database' => 'Base de données',
  'files' => 'Fichiers',
  _ => 'Base + fichiers',
};

String _verificationLabel(String status) => switch (status) {
  'valid' => 'valide',
  'invalid' || 'failed' => 'échec',
  'pending' || 'running' => 'en cours',
  _ => 'à effectuer',
};

String _formatDate(DateTime? date) {
  if (date == null) return 'Date inconnue';
  final local = date.toLocal();
  return '${local.day.toString().padLeft(2, '0')}/${local.month.toString().padLeft(2, '0')}/${local.year} ${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
}

String _formatBytes(int bytes) {
  if (bytes < 1024) return '$bytes o';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} Ko';
  if (bytes < 1024 * 1024 * 1024) return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} Mo';
  return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} Go';
}
