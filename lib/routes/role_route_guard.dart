// Garde de routes par rôle
// Protège les routes selon le rôle de l'utilisateur et redirige si nécessaire

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../features/auth/domain/entities/user_role.dart';
import '../features/auth/presentation/providers/auth_provider.dart';
import 'app_routes.dart';

class RoleRouteGuard {
  static Route<dynamic> deliveryDriverRoute({
    required RouteSettings settings,
    required Widget page,
  }) {
    return PageRouteBuilder(
      settings: settings,
      pageBuilder: (context, animation, secondaryAnimation) =>
          _DeliveryDriverRouteGate(page: page),
      transitionsBuilder: (context, animation, secondaryAnimation, child) =>
          FadeTransition(opacity: animation, child: child),
      transitionDuration: const Duration(milliseconds: 300),
    );
  }

  // ============================================
  // NAVIGATION PROTÉGÉE
  // ============================================

  /// Naviguer vers une route protégée par rôle
  static Future<void> navigateTo({
    required BuildContext context,
    required String route,
    required UserRole requiredRole,
    Object? arguments,
  }) async {
    final hasAccess = await checkAccess(
      context: context,
      requiredRole: requiredRole,
    );

    if (!context.mounted) return;

    if (hasAccess) {
      Navigator.of(context).pushNamed(route, arguments: arguments);
    } else {
      _redirectToHome(context);
    }
  }

  /// Naviguer vers une route admin
  static Future<void> navigateToAdmin({
    required BuildContext context,
    required String route,
    Object? arguments,
  }) async {
    await navigateTo(
      context: context,
      route: route,
      requiredRole: UserRole.admin,
      arguments: arguments,
    );
  }

  /// Naviguer vers une route vendeur
  static Future<void> navigateToSeller({
    required BuildContext context,
    required String route,
    Object? arguments,
  }) async {
    await navigateTo(
      context: context,
      route: route,
      requiredRole: UserRole.seller,
      arguments: arguments,
    );
  }

  /// Naviguer vers une route client
  static Future<void> navigateToClient({
    required BuildContext context,
    required String route,
    Object? arguments,
  }) async {
    await navigateTo(
      context: context,
      route: route,
      requiredRole: UserRole.client,
      arguments: arguments,
    );
  }

  // ============================================
  // VÉRIFICATION D'ACCÈS
  // ============================================

  /// Vérifier si l'utilisateur a accès à une route
  static Future<bool> checkAccess({
    required BuildContext context,
    required UserRole requiredRole,
  }) async {
    final authProvider = context.read<AuthProvider>();

    // Vérifier l'authentification
    if (!authProvider.isAuthenticated) {
      return false;
    }

    final user = authProvider.user;
    if (user?.isAdmin == true) return true;

    // Les rôles owner et seller ont le même niveau hiérarchique, mais
    // leurs espaces métier ne sont pas interchangeables.
    if (requiredRole == UserRole.owner) return user?.isOwner == true;
    if (requiredRole == UserRole.seller) return false;
    if (requiredRole == UserRole.client || requiredRole == UserRole.tenant) {
      return user?.isTenant == true || user?.isClient == true;
    }

    if (user?.isAdminStaff == true) {
      if (requiredRole == UserRole.admin) return true;
      final otherRoles = user!.roles
          .where((role) => role != 'admin_staff')
          .toList();
      return UserRole.fromList(otherRoles).isAtLeast(requiredRole);
    }

    // Récupérer le rôle actuel
    final currentRole = _getCurrentRole(authProvider);

    // Vérifier si le rôle est suffisant
    return currentRole.isAtLeast(requiredRole);
  }

  /// Vérifier l'accès admin
  static Future<bool> checkAdminAccess(BuildContext context) async {
    return await checkAccess(context: context, requiredRole: UserRole.admin);
  }

  /// Vérifier l'accès vendeur
  static Future<bool> checkSellerAccess(BuildContext context) async {
    return await checkAccess(context: context, requiredRole: UserRole.seller);
  }

  /// Vérifier l'accès client
  static Future<bool> checkClientAccess(BuildContext context) async {
    return await checkAccess(context: context, requiredRole: UserRole.client);
  }

  // ============================================
  // ROUTES PROTÉGÉES (pour RouteGenerator)
  // ============================================

  /// Construire une route protégée par rôle
  static Route<dynamic> protectedRoute({
    required RouteSettings settings,
    required Widget page,
    required UserRole requiredRole,
    String redirectRoute = AppRoutes.home,
  }) {
    return PageRouteBuilder(
      settings: settings,
      pageBuilder: (context, animation, secondaryAnimation) {
        return FutureBuilder<bool>(
          future: checkAccess(context: context, requiredRole: requiredRole),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }

            if (snapshot.data == true) {
              return page;
            }

            // Rediriger
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (context.mounted) {
                Navigator.of(context).pushReplacementNamed(redirectRoute);
              }
            });

            return const Scaffold(body: SizedBox.shrink());
          },
        );
      },
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(opacity: animation, child: child);
      },
      transitionDuration: const Duration(milliseconds: 300),
    );
  }

  /// Route admin uniquement
  static Route<dynamic> adminRoute({
    required RouteSettings settings,
    required Widget page,
  }) {
    return protectedRoute(
      settings: settings,
      page: page,
      requiredRole: UserRole.admin,
      redirectRoute: AppRoutes.home,
    );
  }

  static Widget adminGate({required String routeName, required Widget child}) {
    return _AdminPermissionGate(routeName: routeName, child: child);
  }

  /// Route vendeur (admin + vendeur)
  static Route<dynamic> sellerRoute({
    required RouteSettings settings,
    required Widget page,
  }) {
    return protectedRoute(
      settings: settings,
      page: page,
      requiredRole: UserRole.seller,
      redirectRoute: AppRoutes.home,
    );
  }

  static Route<dynamic> ownerRoute({
    required RouteSettings settings,
    required Widget page,
  }) {
    return protectedRoute(
      settings: settings,
      page: page,
      requiredRole: UserRole.owner,
      redirectRoute: AppRoutes.home,
    );
  }

  /// Route client (tous les connectés)
  static Route<dynamic> clientRoute({
    required RouteSettings settings,
    required Widget page,
  }) {
    return protectedRoute(
      settings: settings,
      page: page,
      requiredRole: UserRole.client,
      redirectRoute: AppRoutes.login,
    );
  }

  // ============================================
  // REDIRECTION SELON LE RÔLE
  // ============================================

  /// Rediriger selon le rôle de l'utilisateur
  static Future<void> redirectByRole(BuildContext context) async {
    final authProvider = context.read<AuthProvider>();

    if (!authProvider.isAuthenticated) {
      Navigator.of(context).pushReplacementNamed(AppRoutes.login);
      return;
    }

    final currentRole = _getCurrentRole(authProvider);

    if (authProvider.user?.isAdminStaff == true) {
      Navigator.of(context).pushReplacementNamed(
        _adminStaffLandingRoute(authProvider.user!.permissions),
      );
      return;
    }

    switch (currentRole) {
      case UserRole.admin:
        Navigator.of(context).pushReplacementNamed(AppRoutes.adminDashboard);
        break;
      case UserRole.adminStaff:
        Navigator.of(context).pushReplacementNamed(
          _adminStaffLandingRoute(authProvider.user?.permissions ?? const []),
        );
        break;
      case UserRole.seller:
        Navigator.of(context).pushReplacementNamed(AppRoutes.home);
        break;
      case UserRole.owner:
        Navigator.of(context).pushReplacementNamed(AppRoutes.ownerDashboard);
        break;
      case UserRole.tenant:
        Navigator.of(context).pushReplacementNamed(AppRoutes.home);
        break;
      case UserRole.deliveryDriver:
        Navigator.of(context).pushReplacementNamed(AppRoutes.home);
        break;
      case UserRole.client:
        Navigator.of(context).pushReplacementNamed(AppRoutes.home);
        break;
      case UserRole.guest:
        Navigator.of(context).pushReplacementNamed(AppRoutes.login);
        break;
    }
  }

  /// Rediriger vers le dashboard selon le rôle
  static Future<void> redirectToDashboard(BuildContext context) async {
    final authProvider = context.read<AuthProvider>();
    final currentRole = _getCurrentRole(authProvider);

    if (authProvider.user?.isAdminStaff == true) {
      Navigator.of(context).pushReplacementNamed(
        _adminStaffLandingRoute(authProvider.user!.permissions),
      );
      return;
    }

    switch (currentRole) {
      case UserRole.admin:
        Navigator.of(context).pushReplacementNamed(AppRoutes.adminDashboard);
        break;
      case UserRole.adminStaff:
        Navigator.of(context).pushReplacementNamed(
          _adminStaffLandingRoute(authProvider.user?.permissions ?? const []),
        );
        break;
      case UserRole.seller:
        Navigator.of(context).pushReplacementNamed(AppRoutes.home);
        break;
      case UserRole.owner:
        Navigator.of(context).pushReplacementNamed(AppRoutes.ownerDashboard);
        break;
      case UserRole.tenant:
        Navigator.of(context).pushReplacementNamed(AppRoutes.home);
        break;
      case UserRole.deliveryDriver:
        Navigator.of(context).pushReplacementNamed(AppRoutes.home);
        break;
      default:
        Navigator.of(context).pushReplacementNamed(AppRoutes.home);
        break;
    }
  }

  // ============================================
  // UTILITAIRES
  // ============================================

  /// Récupérer le rôle actuel
  static UserRole _getCurrentRole(AuthProvider authProvider) {
    if (!authProvider.isAuthenticated) {
      return UserRole.guest;
    }

    final userRoles = authProvider.user?.roles ?? [];
    return UserRole.fromList(userRoles);
  }

  /// Récupérer le rôle actuel (public)
  static UserRole getCurrentRole(BuildContext context) {
    final authProvider = context.read<AuthProvider>();
    return _getCurrentRole(authProvider);
  }

  /// Vérifier si l'utilisateur est admin
  static bool isAdmin(BuildContext context) {
    return getCurrentRole(context) == UserRole.admin;
  }

  /// Vérifier si l'utilisateur est vendeur
  static bool isSeller(BuildContext context) {
    final role = getCurrentRole(context);
    return role == UserRole.seller;
  }

  /// Vérifier si l'utilisateur est client
  static bool isClient(BuildContext context) {
    final role = getCurrentRole(context);
    return role == UserRole.client ||
        role == UserRole.tenant ||
        role == UserRole.admin;
  }

  static bool _hasRealEstateReportPermission(List<String> permissions) {
    return [
      'admin.dashboard.view',
      'admin.users.view',
      'admin.listings.view',
      'admin.visits.view',
      'admin.listing_reviews.view',
      'admin.support.view',
    ].any(permissions.contains);
  }

  static String _adminStaffLandingRoute(List<String> permissions) {
    if (permissions.contains('admin.notifications.manage')) {
      return AppRoutes.adminNotifications;
    }
    if (permissions.contains('admin.settings.view')) {
      return AppRoutes.adminSettings;
    }
    if (permissions.contains('admin.audit.view')) {
      return AppRoutes.adminAudit;
    }
    if (permissions.contains('admin.legal.manage') ||
        permissions.contains('admin.legal.approve') ||
        permissions.contains('admin.legal.publish')) {
      return AppRoutes.adminLegal;
    }
    if (permissions.contains('admin.faq.manage')) {
      return AppRoutes.adminFaq;
    }
    if (permissions.contains('admin.users.view') ||
        permissions.contains('admin.sellers.view') ||
        permissions.contains('admin.kyc.view')) {
      return AppRoutes.adminUsers;
    }
    if (permissions.contains('admin.dashboard.view') ||
        permissions.contains('admin.reports.view')) {
      return AppRoutes.adminDashboard;
    }
    if (_hasRealEstateReportPermission(permissions)) {
      return AppRoutes.adminMarketplaceReports;
    }
    return AppRoutes.home;
  }

  /// Afficher un message d'accès refusé
  static void showAccessDenied(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Accès refusé. Vous n\'avez pas les droits nécessaires.',
          style: TextStyle(fontFamily: 'Poppins', fontSize: 13),
        ),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
        margin: EdgeInsets.all(20),
        duration: Duration(seconds: 3),
      ),
    );
  }

  /// Rediriger vers home
  static void _redirectToHome(BuildContext context) {
    showAccessDenied(context);
    Navigator.of(context).pushReplacementNamed(AppRoutes.home);
  }
}

class _DeliveryDriverRouteGate extends StatefulWidget {
  final Widget page;

  const _DeliveryDriverRouteGate({required this.page});

  @override
  State<_DeliveryDriverRouteGate> createState() =>
      _DeliveryDriverRouteGateState();
}

class _DeliveryDriverRouteGateState extends State<_DeliveryDriverRouteGate> {
  bool _redirectScheduled = false;

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final user = authProvider.user;
    if (authProvider.isAuthenticated &&
        user != null &&
        user.canAccess &&
        user.isDeliveryDriver) {
      return widget.page;
    }

    if (!_redirectScheduled) {
      _redirectScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.of(context).pushReplacementNamed(
            authProvider.isAuthenticated ? AppRoutes.home : AppRoutes.login,
          );
        }
      });
    }

    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}

class _AdminPermissionGate extends StatefulWidget {
  const _AdminPermissionGate({required this.routeName, required this.child});

  final String routeName;
  final Widget child;

  @override
  State<_AdminPermissionGate> createState() => _AdminPermissionGateState();
}

class _AdminPermissionGateState extends State<_AdminPermissionGate> {
  bool _redirectScheduled = false;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    if (auth.isAuthenticated && user != null && user.canAccess) {
      if (user.isAdmin ||
          _hasRoutePermission(user.permissions, widget.routeName)) {
        return widget.child;
      }
    }

    if (!_redirectScheduled) {
      _redirectScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final nextRoute = auth.isAuthenticated && user != null
            ? _adminStaffLandingRoute(user.permissions)
            : AppRoutes.login;
        Navigator.of(context).pushReplacementNamed(nextRoute);
      });
    }

    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }

  bool _hasRealEstateReportPermission(List<String> permissions) {
    return [
      'admin.dashboard.view',
      'admin.users.view',
      'admin.listings.view',
      'admin.visits.view',
      'admin.listing_reviews.view',
      'admin.support.view',
    ].any(permissions.contains);
  }

  bool _hasRoutePermission(List<String> permissions, String route) {
    if (route == AppRoutes.adminDashboard) {
      return permissions.contains('admin.dashboard.view') ||
          permissions.contains('admin.reports.view');
    }
    if (route == AppRoutes.adminUsers || route == AppRoutes.adminUserDetail) {
      return permissions.contains('admin.users.view') ||
          permissions.contains('admin.sellers.view') ||
          permissions.contains('admin.kyc.view');
    }
    if (route == AppRoutes.adminMarketplaceReports) {
      return _hasRealEstateReportPermission(permissions);
    }
    if (route == AppRoutes.adminLegal) {
      return permissions.contains('admin.legal.manage') ||
          permissions.contains('admin.legal.approve') ||
          permissions.contains('admin.legal.publish');
    }

    final permission = switch (route) {
      AppRoutes.adminListings => 'admin.listings.view',
      AppRoutes.adminMarketplaceReports => 'admin.reports.view',
      AppRoutes.adminListingReports => 'admin.listings.reports.view',
      AppRoutes.adminSupportInbox || AppRoutes.adminSupportDetail => 'admin.support.view',
      AppRoutes.adminVisits || AppRoutes.adminVisitDetail => 'admin.visits.view',
      AppRoutes.adminVisitDisputes || AppRoutes.adminVisitDisputeDetail => 'admin.visits.disputes.view',
      AppRoutes.adminListingReviews || AppRoutes.adminListingReviewReports || AppRoutes.adminListingReviewDetail => 'admin.listing_reviews.view',
      AppRoutes.adminOwnerVerifications || AppRoutes.adminOwnerVerificationDetail => 'admin.owners.verification.view',
      AppRoutes.adminNotificationCampaigns => 'admin.notifications.manage',
      AppRoutes.adminNotifications => 'admin.notifications.manage',
      AppRoutes.adminSettings => 'admin.settings.view',
      AppRoutes.adminAudit => 'admin.audit.view',
      AppRoutes.adminLegal => 'admin.legal.manage',
      AppRoutes.adminFaq => 'admin.faq.manage',
      AppRoutes.adminStats => 'admin.reports.view',
      AppRoutes.adminSalesReport => 'admin.reports.financial',
      AppRoutes.adminSellers ||
      AppRoutes.adminSellerDetail => 'admin.sellers.view',
      AppRoutes.adminKyc || AppRoutes.adminKycDetail => 'admin.kyc.view',
      AppRoutes.adminUsers || AppRoutes.adminUserDetail => 'admin.users.view',
      AppRoutes.adminUserCreate => 'admin.users.create',
      _ => null,
    };
    return permission != null && permissions.contains(permission);
  }

  String _adminStaffLandingRoute(List<String> permissions) {
    if (permissions.contains('admin.notifications.manage')) {
      return AppRoutes.adminNotifications;
    }
    if (permissions.contains('admin.settings.view')) {
      return AppRoutes.adminSettings;
    }
    if (permissions.contains('admin.audit.view')) {
      return AppRoutes.adminAudit;
    }
    if (permissions.contains('admin.legal.manage') ||
        permissions.contains('admin.legal.approve') ||
        permissions.contains('admin.legal.publish')) {
      return AppRoutes.adminLegal;
    }
    if (permissions.contains('admin.faq.manage')) {
      return AppRoutes.adminFaq;
    }
    if (permissions.contains('admin.users.view') ||
        permissions.contains('admin.sellers.view') ||
        permissions.contains('admin.kyc.view')) {
      return AppRoutes.adminUsers;
    }
    if (permissions.contains('admin.dashboard.view') ||
        permissions.contains('admin.reports.view')) {
      return AppRoutes.adminDashboard;
    }
    if (_hasRealEstateReportPermission(permissions)) {
      return AppRoutes.adminMarketplaceReports;
    }
    return AppRoutes.home;
  }
  /// Internal private messaging is intentionally disabled in LogeFacile.
  /// Owners and tenants use the contact actions exposed on each listing.
  static bool canAccessMessaging(BuildContext context) => false;

}
