// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../../../core/constants/app_colors.dart';
import '../../../../auth/presentation/providers/auth_provider.dart';
import '../../../../../../shared/widgets/navigation/logefacile_app_bar.dart';
import '../../../../../../shared/widgets/navigation/logefacile_drawer.dart';
import '../../../../../../shared/widgets/navigation/logefacile_bottom_navigation.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../../../../../../routes/app_routes.dart';
import 'appearance_settings_screen.dart';
import 'data_storage_settings_screen.dart';
import 'notification_settings_screen.dart';
import 'account_security_screen.dart';

class PreferencesScreen extends StatelessWidget {
  const PreferencesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final auth = context.watch<AuthProvider>();
    final showGlobalNavigation = auth.isOwner || auth.isTenant;

    return Scaffold(
      backgroundColor: theme.colorScheme.surfaceContainerLowest,
      drawer: showGlobalNavigation ? const LogeFacileDrawer() : null,
      bottomNavigationBar: showGlobalNavigation
          ? const LogeFacileBottomNavigation()
          : null,
      appBar: showGlobalNavigation
          ? const LogeFacileAppBar(title: 'Paramètres')
          : AppBar(title: const Text('Paramètres')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: [
          const _PreferencesHero(),
          const SizedBox(height: 28),
          _SettingsGroup(
            title: 'Préférences générales',
            icon: Icons.tune_rounded,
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
            icon: Icons.notifications_none_rounded,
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
            icon: Icons.shield_outlined,
            children: [
              _SettingsTile(
                icon: Icons.privacy_tip_outlined,
                title: 'Politique de confidentialité',
                subtitle: 'Comprendre le traitement de vos données',
                onTap: () =>
                    Navigator.pushNamed(context, AppRoutes.privacyPolicy),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _SettingsGroup(
            title: 'Accessibilité',
            icon: Icons.accessibility_new_rounded,
            children: [
              _SettingsTile(
                icon: Icons.accessibility_new_rounded,
                title: 'Confort de lecture',
                subtitle:
                    'LogeFacile respecte les réglages d’accessibilité du téléphone',
                onTap: () => _showAccessibilityInfo(context),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _SettingsGroup(
            title: 'Sécurité du compte',
            icon: Icons.lock_outline_rounded,
            children: [
              _SettingsTile(
                icon: Icons.fingerprint,
                title: 'Méthodes de connexion',
                subtitle: 'Biométrie et association d’un compte Google',
                onTap: () => _open(context, const AccountSecurityScreen()),
              ),
              const Divider(height: 1, indent: 56),
              _SettingsTile(
                icon: Icons.lock_outline_rounded,
                title: 'Modifier le mot de passe',
                subtitle: 'Mettre à jour le mot de passe de votre compte',
                onTap: () =>
                    Navigator.pushNamed(context, AppRoutes.changePassword),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _SettingsGroup(
            title: 'Données et stockage',
            icon: Icons.storage_outlined,
            children: [
              _SettingsTile(
                icon: Icons.storage_outlined,
                title: 'Synchronisation et cache',
                subtitle:
                    'État des préférences et informations sur les données locales',
                onTap: () => _open(context, const DataStorageSettingsScreen()),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _SettingsGroup(
            title: 'Aide et informations',
            icon: Icons.help_outline_rounded,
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
              return Column(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: theme.colorScheme.outlineVariant,
                      ),
                    ),
                    child: const Icon(
                      Icons.home_work_outlined,
                      color: AppColors.accentPressed,
                      size: 21,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'LogeFacile',
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    version == null
                        ? 'Votre logement, en toute simplicité'
                        : 'Version $version',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  static void _open(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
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

class _PreferencesHero extends StatelessWidget {
  const _PreferencesHero();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.accentSoft, theme.colorScheme.surface],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.accent.withValues(alpha: .28)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface.withValues(alpha: .8),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'VOTRE ESPACE',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: AppColors.accentPressed,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'À votre façon.',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Personnalisez votre expérience LogeFacile et gérez vos préférences en toute simplicité.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: theme.colorScheme.surface.withValues(alpha: .85),
              borderRadius: BorderRadius.circular(18),
              boxShadow: AppColors.softShadow,
            ),
            child: const Icon(
              Icons.settings_suggest_rounded,
              color: AppColors.accentPressed,
              size: 28,
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({
    required this.title,
    required this.icon,
    required this.children,
  });

  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 10),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.accentSoft,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, color: AppColors.accentPressed, size: 19),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: theme.colorScheme.outlineVariant),
            boxShadow: AppColors.softShadow,
          ),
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
    final theme = Theme.of(context);
    return Material(
      color: Colors.transparent,
      child: ListTile(
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: AppColors.accentSoft,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: AppColors.accentPressed, size: 21),
        ),
        title: Text(
          title,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Text(
            subtitle,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.35,
            ),
          ),
        ),
        trailing: Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest,
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.arrow_forward_ios_rounded,
            size: 13,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        minVerticalPadding: 12,
      ),
    );
  }
}
