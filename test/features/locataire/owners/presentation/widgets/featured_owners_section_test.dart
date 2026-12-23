import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/locataire/owners/data/sources/public_owner_api.dart';
import 'package:logefacile/features/locataire/owners/domain/entities/public_owner_page.dart';
import 'package:logefacile/features/locataire/owners/domain/entities/public_owner.dart';
import 'package:logefacile/features/locataire/owners/presentation/providers/public_owner_provider.dart';
import 'package:logefacile/features/locataire/owners/presentation/widgets/featured_owners_section.dart';
import 'package:logefacile/routes/app_routes.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('featured owners show a see-all link and open their details', (
    tester,
  ) async {
    final provider = PublicOwnerProvider(api: _FakePublicOwnerApi());
    await provider.loadOwners(refresh: true);
    String? openedRoute;
    Object? openedArguments;

    await tester.pumpWidget(
      ChangeNotifierProvider<PublicOwnerProvider>.value(
        value: provider,
        child: MaterialApp(
          home: const Scaffold(body: FeaturedOwnersSection()),
          onGenerateRoute: (settings) {
            openedRoute = settings.name;
            openedArguments = settings.arguments;
            return MaterialPageRoute<void>(
              settings: settings,
              builder: (_) => const Scaffold(body: Text('Destination')),
            );
          },
        ),
      ),
    );

    expect(find.text('Propriétaires à découvrir'), findsOneWidget);
    expect(find.text('Aline Banza'), findsOneWidget);

    await tester.tap(find.text('Voir tout'));
    await tester.pumpAndSettle();
    expect(openedRoute, AppRoutes.owners);

    Navigator.of(tester.element(find.text('Destination'))).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Aline Banza'));
    await tester.pumpAndSettle();
    expect(openedRoute, AppRoutes.ownerDetail);
    expect(openedArguments, {'ownerId': 7});
  });
}

class _FakePublicOwnerApi extends PublicOwnerApi {
  _FakePublicOwnerApi() : super();

  @override
  Future<PublicOwnerPage> list({int page = 1, String? query}) async =>
      const PublicOwnerPage(
        owners: [
          PublicOwner(
            id: 7,
            name: 'Aline Banza',
            city: 'Goma',
            country: 'RDC',
            listingsCount: 3,
          ),
        ],
        currentPage: 1,
        hasMore: false,
      );
}
