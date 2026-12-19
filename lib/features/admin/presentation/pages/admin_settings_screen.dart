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
          final visibleGroups = <AdminSettingGroup>[
            if (isAdmin || permissions.contains('admin.settings.view') || permissions.contains('admin.settings.general.view'))
              AdminSettingGroup.general,
            if (isAdmin || permissions.contains('admin.settings.view') || permissions.contains('admin.settings.real_estate.view'))
              AdminSettingGroup.realEstate,
            if (isAdmin || permissions.contains('admin.settings.view') || permissions.contains('admin.settings.communication.view'))
              AdminSettingGroup.communication,
            if (isAdmin || permissions.contains('admin.settings.security.view'))
              AdminSettingGroup.security,
          ];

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
                for (final group in visibleGroups) ...[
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
        leading: setting.key == 'site_logo' && setting.publicUrl != null
            ? ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  setting.publicUrl!,
                  width: 48,
                  height: 48,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const Icon(Icons.broken_image_outlined),
                ),
              )
            : null,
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
    final file = await FilePicker.pickFile(type: FileType.image);
    final path = file?.path;
    if (path == null || path.isEmpty) return;

    final success = await provider.uploadLogo(
      path,
      expectedUpdatedAt: setting.updatedAt,
      expectedVersion: setting.version,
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
                      entry['change_type'] == 'activation'
                          ? ((entry['new_value']?.toString() == 'true')
                              ? 'Paramètre activé'
                              : 'Paramètre désactivé')
                          : '${entry['old_value'] ?? '—'} → ${entry['new_value'] ?? '—'}',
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
    final reasonController = TextEditingController();
    final isCurrencyList = setting.key == 'real_estate.allowed_currencies';
    final currencyOptions = setting.validation['options'] is List
        ? (setting.validation['options'] as List).whereType<String>().toList()
        : const <String>['USD', 'CDF'];
    final selectedCurrencies = <String>{};
    if (isCurrencyList) {
      try {
        final decoded = jsonDecode(setting.value);
        if (decoded is List) selectedCurrencies.addAll(decoded.whereType<String>());
      } on FormatException {
        selectedCurrencies.clear();
      }
    }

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
                if (isCurrencyList)
                  FormField<List<String>>(
                    initialValue: selectedCurrencies.toList(),
                    validator: (value) => value == null || value.isEmpty
                        ? 'Choisissez au moins une devise.'
                        : null,
                    builder: (field) => Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Devises autorisées'),
                        const SizedBox(height: 8),
                        for (final currency in currencyOptions)
                          CheckboxListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            title: Text(currency),
                            value: field.value?.contains(currency) ?? false,
                            onChanged: (checked) {
                              final next = <String>{...(field.value ?? const <String>[])};
                              if (checked == true) {
                                next.add(currency);
                              } else {
                                next.remove(currency);
                              }
                              final values = next.toList()..sort();
                              selectedCurrencies
                                ..clear()
                                ..addAll(values);
                              field.didChange(values);
                              setDialogState(() {});
                            },
                          ),
                        if (field.hasError)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              field.errorText!,
                              style: TextStyle(color: Theme.of(context).colorScheme.error),
                            ),
                          ),
                      ],
                    ),
                  )
                else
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
                    helperText: [
                      setting.description,
                      if (setting.validation['min'] != null)
                        'Minimum : ${setting.validation['min']}',
                      if (setting.validation['max'] != null)
                        'Maximum : ${setting.validation['max']}',
                      if (setting.validation['options'] is List)
                        'Choix : ${(setting.validation['options'] as List).join(', ')}',
                    ].whereType<String>().where((item) => item.isNotEmpty).join(' · '),
                    alignLabelWithHint: true,
                  ),
                  validator: (value) {
                    final raw = value ?? '';
                    if (setting.type == AdminSettingType.integer) {
                      final parsed = int.tryParse(raw);
                      if (parsed == null) return 'Saisissez un nombre entier.';
                      final min = setting.validation['min'] as num?;
                      final max = setting.validation['max'] as num?;
                      if (min != null && parsed < min) return 'La valeur minimale est $min.';
                      if (max != null && parsed > max) return 'La valeur maximale est $max.';
                    }
                    if (setting.type == AdminSettingType.float &&
                        double.tryParse(raw) == null) {
                      return 'Saisissez un nombre valide.';
                    }
                    if (setting.type == AdminSettingType.string) {
                      final min = setting.validation['min'] as num?;
                      final max = setting.validation['max'] as num?;
                      if (min != null && raw.trim().length < min) return 'Minimum : $min caractères.';
                      if (max != null && raw.trim().length > max) return 'Maximum : $max caractères.';
                    }
                    if ((setting.type == AdminSettingType.json ||
                            setting.type == AdminSettingType.array) &&
                        !_isValidJsonContainer(raw)) {
                      return 'Saisissez un JSON valide (objet ou tableau).';
                    }
                    if (setting.key == 'real_estate.allowed_currencies') {
                      try {
                        final decoded = jsonDecode(raw);
                        final options = setting.validation['options'];
                        if (decoded is! List || decoded.isEmpty ||
                            (options is List && decoded.any((item) => !options.contains(item)))) {
                          return 'Choisissez au moins une devise autorisée.';
                        }
                      } on FormatException {
                        return 'Saisissez un tableau JSON valide.';
                      }
                    }
                    if (setting.key == 'contact_email' &&
                        !RegExp(r'^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$').hasMatch(raw)) {
                      return 'Saisissez une adresse e-mail valide.';
                    }
                    if (setting.validation['format'] == 'https_url') {
                      final uri = Uri.tryParse(raw);
                      if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
                        return 'Saisissez une URL HTTPS valide.';
                      }
                    }
                    if (setting.validation['format'] == 'phone') {
                      final digits = raw.replaceAll(RegExp(r'\D'), '');
                      if (digits.length < 7 || digits.length > 15) {
                        return 'Le numéro doit contenir entre 7 et 15 chiffres.';
                      }
                    }
                    final allowed = setting.validation['allowed'];
                    if (allowed is List && !allowed.contains(raw)) {
                      return 'Choisissez une valeur autorisée.';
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
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Enregistrer'),
            ),
          ],
        ),
      ),
    );

    if (save == true) {
      final updatedValue = isCurrencyList
          ? jsonEncode(selectedCurrencies.toList()..sort())
          : controller.text.trim();
      await _updateSetting(
        setting,
        updatedValue,
        provider,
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
    String? reason,
  }) async {
    final success = await provider.updateValue(
      setting.key,
      value,
      reason: reason,
      expectedUpdatedAt: setting.updatedAt,
      expectedVersion: setting.version,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Paramètre enregistré.'
              : provider.errorMessage ?? 'Échec de la mise à jour.',
        ),
        backgroundColor: success ? AppColors.success : AppColors.error,
      ),
    );
  }
}
