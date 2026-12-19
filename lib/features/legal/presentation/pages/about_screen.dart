import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../routes/app_routes.dart';
import '../../../preferences/presentation/widgets/settings_ui.dart';
import '../../data/repositories/app_about_repository_impl.dart';
import '../../domain/entities/app_about.dart';

class AboutScreen extends StatefulWidget {
  const AboutScreen({super.key});

  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen> {
  late Future<AppAbout> _aboutFuture;
  late final Future<PackageInfo> _packageInfoFuture;

  @override
  void initState() {
    super.initState();
    _aboutFuture = AppAboutRepositoryImpl().getAbout();
    _packageInfoFuture = PackageInfo.fromPlatform();
  }

  Future<void> _reload() async {
    final future = AppAboutRepositoryImpl().getAbout();
    setState(() => _aboutFuture = future);
    try {
      await future;
    } catch (_) {
      // FutureBuilder présente l’état d’erreur avec l’action de reprise.
    }
  }

  Future<void> _openExternal(String value) async {
    final uri = Uri.tryParse(value);
    if (uri == null ||
        !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible d’ouvrir ce lien.')),
      );
    }
  }

  IconData _featureIcon(String? name) => switch (name) {
    'search' => Icons.search,
    'home' => Icons.home_outlined,
    'favorite' => Icons.favorite_border,
    'calendar' => Icons.calendar_month_outlined,
    'star' => Icons.star_outline,
    'shield' => Icons.shield_outlined,
    _ => Icons.check_circle_outline,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      backgroundColor: colors.surface,
      appBar: AppBar(title: const Text('À propos de LogeFacile')),
      body: FutureBuilder<AppAbout>(
        future: _aboutFuture,
        builder: (context, snapshot) {
          final about = snapshot.data;
          if (snapshot.connectionState == ConnectionState.waiting &&
              about == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError && about == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_off_outlined, size: 42),
                    const SizedBox(height: 12),
                    const Text(
                      'Les informations de LogeFacile ne peuvent pas être chargées.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _reload,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Réessayer'),
                    ),
                  ],
                ),
              ),
            );
          }

          final data = about ?? const AppAbout();
          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                if (data.isStale)
                  MaterialBanner(
                    content: Text(
                      data.cachedAt == null
                          ? 'Hors ligne : affichage des dernières informations enregistrées.'
                          : 'Hors ligne : informations synchronisées le ${data.cachedAt!.toLocal().toString().split('.').first}.',
                    ),
                    leading: const Icon(Icons.cloud_off_outlined),
                    actions: [
                      TextButton(
                        onPressed: _reload,
                        child: const Text('Réessayer'),
                      ),
                    ],
                  ),
                SettingsSurface(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
                  child: Column(
                    children: [
                      Container(
                        width: 76,
                        height: 76,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [colors.primaryContainer, colors.surface],
                          ),
                          borderRadius: BorderRadius.circular(23),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(23),
                          child:
                              data.logoUrl != null &&
                                  data.logoUrl!.startsWith('https://')
                              ? Image.network(
                                  data.logoUrl!,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => Icon(
                                    Icons.home_work_outlined,
                                    size: 38,
                                    color: colors.onPrimaryContainer,
                                  ),
                                )
                              : Icon(
                                  Icons.home_work_outlined,
                                  size: 38,
                                  color: colors.onPrimaryContainer,
                                ),
                        ),
                      ),
                      const SizedBox(height: 13),
                      Text(
                        data.name,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        data.description,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 12),
                      FutureBuilder<PackageInfo>(
                        future: _packageInfoFuture,
                        builder: (context, info) {
                          if (!info.hasData) return const SizedBox.shrink();
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: colors.surfaceContainerHigh,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              'Version ${info.data!.version} (${info.data!.buildNumber})',
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                _sectionCard(
                  context,
                  title: 'Notre mission',
                  icon: Icons.flag_outlined,
                  child: Text(
                    data.mission.isNotEmpty
                        ? data.mission
                        : 'Faciliter la recherche de logements et la mise en relation entre locataires et propriétaires.',
                    style: theme.textTheme.bodyMedium?.copyWith(height: 1.6),
                  ),
                ),
                const SizedBox(height: 16),
                _sectionCard(
                  context,
                  title: 'Comment ça marche ?',
                  icon: Icons.route_outlined,
                  child: const Column(
                    children: [
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(Icons.search),
                        title: Text('1. Découvrez les logements'),
                        subtitle: Text(
                          'Consultez les annonces, les photos, les quartiers et les loyers.',
                        ),
                      ),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(Icons.phone_outlined),
                        title: Text('2. Contactez les propriétaires'),
                        subtitle: Text(
                          'Demandez des informations complémentaires sur un logement.',
                        ),
                      ),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(Icons.calendar_month_outlined),
                        title: Text('3. Organisez une visite'),
                        subtitle: Text(
                          'Convenez d’un rendez-vous avec le propriétaire.',
                        ),
                      ),
                    ],
                  ),
                ),
                if (data.features.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  _sectionCard(
                    context,
                    title: 'Comment fonctionne LogeFacile ?',
                    icon: Icons.auto_awesome_outlined,
                    child: Column(
                      children: data.features.map((feature) {
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            _featureIcon(feature.icon),
                            color: colors.primary,
                          ),
                          title: Text(feature.title),
                          subtitle: Text(feature.description),
                        );
                      }).toList(),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                _sectionCard(
                  context,
                  title: 'Nos engagements',
                  icon: Icons.verified_user_outlined,
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('• Faciliter l’accès aux annonces immobilières.'),
                      SizedBox(height: 8),
                      Text('• Encourager des informations transparentes.'),
                      SizedBox(height: 8),
                      Text('• Simplifier la mise en relation.'),
                      SizedBox(height: 8),
                      Text('• Favoriser une utilisation responsable.'),
                      SizedBox(height: 8),
                      Text('• Améliorer continuellement le service.'),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _sectionCard(
                  context,
                  title: 'Informations légales',
                  icon: Icons.gavel_outlined,
                  child: Column(
                    children: [
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.description_outlined),
                        title: const Text('Conditions d’utilisation'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.of(
                          context,
                        ).pushNamed(AppRoutes.termsConditions),
                      ),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.privacy_tip_outlined),
                        title: const Text('Politique de confidentialité'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.of(
                          context,
                        ).pushNamed(AppRoutes.privacyPolicy),
                      ),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.policy_outlined),
                        title: const Text('Autres documents et politiques'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.of(
                          context,
                        ).pushNamed(AppRoutes.legalDocuments),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _sectionCard(
                  context,
                  title: 'Besoin d’aide ?',
                  icon: Icons.support_agent_rounded,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Consultez les réponses aux questions fréquentes ou envoyez une demande à notre équipe.',
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: () =>
                            Navigator.of(context).pushNamed(AppRoutes.support),
                        icon: const Icon(Icons.support_agent),
                        label: const Text('Aide & Support'),
                      ),
                    ],
                  ),
                ),
                if (data.contactEmail != null ||
                    data.contactPhone != null ||
                    data.contactAddress != null ||
                    data.website != null ||
                    data.socialLinks.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  _sectionCard(
                    context,
                    title: 'Coordonnées officielles',
                    icon: Icons.contact_mail_outlined,
                    child: Column(
                      children: [
                        if (data.contactEmail != null)
                          _contactTile(
                            context,
                            Icons.email_outlined,
                            data.contactEmail!,
                            'mailto:${data.contactEmail!}',
                          ),
                        if (data.contactPhone != null)
                          _contactTile(
                            context,
                            Icons.phone_outlined,
                            data.contactPhone!,
                            'tel:${data.contactPhone!}',
                          ),
                        if (data.contactAddress != null)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.location_on_outlined),
                            title: Text(data.contactAddress!),
                          ),
                        if (data.website != null)
                          _contactTile(
                            context,
                            Icons.language,
                            data.website!,
                            data.website!,
                          ),
                        ...data.socialLinks.entries.map((entry) {
                          final target = entry.value.startsWith('http')
                              ? entry.value
                              : 'https://${entry.value}';
                          return _contactTile(
                            context,
                            Icons.link,
                            entry.key,
                            target,
                          );
                        }),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                FutureBuilder<PackageInfo>(
                  future: _packageInfoFuture,
                  builder: (context, info) {
                    final build = info.hasData
                        ? '\nBuild ${info.data!.buildNumber}'
                        : '';
                    return Text(
                      '© ${DateTime.now().year} LogeFacile. Tous droits réservés.$build',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _sectionCard(
    BuildContext context, {
    required String title,
    required Widget child,
    required IconData icon,
  }) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return SettingsSurface(
      padding: const EdgeInsets.all(17),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, size: 18, color: colors.onPrimaryContainer),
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
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _contactTile(
    BuildContext context,
    IconData icon,
    String label,
    String target,
  ) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
      title: Text(label),
      trailing: const Icon(Icons.open_in_new, size: 18),
      onTap: () => _openExternal(target),
    );
  }
}
