// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/preferences_provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../../shared/widgets/navigation/logefacile_drawer.dart';
import '../../../../shared/widgets/navigation/logefacile_bottom_navigation.dart';

class AppearanceSettingsScreen extends StatelessWidget {
  const AppearanceSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final showGlobalNavigation = auth.isOwner || auth.isTenant;
    return Scaffold(
      drawer: showGlobalNavigation ? const LogeFacileDrawer() : null,
      bottomNavigationBar: showGlobalNavigation ? const LogeFacileBottomNavigation() : null,
      appBar: AppBar(title: const Text('Apparence et langue')),
      body: Consumer<PreferencesProvider>(
        builder: (context, provider, _) {
          final theme = Theme.of(context);
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text('Apparence', style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.palette_outlined),
                  title: const Text('Thème'),
                  subtitle: const Text(
                    'Le changement est appliqué immédiatement à toute l’application.',
                  ),
                  trailing: DropdownButton<String>(
                    value: provider.preferences.themeMode,
                    onChanged: provider.saving || provider.loading
                        ? null
                        : (value) {
                            if (value != null) {
                              _save(context, provider.setThemeMode(value));
                            }
                          },
                    items: const [
                      DropdownMenuItem(value: 'system', child: Text('Système')),
                      DropdownMenuItem(value: 'light', child: Text('Clair')),
                      DropdownMenuItem(value: 'dark', child: Text('Sombre')),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text('Langue', style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              const Card(
                child: ListTile(
                  leading: Icon(Icons.language_rounded),
                  title: Text('Français'),
                  subtitle: Text(
                    'Seule langue actuellement disponible dans LogeFacile.',
                  ),
                  trailing: Icon(Icons.check_circle_outline_rounded),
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
              const SizedBox(height: 12),
              Text(
                provider.authenticated
                    ? 'Votre choix d’apparence est conservé sur cet appareil, quel que soit le compte connecté.'
                    : 'Le thème est conservé localement sur cet appareil.',
                style: theme.textTheme.bodySmall,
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
          content: Text('Le choix n’a pas pu être enregistré sur cet appareil. Réessayez.'),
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
          style: TextStyle(color: Theme.of(context).colorScheme.onErrorContainer),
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
