// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../../shared/widgets/navigation/logefacile_app_bar.dart';
import '../../../../shared/widgets/navigation/logefacile_drawer.dart';
import '../../../../shared/widgets/navigation/logefacile_bottom_navigation.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../../../../routes/app_routes.dart';
import 'appearance_settings_screen.dart';
import 'data_storage_settings_screen.dart';
import 'notification_settings_screen.dart';

class PreferencesScreen extends StatelessWidget {
  const PreferencesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final auth = context.watch<AuthProvider>();
    final showGlobalNavigation = auth.isOwner || auth.isTenant;

    return Scaffold(
      drawer: showGlobalNavigation ? const LogeFacileDrawer() : null,
      bottomNavigationBar: showGlobalNavigation ? const LogeFacileBottomNavigation() : null,
      appBar: showGlobalNavigation
          ? const LogeFacileAppBar(title: 'Paramètres')
          : AppBar(title: const Text('Paramètres')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Personnalisez votre expérience LogeFacile.',
            style: theme.textTheme.bodyLarge,
          ),
          const SizedBox(height: 20),
          _SettingsGroup(
            title: 'Préférences générales',
            children: [
              _SettingsTile(
                icon: Icons.palette_outlined,
                title: 'Apparence et langue',
                subtitle: 'Thème de l’application et langue disponible',
                onTap: () => _open(context, const AppearanceSettingsScreen()),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _SettingsGroup(
            title: 'Notifications',
            children: [
              _SettingsTile(
                icon: Icons.notifications_none_rounded,
                title: 'Préférences de notifications',
                subtitle: 'Visites, annonces et disponibilité des favoris',
                onTap: () => _open(context, const NotificationSettingsScreen()),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _SettingsGroup(
            title: 'Confidentialité',
            children: [
              _SettingsTile(
                icon: Icons.privacy_tip_outlined,
                title: 'Politique de confidentialité',
                subtitle: 'Comprendre le traitement de vos données',
                onTap: () => Navigator.pushNamed(
                  context,
                  AppRoutes.privacyPolicy,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _SettingsGroup(
            title: 'Accessibilité',
            children: [
              _SettingsTile(
                icon: Icons.accessibility_new_rounded,
                title: 'Confort de lecture',
                subtitle: 'LogeFacile respecte les réglages d’accessibilité du téléphone',
                onTap: () => _showAccessibilityInfo(context),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _SettingsGroup(
            title: 'Sécurité du compte',
            children: [
              _SettingsTile(
                icon: Icons.lock_outline_rounded,
                title: 'Modifier le mot de passe',
                subtitle: 'Mettre à jour le mot de passe de votre compte',
                onTap: () => Navigator.pushNamed(
                  context,
                  AppRoutes.changePassword,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _SettingsGroup(
            title: 'Données et stockage',
            children: [
              _SettingsTile(
                icon: Icons.storage_outlined,
                title: 'Synchronisation et cache',
                subtitle: 'État des préférences et informations sur les données locales',
                onTap: () => _open(context, const DataStorageSettingsScreen()),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _SettingsGroup(
            title: 'Aide et informations',
            children: [
              _SettingsTile(
                icon: Icons.help_outline_rounded,
                title: 'Centre d’aide et FAQ',
                subtitle: 'Consulter les réponses aux questions fréquentes',
                onTap: () => Navigator.pushNamed(context, AppRoutes.faq),
              ),
              const Divider(height: 1, indent: 56),
              _SettingsTile(
                icon: Icons.support_agent_rounded,
                title: 'Contacter le support',
                subtitle: 'Obtenir de l’aide ou signaler un problème',
                onTap: () => Navigator.pushNamed(context, AppRoutes.support),
              ),
              const Divider(height: 1, indent: 56),
              _SettingsTile(
                icon: Icons.info_outline_rounded,
                title: 'À propos de LogeFacile',
                subtitle: 'Informations sur l’application',
                onTap: () => Navigator.pushNamed(context, AppRoutes.about),
              ),
            ],
          ),
          const SizedBox(height: 20),
          FutureBuilder<PackageInfo>(
            future: PackageInfo.fromPlatform(),
            builder: (context, snapshot) {
              final version = snapshot.data?.version;
              return Center(
                child: Text(
                  version == null
                      ? 'LogeFacile'
                      : 'LogeFacile · Version $version',
                  style: theme.textTheme.bodySmall,
                ),
              );
            },
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  static void _open(BuildContext context, Widget page) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => page),
    );
  }

  static void _showAccessibilityInfo(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Accessibilité'),
        content: const Text(
          'LogeFacile s’appuie sur les réglages d’accessibilité de votre téléphone, '
          'notamment la taille du texte, le contraste et les préférences de réduction '
          'des animations. Aucune option personnalisée non prise en charge n’est '
          'proposée ici.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Compris'),
          ),
        ],
      ),
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        Card(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: Column(children: children),
        ),
      ],
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    );
  }
}
