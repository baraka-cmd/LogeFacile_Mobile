// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/preferences_provider.dart';
import '../../../../auth/presentation/providers/auth_provider.dart';
import '../../../../../../shared/widgets/navigation/logefacile_drawer.dart';
import '../../../../../../shared/widgets/navigation/logefacile_bottom_navigation.dart';
import '../widgets/settings_ui.dart';

class AppearanceSettingsScreen extends StatelessWidget {
  const AppearanceSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final showGlobalNavigation = auth.isOwner || auth.isTenant;
    return Scaffold(
      drawer: showGlobalNavigation ? const LogeFacileDrawer() : null,
      bottomNavigationBar: showGlobalNavigation
          ? const LogeFacileBottomNavigation()
          : null,
      appBar: AppBar(title: const Text('Apparence et langue')),
      body: Consumer<PreferencesProvider>(
        builder: (context, provider, _) {
          final theme = Theme.of(context);
          final colors = theme.colorScheme;
          return ListView(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
            children: [
              const SettingsIntroCard(
                icon: Icons.palette_outlined,
                title: 'Votre application, à votre image',
                description:
                    'Choisissez le thème qui vous convient. Votre sélection est appliquée immédiatement.',
              ),
              const SizedBox(height: 22),
              const SettingsSectionHeading(
                title: 'Apparence',
                icon: Icons.contrast_rounded,
              ),
              SettingsSurface(
                padding: const EdgeInsets.fromLTRB(16, 15, 16, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Thème de l’application',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Sélectionnez un thème ou suivez celui de votre appareil.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 14),
                    SegmentedButton<String>(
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
                          : (selection) {
                              if (selection.isNotEmpty) {
                                _save(
                                  context,
                                  provider.setThemeMode(selection.first),
                                );
                              }
                            },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              const SettingsSectionHeading(
                title: 'Langue',
                icon: Icons.language_rounded,
              ),
              SettingsSurface(
                padding: const EdgeInsets.symmetric(
                  horizontal: 15,
                  vertical: 14,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Icon(
                        Icons.translate_rounded,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Français',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Seule langue actuellement disponible dans LogeFacile.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(Icons.check_circle_rounded, color: colors.primary),
                  ],
                ),
              ),
              if (provider.loading) ...[
                const SizedBox(height: 16),
                const LinearProgressIndicator(),
              ],
              if (provider.error != null) ...[
                const SizedBox(height: 16),
                _SyncError(provider: provider),
              ],
              const SizedBox(height: 16),
              SettingsInfoBanner(
                icon: Icons.devices_outlined,
                message: provider.authenticated
                    ? 'Votre choix d’apparence est conservé sur cet appareil, quel que soit le compte connecté.'
                    : 'Le thème est conservé localement sur cet appareil.',
              ),
            ],
          );
        },
      ),
    );
  }

  static Future<void> _save(
    BuildContext context,
    Future<void> operation,
  ) async {
    try {
      await operation;
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Le choix n’a pas pu être enregistré sur cet appareil. Réessayez.',
          ),
        ),
      );
    }
  }
}

class _SyncError extends StatelessWidget {
  const _SyncError({required this.provider});

  final PreferencesProvider provider;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.errorContainer,
      borderRadius: BorderRadius.circular(12),
      child: ListTile(
        title: Text(
          provider.error!,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onErrorContainer,
          ),
        ),
        trailing: IconButton(
          tooltip: 'Réessayer',
          onPressed: provider.loading || provider.saving
              ? null
              : provider.retrySync,
          icon: const Icon(Icons.refresh),
        ),
      ),
    );
  }
}
