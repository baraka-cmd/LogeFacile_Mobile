import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/core/navigation/navigation_config.dart';
import 'package:logefacile/features/shared/auth/domain/entities/user_role.dart';
import 'package:logefacile/routes/app_routes.dart';

void main() {
  group('LogeFacileNavigationConfig', () {
    test('owner bottom navigation exposes five real destinations', () {
      final destinations = LogeFacileNavigationConfig.forRole(
        UserRole.owner,
      ).bottomDestinations;

      expect(
        destinations.map((item) => item.bottomLabel ?? item.label).toList(),
        ['Tableau de bord', 'Annonces', 'Ajouter', 'Visites', 'Profil'],
      );
      expect(destinations.where((item) => item.isPrimaryAction), hasLength(1));
      expect(destinations[2].route, AppRoutes.listingForm);
    });

    test('tenant bottom navigation exposes the five rental journeys', () {
      final destinations = LogeFacileNavigationConfig.forRole(
        UserRole.tenant,
      ).bottomDestinations;

      expect(
        destinations.map((item) => item.bottomLabel ?? item.label).toList(),
        ['Accueil', 'Explorer', 'Favoris', 'Visites', 'Profil'],
      );
      expect(
        destinations.map((item) => item.route),
        contains(AppRoutes.listingFavorites),
      );
      expect(
        destinations.map((item) => item.route),
        contains(AppRoutes.visits),
      );
    });

    test(
      'messaging is reachable from both role drawers without adding a tab',
      () {
        for (final role in [UserRole.owner, UserRole.tenant]) {
          final config = LogeFacileNavigationConfig.forRole(role);
          final drawerRoutes = config.groups
              .expand((group) => group.destinations)
              .map((destination) => destination.route);

          expect(drawerRoutes, contains(AppRoutes.conversations));
          expect(
            config.bottomDestinations.map((destination) => destination.route),
            isNot(contains(AppRoutes.conversations)),
          );
          expect(config.bottomDestinations, hasLength(5));
        }
      },
    );

    test('tenant secondary routes keep their corresponding tab active', () {
      final destinations = LogeFacileNavigationConfig.forRole(
        UserRole.tenant,
      ).bottomDestinations;

      expect(
        destinations
            .singleWhere((item) => item.route == AppRoutes.explore)
            .matches(AppRoutes.listingDetail),
        isTrue,
      );
      expect(
        destinations
            .singleWhere((item) => item.route == AppRoutes.visits)
            .matches(AppRoutes.visitDetail),
        isTrue,
      );
      expect(
        destinations
            .singleWhere((item) => item.route == AppRoutes.profile)
            .matches(AppRoutes.preferences),
        isTrue,
      );
    });

    test('owner listing form and detail keep Annonces active', () {
      final destinations = LogeFacileNavigationConfig.forRole(
        UserRole.owner,
      ).bottomDestinations;
      final listings = destinations.singleWhere(
        (item) => item.route == AppRoutes.myListings,
      );

      expect(listings.matches(AppRoutes.listingForm), isTrue);
      expect(listings.matches(AppRoutes.listingDetail), isTrue);
    });

    test('tenant drawer never sends review or support entries to home', () {
      final entries = LogeFacileNavigationConfig.tenant.groups
          .expand((group) => group.destinations)
          .toList();

      expect(entries.any((item) => item.label == 'Mes avis'), isFalse);
      expect(
        entries.firstWhere((item) => item.label == 'Aide et assistance').route,
        AppRoutes.support,
      );
      expect(
        entries.firstWhere((item) => item.label == 'Nous contacter').route,
        AppRoutes.contactUs,
      );
    });

    test('owner and tenant configurations remain role-specific', () {
      expect(
        LogeFacileNavigationConfig.forRole(UserRole.owner).role,
        UserRole.owner,
      );
      expect(
        LogeFacileNavigationConfig.forRole(UserRole.tenant).role,
        UserRole.tenant,
      );
    });
  });
}
