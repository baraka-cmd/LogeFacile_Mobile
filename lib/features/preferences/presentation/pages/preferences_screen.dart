import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

import '../../../../core/theme/app_spacing.dart';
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
          final auth = context.watch<AuthProvider>();
          final isOwner = auth.isOwner || auth.isSeller;
          final isTenant = auth.isTenant || auth.isClient;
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
                    if (isOwner)
                      _NotificationSetting(
                        title: 'Nouvelles demandes de visite',
                        subtitle: 'Être averti lorsqu’un locataire demande une visite de l’un de vos logements.',
                        value: preferences.visitRequests,
                        enabled: !provider.saving && !provider.loading,
                        onChanged: (value) => _save(
                          context,
                          provider.setNotificationPreference('visit_requests', value),
                        ),
                      ),
                    if (isOwner)
                      _NotificationSetting(
                        title: 'Mises à jour des visites',
                        subtitle: 'Être averti des changements concernant les rendez-vous.',
                        value: preferences.visitUpdates,
                        enabled: !provider.saving && !provider.loading,
                        onChanged: (value) => _save(
                          context,
                          provider.setNotificationPreference('visit_updates', value),
                        ),
                      ),
                    if (isOwner)
                      _NotificationSetting(
                        title: 'Mises à jour de mes annonces',
                        subtitle: 'Publication et changements de statut de vos logements.',
                        value: preferences.listingUpdates,
                        enabled: !provider.saving && !provider.loading,
                        onChanged: (value) => _save(
                          context,
                          provider.setNotificationPreference('listing_updates', value),
                        ),
                      ),
                    if (isOwner && isTenant) const Divider(height: 1),
                    if (isTenant)
                      _NotificationSetting(
                        title: 'Mises à jour de mes visites',
                        subtitle: 'Réponses, confirmations, propositions et annulations de rendez-vous.',
                        value: preferences.visitUpdates,
                        enabled: !provider.saving && !provider.loading,
                        onChanged: (value) => _save(
                          context,
                          provider.setNotificationPreference('visit_updates', value),
                        ),
                      ),
                    if (isTenant)
                      _NotificationSetting(
                        title: 'Disponibilité de mes favoris',
                        subtitle: 'Lorsqu’un logement favori devient loué ou redevient disponible.',
                        value: preferences.favoriteAvailability,
                        enabled: !provider.saving && !provider.loading,
                        onChanged: (value) => _save(
                          context,
                          provider.setNotificationPreference('favorite_availability', value),
                        ),
                      ),
                    if (!isOwner && !isTenant)
                      const Padding(
                        padding: EdgeInsets.all(16),
                        child: Text(
                          'Aucune préférence de notification métier n’est disponible pour ce rôle.',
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
                'Les alertes de sécurité et les informations nécessaires au '
                'suivi de votre compte restent activées.',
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
