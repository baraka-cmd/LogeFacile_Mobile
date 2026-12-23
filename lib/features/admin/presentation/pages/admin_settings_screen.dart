import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../routes/app_routes.dart';
import '../../../shared/auth/domain/entities/user.dart';
import '../../../shared/auth/presentation/providers/auth_provider.dart';
import '../../../shared/account/preferences/presentation/providers/preferences_provider.dart';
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
  static const _domains = <(String, String)>[
    ('general', 'Général'),
    ('real_estate', 'Immobilier'),
    ('communication', 'Communication'),
    ('security', 'Sécurité'),
  ];
  final _searchController = TextEditingController();
  String _selectedDomain = 'general';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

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

          final domainSettings =
              provider.allSettings
                  .where((setting) => setting.group.code == _selectedDomain)
                  .toList()
                ..sort((a, b) {
                  return a.label.compareTo(b.label);
                });
          final query = _searchController.text.trim().toLowerCase();
          final settings = domainSettings.where((setting) {
            return query.isEmpty ||
                '${setting.displayKey} ${setting.key} ${setting.description ?? ''} ${setting.isSensitive ? '' : setting.displayValue}'
                    .toLowerCase()
                    .contains(query);
          }).toList();
          final user = context.watch<AuthProvider>().user;

          return RefreshIndicator(
            onRefresh: provider.loadSettings,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              children: [
                _AdminAppearanceSetting(
                  provider: context.watch<PreferencesProvider>(),
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.accentSoft,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.shield_outlined, color: AppColors.textPrimary),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Seuls les paramètres autorisés sont modifiables. Les secrets techniques restent protégés.',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 13,
                            height: 1.45,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Domaines',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 9,
                  runSpacing: 9,
                  children: [
                    for (final (domain, label) in _domains)
                      ChoiceChip(
                        label: Text(label),
                        selected: _selectedDomain == domain,
                        onSelected: (_) =>
                            setState(() => _selectedDomain = domain),
                        showCheckmark: true,
                        selectedColor: AppColors.accentSoft,
                        backgroundColor: AppColors.surface,
                        side: BorderSide(
                          color: _selectedDomain == domain
                              ? AppColors.accent
                              : AppColors.border,
                        ),
                        labelStyle: TextStyle(
                          fontWeight: _selectedDomain == domain
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 18),
                TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Rechercher un paramètre…',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Effacer la recherche',
                            onPressed: () {
                              _searchController.clear();
                              setState(() {});
                            },
                            icon: const Icon(Icons.close),
                          ),
                    filled: true,
                    fillColor: AppColors.surface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Réglages',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      '${settings.length} ${settings.length == 1 ? 'élément' : 'éléments'}',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (settings.isNotEmpty)
                  ...settings.map(
                    (setting) => _settingTile(setting, provider, user),
                  )
                else
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 22,
                      vertical: 30,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          query.isNotEmpty ? Icons.search_off : Icons.tune,
                          size: 30,
                          color: AppColors.textTertiary,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          query.isNotEmpty
                              ? 'Aucun résultat pour « ${_searchController.text.trim()} ».'
                              : _selectedDomain == 'security'
                              ? 'Aucun réglage de sécurité administrable n’est exposé. Les protections et secrets restent configurés côté serveur.'
                              : 'Aucun paramètre accessible dans ce domaine avec vos permissions.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            height: 1.4,
                          ),
                        ),
                      ],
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
    User? user,
  ) {
    final editable =
        setting.editable &&
        (user?.isAdmin == true ||
            (user?.permissions.contains(setting.permission) ?? false));
    final canViewHistory =
        user?.isAdmin == true ||
        (user?.permissions.contains('admin.settings.history.view') ?? false);
    return Card(
      color: AppColors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        contentPadding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
        minVerticalPadding: 10,
        title: Text(
          setting.displayKey,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
        ),
        subtitle: Text(
          '${setting.description?.trim().isNotEmpty == true ? setting.description : '${setting.group.displayName} · ${setting.key}'}\n${setting.isSensitive
              ? 'Valeur protégée'
              : setting.key == 'site_logo' && setting.publicUrl != null
              ? 'Logo configuré'
              : setting.displayValue.isEmpty
              ? 'Non renseigné'
              : setting.displayValue}',
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            height: 1.4,
            fontSize: 12,
            color: AppColors.textSecondary,
          ),
        ),
        isThreeLine: true,
        leading: setting.key == 'site_logo' && setting.publicUrl != null
            ? ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  setting.publicUrl!,
                  width: 44,
                  height: 44,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceMuted,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.broken_image_outlined),
                  ),
                ),
              )
            : Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.accentSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  setting.isBoolean ? Icons.toggle_on_outlined : Icons.tune,
                  color: AppColors.textPrimary,
                  size: 21,
                ),
              ),
        trailing: setting.isBoolean
            ? Switch.adaptive(
                value: setting.boolValue,
                onChanged: editable
                    ? (value) => _updateSetting(
                        setting,
                        value ? 'true' : 'false',
                        provider,
                      )
                    : null,
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: editable
                        ? (setting.key == 'site_logo'
                              ? 'Modifier le logo'
                              : 'Modifier le paramètre')
                        : 'Modification non autorisée',
                    onPressed: editable
                        ? () => setting.key == 'site_logo'
                              ? _uploadLogo(setting, provider)
                              : _editSetting(setting, provider)
                        : null,
                    icon: Icon(
                      editable ? Icons.edit_outlined : Icons.lock_outline,
                      color: AppColors.textTertiary,
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
                  if (canViewHistory)
                    IconButton(
                      tooltip: 'Historique des modifications',
                      onPressed: () => _showHistory(setting, provider),
                      icon: const Icon(Icons.history_outlined),
                      visualDensity: VisualDensity.compact,
                    ),
                ],
              ),
        onTap: !editable || setting.isBoolean
            ? null
            : setting.key == 'site_logo'
            ? () => _uploadLogo(setting, provider)
            : () => _editSetting(setting, provider),
      ),
    );
  }

  Future<void> _uploadLogo(
    AdminSetting setting,
    AdminSettingProvider provider,
  ) async {
    final selected = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 90,
    );
    if (selected == null || !mounted) return;
    final success = await provider.uploadLogo(
      selected.path,
      reason: 'Mise à jour de l’identité visuelle de LogeFacile.',
      expectedVersion: setting.version,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Logo de la plateforme mis à jour.'
              : provider.errorMessage ?? 'Échec du téléversement du logo.',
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
                      setting.isSensitive
                          ? 'Valeur masquée → valeur masquée'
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
    final controller = TextEditingController(
      text: setting.isSensitive ? '' : setting.value,
    );
    final formKey = GlobalKey<FormState>();
    var schedule = false;
    DateTime? effectiveAt;
    final isFinancial = {
      'default_shipping_fee',
      'free_shipping_threshold',
      'tax_rate',
    }.contains(setting.key);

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
                  maxLines:
                      setting.type == AdminSettingType.json ||
                          setting.type == AdminSettingType.array
                      ? 8
                      : 1,
                  decoration: InputDecoration(
                    labelText: setting.type.displayName,
                    helperText: setting.isSensitive
                        ? 'Saisissez une nouvelle valeur. La valeur actuelle reste masquée.'
                        : setting.description,
                    alignLabelWithHint: true,
                  ),
                  validator: (value) {
                    if (setting.isSensitive && (value?.isEmpty ?? true)) {
                      return 'Saisissez une nouvelle valeur.';
                    }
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
      );
    }
    controller.dispose();
  }

  Future<void> _updateSetting(
    AdminSetting setting,
    String value,
    AdminSettingProvider provider, {
    DateTime? effectiveAt,
  }) async {
    final success = await provider.updateValue(
      setting.key,
      value,
      effectiveAt: effectiveAt,
      reason: 'Mise à jour depuis le centre de paramètres LogeFacile.',
      expectedUpdatedAt: setting.updatedAt,
      expectedVersion: setting.version,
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

class _AdminAppearanceSetting extends StatelessWidget {
  const _AdminAppearanceSetting({required this.provider});

  final PreferencesProvider provider;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      color: colors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.contrast_rounded, color: colors.primary),
                const SizedBox(width: 9),
                Text(
                  'Apparence',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              'Choisissez le thème utilisé dans l’administration et le reste de l’application.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<String>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: 'system',
                    icon: Icon(Icons.settings_suggest_outlined, size: 17),
                    label: Text('Système'),
                  ),
                  ButtonSegment(
                    value: 'light',
                    icon: Icon(Icons.light_mode_outlined, size: 17),
                    label: Text('Clair'),
                  ),
                  ButtonSegment(
                    value: 'dark',
                    icon: Icon(Icons.dark_mode_outlined, size: 17),
                    label: Text('Sombre'),
                  ),
                ],
                selected: {provider.preferences.themeMode},
                onSelectionChanged: provider.saving || provider.loading
                    ? null
                    : (selection) async {
                        if (selection.isEmpty) return;
                        try {
                          await provider.setThemeMode(selection.first);
                        } catch (_) {
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Impossible d’enregistrer le thème. Réessayez.',
                              ),
                            ),
                          );
                        }
                      },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
