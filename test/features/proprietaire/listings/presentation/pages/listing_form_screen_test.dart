import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/shared/listings/domain/entities/listing.dart';
import 'package:logefacile/features/proprietaire/listings/presentation/pages/listing_form_screen.dart';
import 'package:logefacile/features/proprietaire/listings/presentation/providers/listing_provider.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('listing form presents clear progress and required details', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => ListingProvider(),
        child: const MaterialApp(home: ListingFormScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Présentez votre logement'), findsOneWidget);
    expect(find.text('Étape 1/6'), findsOneWidget);
    expect(find.text('Titre de l’annonce'), findsOneWidget);
    expect(find.text('Continuer'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('listing preview presents a polished publication summary', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final listing = const Listing(
      id: 21,
      title: 'Belle maison familiale',
      propertyType: 'house',
      neighborhood: 'Himbi',
      monthlyRent: 850,
      currency: 'USD',
      bedrooms: 3,
      description: 'Maison lumineuse avec jardin et grand séjour.',
      status: 'draft',
      availabilityStatus: 'available',
      photos: [
        ListingPhoto(id: 1, url: 'https://example.test/cover.jpg'),
        ListingPhoto(id: 2, url: 'https://example.test/living-room.jpg'),
      ],
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<ListingProvider>(
        create: (_) => _PreviewListingProvider(listing),
        child: MaterialApp(home: ListingFormScreen(listing: listing)),
      ),
    );
    await tester.pumpAndSettle();

    for (var step = 0; step < 5; step++) {
      await tester.ensureVisible(find.text('Continuer'));
      await tester.tap(find.text('Continuer'));
      await tester.pumpAndSettle();
    }

    expect(find.text('APERÇU DE L’ANNONCE'), findsOneWidget);
    expect(find.text('Brouillon'), findsOneWidget);
    expect(find.text('Belle maison familiale'), findsNWidgets(2));
    expect(find.text('850.0 USD'), findsOneWidget);
    expect(find.text('3 chambres'), findsOneWidget);
    expect(find.text('Modifier les photos'), findsOneWidget);
    expect(find.text('Publier l’annonce'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _PreviewListingProvider extends ListingProvider {
  _PreviewListingProvider(this.listing);

  final Listing listing;

  @override
  Future<Listing?> getById(int id) async => listing;

  @override
  Future<Listing?> update(int id, Map<String, dynamic> payload) async =>
      listing;
}
