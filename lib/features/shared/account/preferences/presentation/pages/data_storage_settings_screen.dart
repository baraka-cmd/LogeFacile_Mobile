// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/preferences_provider.dart';
import '../widgets/settings_ui.dart';

class DataStorageSettingsScreen extends StatelessWidget {
  const DataStorageSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Données et stockage')),
      body: Consumer<PreferencesProvider>(
        builder: (context, provider, _) {
          final theme = Theme.of(context);
          final colors = theme.colorScheme;
          final isBusy = provider.loading || provider.saving;
          final hasIssue = provider.hasPendingChanges || provider.error != null;
          final status = isBusy
              ? 'Synchronisation en cours'
              : provider.hasPendingChanges
              ? 'Modifications en attente'
              : provider.error != null
              ? 'Synchronisation à réessayer'
              : provider.authenticated
              ? 'Préférences synchronisées'
              : 'Thème conservé sur cet appareil';
          final statusIcon = isBusy
              ? Icons.sync_rounded
              : hasIssue
              ? Icons.cloud_off_outlined
              : provider.authenticated
              ? Icons.cloud_done_outlined
              : Icons.phone_android_outlined;
          final statusColor = hasIssue
              ? colors.error
              : isBusy
              ? colors.primary
              : colors.tertiary;

          return ListView(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
            children: [
              SettingsIntroCard(
                icon: Icons.cloud_sync_outlined,
                title: 'Vos données, bien gérées',
                description:
                    'Suivez la synchronisation de vos préférences et consultez les informations sur le stockage local.',
              ),
              const SizedBox(height: 22),
              const SettingsSectionHeading(
                title: 'Synchronisation',
                icon: Icons.cloud_sync_outlined,
              ),
              SettingsSurface(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: statusColor.withValues(alpha: .12),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: isBusy
                              ? Padding(
                                  padding: const EdgeInsets.all(13),
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: statusColor,
                                  ),
                                )
                              : Icon(statusIcon, color: statusColor, size: 23),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Préférences de votre compte',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                status,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: statusColor,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (provider.authenticated) ...[
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: isBusy ? null : provider.retrySync,
                          icon: const Icon(Icons.sync_rounded),
                          label: const Text('Synchroniser maintenant'),
                        ),
                      ),
                    ] else ...[
                      const SizedBox(height: 12),
                      Text(
                        'Connectez-vous pour synchroniser les préférences liées à votre compte.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                          height: 1.4,
                        ),
                      ),
                    ],
                    if (provider.error != null) ...[
                      const SizedBox(height: 12),
                      SettingsInfoBanner(
                        icon: Icons.error_outline_rounded,
                        message: provider.error!,
                        isWarning: true,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 22),
              const SettingsSectionHeading(
                title: 'Cache de l’application',
                icon: Icons.storage_outlined,
              ),
              SettingsSurface(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: colors.surfaceContainerHigh,
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: Icon(
                            Icons.cleaning_services_outlined,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Text(
                            'Nettoyage du cache',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: colors.surfaceContainerHigh,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            'Indisponible',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colors.onSurfaceVariant,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Le nettoyage global du cache n’est pas encore activé. Il sera proposé lorsque les fichiers temporaires des images et des annonces seront isolés des autres données locales.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const SettingsInfoBanner(
                      icon: Icons.shield_outlined,
                      message:
                          'Les annonces, visites, avis, favoris et préférences de votre compte ne seront jamais supprimés par une opération de nettoyage du cache.',
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
