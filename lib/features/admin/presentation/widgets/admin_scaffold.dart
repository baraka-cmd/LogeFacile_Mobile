import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../routes/app_routes.dart';
import '../../../shared/auth/presentation/providers/auth_provider.dart';
import '../../navigation/admin_navigation_resolver.dart';
import 'admin_app_bar.dart';
import 'admin_bottom_nav_bar.dart';
import 'admin_sidebar.dart';

/// Shell responsive unique du backoffice LogeFacile.
///
/// < 600 dp : navigation mobile (Drawer + barre inférieure).
/// 600–1023 dp : rail latéral compact et contenu flexible.
/// >= 1024 dp : sidebar persistante et espace de travail centré.
class AdminScaffold extends StatelessWidget {
  AdminScaffold({
    super.key,
    required this.title,
    required this.currentRoute,
    required this.child,
    this.subtitle,
    this.adminName = 'Administration LogeFacile',
    this.adminEmail = '',
    this.adminAvatar,
    this.notificationCount = 0,
    this.onNavigate,
    this.leading,
    this.onNotificationsTap,
    this.onLogout,
    this.appBarActions,
    this.floatingActionButton,
  });

  final String title;
  final String? subtitle;
  final String currentRoute;
  final Widget child;
  final String adminName;
  final String adminEmail;
  final String? adminAvatar;
  final int notificationCount;
  final ValueChanged<String>? onNavigate;
  final Widget? leading;
  final VoidCallback? onNotificationsTap;
  final VoidCallback? onLogout;
  final List<Widget>? appBarActions;
  final FloatingActionButton? floatingActionButton;

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  void _navigate(BuildContext context, String route) {
    if (route.isEmpty) {
      _scaffoldKey.currentState?.openDrawer();
      return;
    }
    onNavigate?.call(route);
  }

  Future<void> _logout(BuildContext context) async {
    await context.read<AuthProvider>().logout();
    if (!context.mounted) return;
    Navigator.of(
      context,
    ).pushNamedAndRemoveUntil(AppRoutes.login, (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final canOpenNotifications =
            AdminNavigationResolver.canAccessRoute(
              context.watch<AuthProvider>().user,
              AppRoutes.adminNotifications,
            ) &&
            (onNotificationsTap != null || onNavigate != null);
        final isMobile = width < 600;
        final isTablet = width >= 600 && width < 1024;
        final sidebarWidth = isTablet ? 76.0 : 264.0;
        final page = Column(
          children: [
            AdminAppBar(
              title: title,
              subtitle: subtitle,
              notificationCount: notificationCount,
              adminName: adminName,
              adminAvatar: adminAvatar,
              onMenuTap: isMobile
                  ? () => _scaffoldKey.currentState?.openDrawer()
                  : null,
              leading: leading,
              onNotificationsTap:
                  onNotificationsTap ??
                  (canOpenNotifications
                      ? () => _navigate(context, AppRoutes.adminNotifications)
                      : null),
              onProfileTap: null,
              actions: appBarActions,
              showMenuButton: isMobile && leading == null,
              showProfile: false,
              showNotifications: canOpenNotifications,
            ),
            Expanded(
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1480),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      isMobile ? 16 : (isTablet ? 22 : 32),
                      isMobile ? 16 : 24,
                      isMobile ? 16 : (isTablet ? 22 : 32),
                      24,
                    ),
                    child: child,
                  ),
                ),
              ),
            ),
          ],
        );

        return Scaffold(
          key: _scaffoldKey,
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          drawer: isMobile
              ? Drawer(
                  width: width < 360 ? width * 0.88 : 304,
                  child: SafeArea(
                    child: AdminSidebar(
                      currentRoute: currentRoute,
                      adminName: adminName,
                      adminEmail: adminEmail,
                      adminAvatar: adminAvatar,
                      width: width < 360 ? width * 0.88 : 304,
                      onNavigate: (route) {
                        Navigator.of(context).pop();
                        onNavigate?.call(route);
                      },
                      onLogout: onLogout ?? () => _logout(context),
                    ),
                  ),
                )
              : null,
          body: SafeArea(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!isMobile)
                  SizedBox(
                    width: sidebarWidth,
                    child: AdminSidebar(
                      currentRoute: currentRoute,
                      adminName: adminName,
                      adminEmail: adminEmail,
                      adminAvatar: adminAvatar,
                      compact: isTablet,
                      onNavigate: onNavigate,
                      onLogout: onLogout ?? () => _logout(context),
                    ),
                  ),
                Expanded(child: page),
              ],
            ),
          ),
          bottomNavigationBar: isMobile
              ? SafeArea(
                  top: false,
                  child: AdminBottomNavBar(
                    currentRoute: currentRoute,
                    notificationCount: notificationCount,
                    onNavigate: (route) => _navigate(context, route),
                  ),
                )
              : null,
          floatingActionButton: floatingActionButton,
        );
      },
    );
  }
}
