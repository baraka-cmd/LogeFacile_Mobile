import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../providers/preferences_provider.dart';

class PreferencesScreen extends StatelessWidget {
  const PreferencesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Préférences')),
      body: Consumer<PreferencesProvider>(
        builder: (context, provider, _) {
          final preferences = provider.preferences;
          final user = context.watch<AuthProvider>().user;
          final isOwner = user?.isOwner == true;
          final isTenant = user?.isTenant == true;
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              Text('Apparence', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: AppSpacing.sm),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.palette_outlined),
                  title: const Text('Thème'),
                  subtitle: const Text('Choisissez l’apparence de LogeFacile'),
                  trailing: DropdownButton<String>(
                    value: preferences.themeMode,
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
              const SizedBox(height: AppSpacing.lg),
              Text('Langue', style: Theme.of(context).textTheme.titleMedium),
              const Card(
                child: ListTile(
                  leading: Icon(Icons.language),
                  title: Text('Français'),
                  subtitle: Text(
                    'Seule langue actuellement disponible dans l’application.',
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Notifications dans l’application',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.sm),
              Card(
                child: Column(
                  children: [
                    _NotificationSetting(
                      title: 'Toutes les notifications',
                      subtitle:
                          'Activer ou suspendre les notifications non essentielles dans l’application.',
                      value: preferences.allNotifications,
                      enabled: !provider.saving && !provider.loading,
                      onChanged: (value) => _save(
                        context,
                        provider.setNotificationPreference('all_notifications', value),
                      ),
                    ),
                    const Divider(height: 1),
                    _NotificationSetting(
                      title: 'Demandes et rendez-vous de visite',
                      subtitle:
                          'Demandes reçues, confirmations, changements et rappels.',
                      value: preferences.visitUpdates,
                      enabled: !provider.saving && !provider.loading,
                      onChanged: (value) => _save(
                        context,
                        provider.setNotificationPreference('visit_updates', value),
                      ),
                    ),
                    const Divider(height: 1),
                    if (isOwner) ...[
                      _NotificationSetting(
                        title: 'Mises à jour de mes annonces',
                        subtitle:
                            'Confirmations et décisions de modération de vos logements.',
                        value: preferences.listingUpdates,
                        enabled: !provider.saving && !provider.loading,
                        onChanged: (value) => _save(
                          context,
                          provider.setNotificationPreference(
                            'listing_updates',
                            value,
                          ),
                        ),
                      ),
                      const Divider(height: 1),
                    ],
                    _NotificationSetting(
                      title: 'Avis et réponses',
                      subtitle:
                          'Avis reçus sur vos logements et réponses à vos avis.',
                      value: preferences.reviewUpdates,
                      enabled: !provider.saving && !provider.loading,
                      onChanged: (value) => _save(
                        context,
                        provider.setNotificationPreference('review_updates', value),
                      ),
                    ),
                    const Divider(height: 1),
                    if (isTenant) ...[
                      _NotificationSetting(
                        title: 'Disponibilité de mes favoris',
                        subtitle:
                            'Lorsqu’un logement favori est loué ou redevient libre.',
                        value: preferences.favoriteAvailability,
                        enabled: !provider.saving && !provider.loading,
                        onChanged: (value) => _save(
                          context,
                          provider.setNotificationPreference(
                            'favorite_availability',
                            value,
                          ),
                        ),
                      ),
                      const Divider(height: 1),
                    ],
                    _NotificationSetting(
                      title: 'Informations de LogeFacile',
                      subtitle:
                          'Communications générales envoyées par la plateforme.',
                      value: preferences.platformAnnouncements,
                      enabled: !provider.saving && !provider.loading,
                      onChanged: (value) => _save(
                        context,
                        provider.setNotificationPreference(
                          'platform_announcements',
                          value,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (provider.loading) ...[
                const SizedBox(height: AppSpacing.md),
                const LinearProgressIndicator(),
              ],
              if (provider.error != null) ...[
                const SizedBox(height: AppSpacing.md),
                Material(
                  color: Theme.of(context).colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(12),
                  child: ListTile(
                    title: Text(
                      provider.error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onErrorContainer,
                      ),
                    ),
                    trailing: provider.authenticated
                        ? IconButton(
                            tooltip: 'Réessayer la synchronisation',
                            onPressed: provider.loading || provider.saving
                                ? null
                                : provider.retrySync,
                            icon: const Icon(Icons.refresh),
                          )
                        : null,
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.sm),
              Text(
                'La désactivation globale suspend les notifications non essentielles, '
                'mais les préférences par catégorie restent enregistrées. '
                'Les alertes de sécurité et les informations nécessaires au '
                'suivi de votre compte restent activées. Les autorisations '
                'Android/iOS se gèrent séparément dans les paramètres du téléphone.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                provider.authenticated
                    ? 'Vos préférences sont synchronisées avec votre compte.'
                    : 'Le thème est enregistré sur cet appareil. Connectez-vous '
                          'pour synchroniser vos préférences de compte.',
                style: Theme.of(context).textTheme.bodySmall,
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
            'Impossible d’enregistrer ou de synchroniser ce choix.',
          ),
        ),
      );
    }
  }
}

class _NotificationSetting extends StatelessWidget {
  const _NotificationSetting({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.enabled,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final bool enabled;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      title: Text(title),
      subtitle: Text(subtitle),
      value: value,
      onChanged: enabled ? onChanged : null,
    );
  }
}
