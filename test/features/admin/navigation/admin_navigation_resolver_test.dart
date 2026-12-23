import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/admin/navigation/admin_navigation_config.dart';
import 'package:logefacile/features/admin/navigation/admin_navigation_resolver.dart';
import 'package:logefacile/features/shared/auth/domain/entities/user.dart';
import 'package:logefacile/routes/app_routes.dart';

void main() {
  const administrator = User(
    id: 1,
    name: 'Admin',
    email: 'admin@example.test',
    roles: ['admin'],
  );

  test('unknown session fails closed', () {
    expect(AdminNavigationResolver.resolve(null), isEmpty);
    expect(
      AdminNavigationResolver.canAccessRoute(null, AppRoutes.adminDashboard),
      isFalse,
    );
  });

  test('administrator receives the available LogeFacile destinations', () {
    final groups = AdminNavigationResolver.resolve(administrator);
    final ids = groups.expand((group) => group.items).map((item) => item.id);

    expect(
      ids,
      containsAll([
        'dashboard',
        'users',
        'listings',
        'owner_verifications',
        'listing_reports',
        'visits',
        'visit_disputes',
        'listing_reviews',
        'property_reports',
        'support',
        'notifications',
        'campaigns',
        'faq',
        'banners',
        'legal',
        'staff_access',
        'audit',
        'settings',
        'backups',
      ]),
    );
    expect(ids, isNot(contains('products')));
    expect(ids, isNot(contains('orders')));
  });

  test('dashboard accepts either backend dashboard read capability', () {
    const dashboardStaff = User(
      id: 20,
      name: 'Agent tableau de bord',
      email: 'dashboard@example.test',
      roles: ['admin_staff'],
      permissions: ['admin.dashboard.view'],
    );
    const reportStaff = User(
      id: 21,
      name: 'Agent rapports',
      email: 'reports@example.test',
      roles: ['admin_staff'],
      permissions: ['admin.reports.view'],
    );

    expect(
      AdminNavigationResolver.canAccessRoute(
        dashboardStaff,
        AppRoutes.adminDashboard,
      ),
      isTrue,
    );
    expect(
      AdminNavigationResolver.canAccessRoute(
        reportStaff,
        AppRoutes.adminDashboard,
      ),
      isTrue,
    );
  });

  test('staff sees only destinations covered by API permissions', () {
    const staff = User(
      id: 2,
      name: 'Agent annonces',
      email: 'agent@example.test',
      roles: ['admin_staff'],
      permissions: ['admin.listings.view'],
    );

    final items = AdminNavigationResolver.resolve(
      staff,
    ).expand((group) => group.items).toList();

    expect(items.map((item) => item.id).toList(), ['listings']);
    expect(
      AdminNavigationResolver.canAccessRoute(staff, AppRoutes.adminListings),
      isTrue,
    );
    expect(
      AdminNavigationResolver.canAccessRoute(
        staff,
        AppRoutes.adminListingDetail,
      ),
      isTrue,
    );
    expect(
      AdminNavigationResolver.canAccessRoute(staff, AppRoutes.adminDashboard),
      isFalse,
    );
    expect(
      AdminNavigationResolver.canAccessRoute(staff, AppRoutes.adminAccess),
      isFalse,
    );
  });

  test(
    'read-only permissions expose only their matching nested destinations',
    () {
      const notificationReader = User(
        id: 22,
        name: 'Lecteur notifications',
        email: 'notifications@example.test',
        roles: ['admin_staff'],
        permissions: ['admin.notifications.view'],
      );
      const campaignReader = User(
        id: 23,
        name: 'Lecteur campagnes',
        email: 'campaigns@example.test',
        roles: ['admin_staff'],
        permissions: ['admin.notifications.campaigns.view'],
      );
      const broadcastOnly = User(
        id: 25,
        name: 'Agent diffusion uniquement',
        email: 'broadcast@example.test',
        roles: ['admin_staff'],
        permissions: ['admin.notifications.broadcast'],
      );
      const contentReader = User(
        id: 24,
        name: 'Lecteur contenus',
        email: 'content-reader@example.test',
        roles: ['admin_staff'],
        permissions: ['admin.content.view'],
      );

      expect(
        AdminNavigationResolver.canAccessRoute(
          notificationReader,
          AppRoutes.adminNotifications,
        ),
        isTrue,
      );
      expect(
        AdminNavigationResolver.canAccessRoute(
          notificationReader,
          AppRoutes.adminNotificationCampaigns,
        ),
        isFalse,
      );
      expect(
        AdminNavigationResolver.canAccessRoute(
          campaignReader,
          AppRoutes.adminNotificationCampaigns,
        ),
        isTrue,
      );
      expect(
        AdminNavigationResolver.canAccessRoute(
          broadcastOnly,
          AppRoutes.adminNotificationCampaigns,
        ),
        isFalse,
      );
      expect(
        AdminNavigationResolver.canAccessRoute(
          contentReader,
          AppRoutes.adminFaq,
        ),
        isTrue,
      );
      expect(
        AdminNavigationResolver.canAccessRoute(
          contentReader,
          AppRoutes.adminLegal,
        ),
        isTrue,
      );
    },
  );

  test(
    'review report and detail routes require their specific permissions',
    () {
      const reportReader = User(
        id: 26,
        name: 'Lecteur signalements',
        email: 'review-reports@example.test',
        roles: ['admin_staff'],
        permissions: ['admin.listing_reviews.view_reports'],
      );
      const detailReader = User(
        id: 27,
        name: 'Lecteur détails avis',
        email: 'review-details@example.test',
        roles: ['admin_staff'],
        permissions: ['admin.listing_reviews.view_details'],
      );

      expect(
        AdminNavigationResolver.resolve(
          reportReader,
        ).expand((group) => group.items).map((item) => item.routeName),
        contains(AppRoutes.adminListingReviews),
      );
      expect(
        AdminNavigationResolver.canAccessRoute(
          reportReader,
          AppRoutes.adminListingReviewReports,
        ),
        isTrue,
      );
      expect(
        AdminNavigationResolver.canAccessRoute(
          reportReader,
          AppRoutes.adminListingReviewDetail,
        ),
        isFalse,
      );
      expect(
        AdminNavigationResolver.canAccessRoute(
          detailReader,
          AppRoutes.adminListingReviewDetail,
        ),
        isTrue,
      );
    },
  );

  test(
    'user detail is available to readers but account creation stays disabled',
    () {
      const userReader = User(
        id: 28,
        name: 'Lecteur comptes',
        email: 'users@example.test',
        roles: ['admin_staff'],
        permissions: ['admin.users.view'],
      );

      expect(
        AdminNavigationResolver.canAccessRoute(
          userReader,
          AppRoutes.adminUserDetail,
        ),
        isTrue,
      );
      expect(
        AdminNavigationResolver.canAccessRoute(
          userReader,
          AppRoutes.adminUserCreate,
        ),
        isFalse,
      );
    },
  );

  test(
    'custom administrative roles are recognized through granted permissions',
    () {
      const customModerator = User(
        id: 4,
        name: 'Modérateur',
        email: 'moderator@example.test',
        roles: ['admin_staff', 'property_moderator'],
        permissions: ['admin.listings.view'],
      );

      const permissionHolderWithoutStaffRole = User(
        id: 5,
        name: 'Compte non administratif',
        email: 'ordinary@example.test',
        roles: ['tenant'],
        permissions: ['admin.listings.view'],
      );

      expect(
        AdminNavigationResolver.isAdministrative(
          permissionHolderWithoutStaffRole,
        ),
        isFalse,
      );
      expect(
        AdminNavigationResolver.canAccessRoute(
          permissionHolderWithoutStaffRole,
          AppRoutes.adminListings,
        ),
        isFalse,
      );
      expect(AdminNavigationResolver.isAdministrative(customModerator), isTrue);
      expect(
        AdminNavigationResolver.canAccessRoute(
          customModerator,
          AppRoutes.adminListings,
        ),
        isTrue,
      );
      expect(
        AdminNavigationResolver.canAccessRoute(
          customModerator,
          AppRoutes.adminDashboard,
        ),
        isFalse,
      );
      expect(
        AdminNavigationResolver.canAccessRoute(
          customModerator,
          AppRoutes.adminAccess,
        ),
        isFalse,
      );
    },
  );

  test(
    'ordinary account with an isolated admin permission gets no admin menu',
    () {
      const tenant = User(
        id: 10,
        name: 'Locataire',
        email: 'tenant@example.test',
        roles: ['tenant'],
        permissions: ['admin.listings.view'],
      );

      expect(AdminNavigationResolver.resolve(tenant), isEmpty);
      expect(AdminNavigationResolver.bottomItems(tenant), isEmpty);
      expect(
        AdminNavigationResolver.canAccessRoute(tenant, AppRoutes.adminListings),
        isFalse,
      );
    },
  );

  test('bottom navigation is limited to authorized primary destinations', () {
    const staff = User(
      id: 3,
      name: 'Agent contenu',
      email: 'content@example.test',
      roles: ['admin_staff'],
      permissions: ['admin.faq.manage', 'admin.banners.view'],
    );

    expect(AdminNavigationResolver.bottomItems(staff), isEmpty);
    expect(AdminNavigationResolver.hasMoreItems(staff), isTrue);
    expect(
      AdminNavigationConfig.allItems.any((item) => item.id == 'visits'),
      isTrue,
    );
  });

  test('backup history is visible only to staff with its dedicated permission', () {
    const backupStaff = User(
      id: 42,
      name: 'Agent sauvegardes',
      email: 'backups@example.test',
      roles: ['admin_staff'],
      permissions: ['admin.backups.view'],
    );
    const unrelatedStaff = User(
      id: 43,
      name: 'Agent support',
      email: 'support@example.test',
      roles: ['admin_staff'],
      permissions: ['admin.support.view'],
    );

    expect(
      AdminNavigationResolver.canAccessRoute(backupStaff, AppRoutes.adminBackups),
      isTrue,
    );
    expect(
      AdminNavigationResolver.canAccessRoute(unrelatedStaff, AppRoutes.adminBackups),
      isFalse,
    );
  });
}
