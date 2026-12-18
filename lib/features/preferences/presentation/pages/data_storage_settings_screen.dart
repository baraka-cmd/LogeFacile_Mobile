// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/preferences_provider.dart';

class DataStorageSettingsScreen extends StatelessWidget {
  const DataStorageSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Données et stockage')),
      body: Consumer<PreferencesProvider>(
        builder: (context, provider, _) {
          final theme = Theme.of(context);
          final status = provider.loading || provider.saving
              ? 'Synchronisation en cours'
              : provider.hasPendingChanges
              ? 'Modifications en attente'
              : provider.error != null
              ? 'Synchronisation à réessayer'
              : provider.authenticated
              ? 'Préférences synchronisées'
              : 'Thème conservé sur cet appareil';

          final statusIcon = provider.loading || provider.saving
              ? Icons.sync_rounded
              : provider.hasPendingChanges || provider.error != null
              ? Icons.cloud_off_outlined
              : Icons.cloud_done_outlined;

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'Synchronisation',
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Card(
                child: ListTile(
                  leading: Icon(statusIcon),
                  title: const Text('Préférences de votre compte'),
                  subtitle: Text(status),
                  trailing: provider.loading || provider.saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : null,
                ),
              ),
              if (provider.error != null) ...[
                const SizedBox(height: 8),
                Text(
                  provider.error!,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ],
              if (provider.authenticated) ...[
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: provider.loading || provider.saving
                      ? null
                      : provider.retrySync,
                  icon: const Icon(Icons.sync_rounded),
                  label: const Text('Synchroniser maintenant'),
                ),
              ],
              const SizedBox(height: 24),
              Text(
                'Cache de l’application',
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.storage_outlined),
                          SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Nettoyage du cache',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Le nettoyage global du cache n’est pas encore activé. '
                        'Il sera proposé lorsque les fichiers temporaires des images et des annonces '
                        'seront isolés des autres données locales.',
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Les annonces, visites, avis, favoris et préférences de votre compte ne doivent jamais être supprimés par une opération de nettoyage du cache.',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
