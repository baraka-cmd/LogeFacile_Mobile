import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../routes/app_routes.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../navigation/admin_navigation_resolver.dart';
import 'admin_app_bar.dart';
import 'admin_bottom_nav_bar.dart';
import 'admin_drawer.dart';
import 'admin_sidebar.dart';

/// Scaffold commun de l'administration avec navigation adaptative.
/// Téléphone : Drawer + barre inférieure.
/// Tablette : Sidebar compacte.
/// Ordinateur : Sidebar développée.
class AdminScaffold extends StatelessWidget {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  final String title;
  final String? subtitle;
  final String currentRoute;
  final Widget child;
  final String adminName;
  final String adminEmail;
  final String? adminAvatar;
  final int notificationCount;
  final ValueChanged<String>? onNavigate;
  final VoidCallback? onNotificationsTap;
  final VoidCallback? onLogout;
  final List<Widget>? appBarActions;
  final FloatingActionButton? floatingActionButton;

  AdminScaffold({
    super.key,
    required this.title,
    this.subtitle,
    required this.currentRoute,
    required this.child,
    this.adminName = 'Administration',
    this.adminEmail = 'admin@logefacile.cd',
    this.adminAvatar,
    this.notificationCount = 0,
    this.onNavigate,
    this.onNotificationsTap,
    this.onLogout,
    this.appBarActions,
    this.floatingActionButton,
  });

  void _openDrawer() => _scaffoldKey.currentState?.openDrawer();

  void _navigate(BuildContext context, String route) {
    if (route.isEmpty) {
      _openDrawer();
      return;
    }
    if (onNavigate != null) {
      onNavigate!.call(route);
    } else {
      Navigator.of(context).pushReplacementNamed(route);
    }
  }

  void _confirmLogout(BuildContext context) {
    showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Déconnexion'),
        content: const Text('Voulez-vous vraiment quitter votre session administrative ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Déconnexion'),
          ),
        ],
      ),
    ).then((confirmed) async {
      if (confirmed != true || !context.mounted) return;
      await context.read<AuthProvider>().logout();
      if (!context.mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil(
        AppRoutes.login,
        (route) => false,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    final effectiveName = user?.fullName ?? adminName;
    final effectiveEmail = user?.email ?? adminEmail;
    final effectiveAvatar = user?.avatar ?? adminAvatar;
    final logout = onLogout ?? () => _confirmLogout(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final isPhone = width < 600;
        final isCompactSidebar = width < 1024;

        return Scaffold(
          key: _scaffoldKey,
          backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
          appBar: PreferredSize(
            preferredSize: Size.fromHeight(
              MediaQuery.paddingOf(context).top + AdminAppBar.toolbarHeight,
            ),
            child: SafeArea(
              bottom: false,
              child: AdminAppBar(
                title: title,
                subtitle: subtitle,
                notificationCount: notificationCount,
                adminName: effectiveName,
                adminAvatar: effectiveAvatar,
                showMenuButton: isPhone,
                showNotificationsButton: AdminNavigationResolver.canAccessRoute(
                  user,
                  AppRoutes.adminNotifications,
                ),
                onMenuTap: isPhone ? _openDrawer : null,
                onNotificationsTap: onNotificationsTap ??
                    (AdminNavigationResolver.canAccessRoute(
                      user,
                      AppRoutes.adminNotifications,
                    )
                        ? () => _navigate(context, AppRoutes.adminNotifications)
                        : null),
                onProfileTap: () => Navigator.of(context).pushNamed(AppRoutes.profile),
                actions: appBarActions,
              ),
            ),
          ),
          drawer: isPhone
              ? AdminDrawer(
                  currentRoute: currentRoute,
                  adminName: effectiveName,
                  adminEmail: effectiveEmail,
                  adminAvatar: effectiveAvatar,
                  onNavigate: (route) {
                    Navigator.of(context).pop();
                    _navigate(context, route);
                  },
                  onLogout: logout,
                )
              : null,
          body: SafeArea(
            top: false,
            bottom: false,
            child: Row(
              children: [
                if (!isPhone)
                  AdminSidebar(
                    currentRoute: currentRoute,
                    width: isCompactSidebar ? 76 : 264,
                    isCompact: isCompactSidebar,
                    onNavigate: (route) => _navigate(context, route),
                    onLogout: logout,
                  ),
                Expanded(
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1600),
                      child: child,
                    ),
                  ),
                ),
              ],
            ),
          ),
          floatingActionButton: floatingActionButton,
          bottomNavigationBar: isPhone
              ? SafeArea(
                  top: false,
                  child: AdminBottomNavBar(
                    currentRoute: currentRoute,
                    notificationCount: notificationCount,
                    onNavigate: (route) => _navigate(context, route),
                  ),
                )
              : null,
        );
      },
    );
  }
}
