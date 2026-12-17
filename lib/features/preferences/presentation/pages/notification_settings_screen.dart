import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../auth/presentation/providers/auth_provider.dart';
import '../providers/preferences_provider.dart';

class NotificationSettingsScreen extends StatelessWidget {
  const NotificationSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final isOwner = auth.isOwner || auth.isSeller;
    final isTenant = auth.isTenant || auth.isClient;

    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: Consumer<PreferencesProvider>(
        builder: (context, provider, _) {
          final preferences = provider.preferences;
          final enabled = !provider.saving && !provider.loading;

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'Notifications dans l’application',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text(
                'Ces réglages contrôlent les alertes affichées dans le centre de notifications LogeFacile. '
                'Ils ne modifient pas les autorisations Android ou iOS et ne contrôlent pas les SMS ou e-mails.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              if (!auth.isAuthenticated)
                const Card(
                  child: ListTile(
                    leading: Icon(Icons.lock_outline_rounded),
                    title: Text('Connexion nécessaire'),
                    subtitle: Text(
                      'Connectez-vous à votre compte pour gérer les notifications personnelles.',
                    ),
                  ),
                )
              else
                Card(
                  child: Column(
                    children: [
                      _NotificationSwitch(
                        title: 'Informations et annonces de LogeFacile',
                        subtitle:
                            'Recevoir les annonces générales et informations de la plateforme.',
                        value: preferences.platformAnnouncements,
                        enabled: enabled,
                        onChanged: (value) => _save(
                          context,
                          provider.setNotificationPreference(
                            'platform_announcements',
                            value,
                          ),
                        ),
                      ),
                      if (isOwner) const Divider(height: 1),
                      if (isOwner)
                        _NotificationSwitch(
                          title: 'Nouvelles demandes de visite',
                          subtitle:
                              'Lorsqu’un locataire demande à visiter un logement.',
                          value: preferences.visitRequests,
                          enabled: enabled,
                          onChanged: (value) => _save(
                            context,
                            provider.setNotificationPreference(
                              'visit_requests',
                              value,
                            ),
                          ),
                        ),
                      if (isOwner)
                        _NotificationSwitch(
                          title: 'Mises à jour des visites',
                          subtitle:
                              'Confirmations, propositions de date et annulations.',
                          value: preferences.visitUpdates,
                          enabled: enabled,
                          onChanged: (value) => _save(
                            context,
                            provider.setNotificationPreference(
                              'visit_updates',
                              value,
                            ),
                          ),
                        ),
                      if (isOwner)
                        _NotificationSwitch(
                          title: 'Mises à jour des annonces',
                          subtitle:
                              'Publication, masquage et restauration de vos logements.',
                          value: preferences.listingUpdates,
                          enabled: enabled,
                          onChanged: (value) => _save(
                            context,
                            provider.setNotificationPreference(
                              'listing_updates',
                              value,
                            ),
                          ),
                        ),
                      if (isOwner && isTenant) const Divider(height: 1),
                      if (isTenant)
                        _NotificationSwitch(
                          title: 'Mises à jour de mes visites',
                          subtitle:
                              'Réponses du propriétaire, confirmations et changements.',
                          value: preferences.visitUpdates,
                          enabled: enabled,
                          onChanged: (value) => _save(
                            context,
                            provider.setNotificationPreference(
                              'visit_updates',
                              value,
                            ),
                          ),
                        ),
                      if (isTenant)
                        _NotificationSwitch(
                          title: 'Disponibilité de mes favoris',
                          subtitle:
                              'Lorsqu’un logement favori devient loué ou redevient disponible.',
                          value: preferences.favoriteAvailability,
                          enabled: enabled,
                          onChanged: (value) => _save(
                            context,
                            provider.setNotificationPreference(
                              'favorite_availability',
                              value,
                            ),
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
                const SizedBox(height: 16),
                const LinearProgressIndicator(),
              ],
              if (provider.error != null) ...[
                const SizedBox(height: 12),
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
                    trailing: IconButton(
                      tooltip: 'Réessayer la synchronisation',
                      onPressed: provider.loading || provider.saving
                          ? null
                          : provider.retrySync,
                      icon: const Icon(Icons.refresh),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Text(
                'Les alertes de sécurité et les messages indispensables au fonctionnement du compte ne sont pas désactivables ici.',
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
            'Impossible d’enregistrer ce réglage. Vérifiez la connexion puis réessayez.',
          ),
        ),
      );
    }
  }
}

class _NotificationSwitch extends StatelessWidget {
  const _NotificationSwitch({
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
