import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../routes/app_routes.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/admin_setting.dart';
import '../providers/admin_setting_provider.dart';
import '../widgets/admin_error_state.dart';
import '../widgets/admin_loading_state.dart';
import '../widgets/admin_scaffold.dart';

class AdminSettingsScreen extends StatefulWidget {
  const AdminSettingsScreen({super.key});

  @override
  State<AdminSettingsScreen> createState() => _AdminSettingsScreenState();
}

class _AdminSettingsScreenState extends State<AdminSettingsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AdminSettingProvider>().loadSettings();
    });
  }

  @override
  Widget build(BuildContext context) {
    return AdminScaffold(
      title: 'Paramètres',
      subtitle: 'Configuration contrôlée de la plateforme',
      currentRoute: AppRoutes.adminSettings,
      onNavigate: (route) {
        if (route.isNotEmpty) Navigator.of(context).pushNamed(route);
      },
      onNotificationsTap: () {
        Navigator.of(context).pushNamed(AppRoutes.adminNotifications);
      },
      child: Consumer<AdminSettingProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading) {
            return const Center(
              child: AdminLoadingState(type: AdminLoadingType.form),
            );
          }
          if (provider.hasError) {
            return AdminErrorState(
              message: provider.errorMessage ?? 'Erreur inconnue',
              onRetry: provider.loadSettings,
            );
          }

          final settings =
              provider.allSettings.where((setting) => setting.editable).toList()
                ..sort((a, b) {
                  final groupOrder = a.group.displayName.compareTo(
                    b.group.displayName,
                  );
                  return groupOrder != 0 ? groupOrder : a.key.compareTo(b.key);
                });
          final user = context.watch<AuthProvider>().user;
          final isAdmin = user?.isAdmin == true;
          final permissions = user?.permissions ?? const <String>[];
          final canViewHistory = isAdmin ||
              permissions.contains('admin.settings.history.view') ||
              permissions.contains('admin.settings.view');

          return RefreshIndicator(
            onRefresh: provider.loadSettings,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Text(
                  'Seuls les paramètres explicitement gérés par l’application sont modifiables. Les secrets techniques ne sont pas affichés.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 12),
                for (final group in [
                  AdminSettingGroup.general,
                  AdminSettingGroup.realEstate,
                  AdminSettingGroup.communication,
                  AdminSettingGroup.security,
                ]) ...[
                  Padding(
                    padding: const EdgeInsets.only(top: 18, bottom: 8),
                    child: Text(
                      group.displayName,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                  ...settings
                      .where((setting) => setting.group == group)
                      .map((setting) => _settingTile(
                            setting,
                            provider,
                            isAdmin,
                            permissions,
                            canViewHistory,
                          )),
                  if (group == AdminSettingGroup.security)
                    const Card(
                      child: ListTile(
                        leading: Icon(Icons.shield_outlined),
                        title: Text('Sécurité gérée côté serveur'),
                        subtitle: Text(
                          'Les secrets, sessions techniques, clés privées et protections fondamentales ne sont pas modifiables depuis l’application mobile.',
                        ),
                      ),
                    ),
                ],
                if (settings.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(
                      child: Text('Aucun paramètre métier modifiable disponible.'),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _settingTile(
    AdminSetting setting,
    AdminSettingProvider provider,
    bool isAdmin,
    List<String> permissions,
    bool canViewHistory,
  ) {
    final editable = setting.editable &&
        (isAdmin ||
            permissions.contains(setting.permission) ||
            permissions.contains('admin.settings.update'));
    final valueLabel = setting.isSensitive ? '••••••' : setting.displayValue;
    return Card(
      color: AppColors.surface,
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        title: Text(
          setting.displayKey,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          '${setting.description ?? setting.key}\\n$valueLabel',
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
        ),
        isThreeLine: true,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (setting.isBoolean)
              Switch(
                value: setting.boolValue,
                onChanged: editable
                    ? (value) => _updateSetting(
                        setting,
                        value ? 'true' : 'false',
                        provider,
                      )
                    : null,
              )
            else
              Icon(
                editable ? Icons.edit_outlined : Icons.lock_outline,
                color: AppColors.textTertiary,
              ),
            if (canViewHistory)
              IconButton(
                tooltip: 'Historique des modifications',
                onPressed: () => _showHistory(setting, provider),
                icon: const Icon(Icons.history_outlined),
              ),
          ],
        ),
        onTap: editable && !setting.isBoolean
            ? () => setting.isFile
                ? _uploadLogo(setting, provider)
                : _editSetting(setting, provider)
            : null,
      ),
    );
  }

  Future<void> _uploadLogo(
    AdminSetting setting,
    AdminSettingProvider provider,
  ) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      allowMultiple: false,
      withData: false,
    );
    final path = result?.files.single.path;
    if (path == null || path.isEmpty) return;

    final success = await provider.uploadLogo(
      path,
      expectedUpdatedAt: setting.updatedAt,
      reason: 'Mise à jour du logo officiel',
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Logo de LogeFacile mis à jour.'
              : provider.errorMessage ?? 'Impossible de téléverser le logo.',
        ),
        backgroundColor: success ? AppColors.success : AppColors.error,
      ),
    );
  }

  bool _isValidJsonContainer(String value) {
    try {
      final decoded = jsonDecode(value);
      return decoded is Map || decoded is List;
    } on FormatException {
      return false;
    }
  }

  Future<void> _showHistory(
    AdminSetting setting,
    AdminSettingProvider provider,
  ) async {
    final historyFuture = provider.getSettingHistory(setting.key);
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Historique · ${setting.displayKey}'),
        content: SizedBox(
          width: 480,
          child: FutureBuilder<List<Map<String, dynamic>>>(
            future: historyFuture,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Text(
                  'Impossible de charger l’historique : ${snapshot.error}',
                );
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.data!.isEmpty) {
                return const Text('Aucune modification enregistrée.');
              }
              return ListView(
                shrinkWrap: true,
                children: snapshot.data!.map((entry) {
                  final actor = entry['changed_by'];
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      '${entry['old_value'] ?? '—'} → ${entry['new_value'] ?? '—'}',
                    ),
                    subtitle: Text(
                      [
                        if (actor is Map && actor['name'] != null)
                          'Par ${actor['name']}',
                        'Statut : ${entry['status'] ?? 'inconnu'}',
                        if (entry['effective_at'] != null)
                          'Effet : ${entry['effective_at']}',
                        if (entry['created_at'] != null)
                          'Créée : ${entry['created_at']}',
                        if (entry['reason'] != null && entry['reason'].toString().isNotEmpty)
                          'Motif : ${entry['reason']}',
                      ].join(' · '),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }

  Future<void> _editSetting(
    AdminSetting setting,
    AdminSettingProvider provider,
  ) async {
    final controller = TextEditingController(text: setting.value);
    final formKey = GlobalKey<FormState>();
    var schedule = false;
    DateTime? effectiveAt;
    final reasonController = TextEditingController();
    final isFinancial = setting.key == 'default_currency';

    final save = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(setting.displayKey),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: controller,
                  keyboardType: setting.isNumber
                      ? const TextInputType.numberWithOptions(decimal: true)
                      : TextInputType.text,
                  maxLines: setting.type == AdminSettingType.json ||
                          setting.type == AdminSettingType.array
                      ? 8
                      : 1,
                  decoration: InputDecoration(
                    labelText: setting.type.displayName,
                    helperText: setting.description,
                    alignLabelWithHint: true,
                  ),
                  validator: (value) {
                    if (setting.type == AdminSettingType.integer &&
                        int.tryParse(value ?? '') == null) {
                      return 'Saisissez un nombre entier.';
                    }
                    if (setting.type == AdminSettingType.float &&
                        double.tryParse(value ?? '') == null) {
                      return 'Saisissez un nombre valide.';
                    }
                    if ((setting.type == AdminSettingType.json ||
                            setting.type == AdminSettingType.array) &&
                        !_isValidJsonContainer(value ?? '')) {
                      return 'Saisissez un JSON valide (objet ou tableau).';
                    }
                    if (setting.key == 'contact_email' &&
                        !RegExp(
                          r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                        ).hasMatch(value ?? '')) {
                      return 'Saisissez une adresse e-mail valide.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: reasonController,
                  maxLength: 500,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Motif de la modification (facultatif)',
                    alignLabelWithHint: true,
                  ),
                ),
                if (isFinancial) ...[
                  const SizedBox(height: 8),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: schedule,
                    title: const Text('Programmer une date d’effet'),
                    onChanged: (value) {
                      setDialogState(() => schedule = value ?? false);
                    },
                  ),
                  if (schedule)
                    TextButton.icon(
                      onPressed: () async {
                        final now = DateTime.now();
                        final selected = await showDatePicker(
                          context: context,
                          firstDate: now.add(const Duration(days: 1)),
                          lastDate: DateTime(now.year + 5),
                          initialDate: now.add(const Duration(days: 1)),
                        );
                        if (selected != null) {
                          setDialogState(() {
                            effectiveAt = DateTime(
                              selected.year,
                              selected.month,
                              selected.day,
                            );
                          });
                        }
                      },
                      icon: const Icon(Icons.calendar_today_outlined),
                      label: Text(
                        effectiveAt == null
                            ? 'Choisir la date'
                            : '${effectiveAt!.day}/${effectiveAt!.month}/${effectiveAt!.year}',
                      ),
                    ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () {
                if (!(formKey.currentState?.validate() ?? false)) return;
                if (schedule && effectiveAt == null) return;
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Enregistrer'),
            ),
          ],
        ),
      ),
    );

    if (save == true) {
      await _updateSetting(
        setting,
        controller.text.trim(),
        provider,
        effectiveAt: effectiveAt,
        reason: reasonController.text.trim().isEmpty ? null : reasonController.text.trim(),
      );
    }
    controller.dispose();
    reasonController.dispose();
  }

  Future<void> _updateSetting(
    AdminSetting setting,
    String value,
    AdminSettingProvider provider, {
    DateTime? effectiveAt,
    String? reason,
  }) async {
    final success = await provider.updateValue(
      setting.key,
      value,
      effectiveAt: effectiveAt,
      reason: reason,
      expectedUpdatedAt: setting.updatedAt,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? effectiveAt == null
                    ? 'Paramètre enregistré.'
                    : 'Modification programmée.'
              : provider.errorMessage ?? 'Échec de la mise à jour.',
        ),
        backgroundColor: success ? AppColors.success : AppColors.error,
      ),
    );
  }
}
