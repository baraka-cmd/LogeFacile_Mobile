import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/auth/domain/entities/user_role.dart';
import 'package:logefacile/features/navigation/presentation/widgets/role_based_navigation.dart';
import 'package:logefacile/routes/app_routes.dart';

void main() {
  test(
    'tenant navigation points to LogeFacile pages in the expected order',
    () {
      final items = RoleNavigationItems.getItemsForRole(UserRole.tenant);

      expect(items.map((item) => item.label), [
        'Accueil',
        'Explorer',
        'Favoris',
        'Visites',
        'Profil',
      ]);
      expect(items.map((item) => item.routeName), [
        AppRoutes.home,
        AppRoutes.categoryList,
        AppRoutes.listingFavorites,
        AppRoutes.visits,
        AppRoutes.profile,
      ]);
    },
  );

  test('client navigation uses LogeFacile search and listing favorites', () {
    final clientItems = RoleNavigationItems.getItemsForRole(UserRole.client);

    expect(clientItems.map((item) => item.label), [
      'Accueil',
      'Explorer',
      'Favoris',
      'Visites',
      'Profil',
    ]);
    expect(clientItems.map((item) => item.routeName), [
      AppRoutes.home,
      AppRoutes.categoryList,
      AppRoutes.listingFavorites,
      AppRoutes.visits,
      AppRoutes.profile,
    ]);
  });

  test(
    'owner navigation exposes the five property management destinations',
    () {
      final items = RoleNavigationItems.getItemsForRole(UserRole.owner);

      expect(items.map((item) => item.label), [
        'Accueil',
        'Annonces',
        'Visites',
        'Avis',
        'Profil',
      ]);
      expect(items.map((item) => item.routeName), [
        AppRoutes.ownerDashboard,
        AppRoutes.myListings,
        AppRoutes.ownerVisits,
        AppRoutes.ownerReviews,
        AppRoutes.profile,
      ]);
    },
  );

  test(
    'guest navigation offers property discovery without commerce routes',
    () {
      final guestItems = RoleNavigationItems.getItemsForRole(UserRole.guest);

      expect(guestItems.map((item) => item.label), [
        'Accueil',
        'Explorer',
        'Favoris',
        'Connexion',
      ]);
      expect(guestItems.map((item) => item.routeName), [
        AppRoutes.home,
        AppRoutes.categoryList,
        AppRoutes.listingFavorites,
        AppRoutes.login,
      ]);
    },
  );
}
