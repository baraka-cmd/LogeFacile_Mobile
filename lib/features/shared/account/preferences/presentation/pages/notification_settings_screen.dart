// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../auth/presentation/providers/auth_provider.dart';
import '../providers/preferences_provider.dart';
import '../widgets/settings_ui.dart';
import '../../../../../../shared/widgets/navigation/logefacile_drawer.dart';
import '../../../../../../shared/widgets/navigation/logefacile_bottom_navigation.dart';

class NotificationSettingsScreen extends StatelessWidget {
  const NotificationSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final isOwner = auth.isOwner || auth.isSeller;
    final isTenant = auth.isTenant || auth.isClient;
    final hasHousingRole = isOwner || isTenant;

    return Scaffold(
      drawer: hasHousingRole ? const LogeFacileDrawer() : null,
      bottomNavigationBar: hasHousingRole
          ? const LogeFacileBottomNavigation()
          : null,
      appBar: AppBar(title: const Text('Notifications')),
      body: Consumer<PreferencesProvider>(
        builder: (context, provider, _) {
          final preferences = provider.preferences;
          final enabled = !provider.saving && !provider.loading;

          return ListView(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
            children: [
              const SettingsIntroCard(
                icon: Icons.notifications_active_outlined,
                title: 'Restez informé',
                description:
                    'Choisissez les alertes LogeFacile que vous souhaitez recevoir.',
              ),
              const SizedBox(height: 14),
              const SettingsInfoBanner(
                icon: Icons.info_outline_rounded,
                message:
                    'Ces réglages concernent uniquement le centre de notifications LogeFacile. Ils ne changent pas les autorisations du téléphone et ne contrôlent pas les SMS ou e-mails.',
              ),
              if (!auth.isAuthenticated) ...[
                const SizedBox(height: 18),
                const SettingsInfoBanner(
                  icon: Icons.lock_outline_rounded,
                  message:
                      'Connectez-vous à votre compte pour gérer vos notifications personnelles.',
                ),
              ] else ...[
                const SizedBox(height: 22),
                const SettingsSectionHeading(
                  title: 'Informations générales',
                  icon: Icons.campaign_outlined,
                ),
                SettingsSurface(
                  padding: EdgeInsets.zero,
                  child: _NotificationSwitch(
                    icon: Icons.campaign_outlined,
                    title: 'Actualités LogeFacile',
                    subtitle:
                        'Annonces générales et informations de la plateforme.',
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
                ),
                if (isOwner) ...[
                  const SizedBox(height: 20),
                  const SettingsSectionHeading(
                    title: 'Mes logements',
                    icon: Icons.home_work_outlined,
                  ),
                  SettingsSurface(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        _NotificationSwitch(
                          icon: Icons.event_available_outlined,
                          title: 'Demandes de visite',
                          subtitle:
                              'Quand un locataire demande à visiter un logement.',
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
                        _NotificationDivider(),
                        _NotificationSwitch(
                          icon: Icons.edit_note_rounded,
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
                      ],
                    ),
                  ),
                ],
                if (hasHousingRole) ...[
                  const SizedBox(height: 20),
                  const SettingsSectionHeading(
                    title: 'Visites',
                    icon: Icons.calendar_month_outlined,
                  ),
                  SettingsSurface(
                    padding: EdgeInsets.zero,
                    child: _NotificationSwitch(
                      icon: Icons.event_note_outlined,
                      title: 'Mises à jour des visites',
                      subtitle:
                          'Confirmations, réponses, changements de date et annulations.',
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
                  ),
                  const SizedBox(height: 20),
                  const SettingsSectionHeading(
                    title: 'Messagerie',
                    icon: Icons.forum_outlined,
                  ),
                  SettingsSurface(
                    padding: EdgeInsets.zero,
                    child: _NotificationSwitch(
                      icon: Icons.mark_chat_unread_outlined,
                      title: 'Nouveaux messages',
                      subtitle:
                          'Quand un propriétaire ou un locataire vous écrit.',
                      value: preferences.messages,
                      enabled: enabled,
                      onChanged: (value) => _save(
                        context,
                        provider.setNotificationPreference('messages', value),
                      ),
                    ),
                  ),
                ],
                if (isTenant) ...[
                  const SizedBox(height: 20),
                  const SettingsSectionHeading(
                    title: 'Mes favoris',
                    icon: Icons.favorite_border_rounded,
                  ),
                  SettingsSurface(
                    padding: EdgeInsets.zero,
                    child: _NotificationSwitch(
                      icon: Icons.home_work_outlined,
                      title: 'Disponibilité des logements',
                      subtitle:
                          'Quand un favori est loué ou redevient disponible.',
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
                  ),
                ],
                if (!hasHousingRole) ...[
                  const SizedBox(height: 14),
                  const SettingsInfoBanner(
                    icon: Icons.info_outline_rounded,
                    message:
                        'Aucune préférence de notification métier n’est disponible pour ce rôle.',
                  ),
                ],
              ],
              if (provider.loading || provider.saving) ...[
                const SizedBox(height: 18),
                const LinearProgressIndicator(),
              ],
              if (provider.error != null) ...[
                const SizedBox(height: 14),
                _NotificationError(provider: provider),
              ],
              const SizedBox(height: 18),
              const SettingsInfoBanner(
                icon: Icons.security_outlined,
                message:
                    'Les alertes de sécurité et les messages indispensables au fonctionnement du compte restent toujours actifs.',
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
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.enabled,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final bool enabled;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: colors.primaryContainer,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, size: 20, color: colors.onPrimaryContainer),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Switch(
            value: value,
            onChanged: enabled ? onChanged : null,
            activeTrackColor: colors.primary,
          ),
        ],
      ),
    );
  }
}

class _NotificationDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Divider(
    height: 1,
    indent: 66,
    endIndent: 14,
    color: Theme.of(context).colorScheme.outlineVariant,
  );
}

class _NotificationError extends StatelessWidget {
  const _NotificationError({required this.provider});

  final PreferencesProvider provider;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
      decoration: BoxDecoration(
        color: colors.errorContainer,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        children: [
          Icon(Icons.cloud_off_outlined, color: colors.onErrorContainer),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              provider.error!,
              style: TextStyle(color: colors.onErrorContainer),
            ),
          ),
          IconButton(
            tooltip: 'Réessayer la synchronisation',
            onPressed: provider.loading || provider.saving
                ? null
                : provider.retrySync,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
    );
  }
}
