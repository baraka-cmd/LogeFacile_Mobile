import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/core/navigation/navigation_config.dart';
import 'package:logefacile/features/auth/domain/entities/user_role.dart';
import 'package:logefacile/routes/app_routes.dart';

void main() {
  group('LogeFacileNavigationConfig', () {
    test('owner bottom navigation exposes five real destinations', () {
      final destinations =
          LogeFacileNavigationConfig.forRole(UserRole.owner).bottomDestinations;

      expect(
        destinations.map((item) => item.label).toList(),
        ['Tableau de bord', 'Mes annonces', 'Ajouter une annonce', 'Mes visites', 'Mon profil'],
      );
      expect(destinations.where((item) => item.isPrimaryAction), hasLength(1));
      expect(destinations[2].route, AppRoutes.listingForm);
    });

    test('tenant bottom navigation exposes the five rental journeys', () {
      final destinations =
          LogeFacileNavigationConfig.forRole(UserRole.tenant).bottomDestinations;

      expect(
        destinations.map((item) => item.label).toList(),
        ['Accueil', 'Explorer les logements', 'Mes favoris', 'Mes visites', 'Mon profil'],
      );
      expect(destinations.map((item) => item.route), contains(AppRoutes.listingFavorites));
      expect(destinations.map((item) => item.route), contains(AppRoutes.visits));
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
