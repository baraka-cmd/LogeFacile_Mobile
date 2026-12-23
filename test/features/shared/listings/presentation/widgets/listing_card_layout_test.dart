import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/shared/listings/domain/entities/listing.dart';
import 'package:logefacile/features/shared/listings/presentation/widgets/listing_card.dart';

void main() {
  testWidgets('compact listing card fits its carousel and grid constraints', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 176,
              height: 270,
              child: ListingCard(
                listing: Listing(
                  id: 1,
                  title: 'Grande villa familiale avec cour aménagée à Himbi',
                  propertyType: 'villa',
                  neighborhood: 'Himbi',
                  monthlyRent: 750,
                  currency: 'USD',
                  bedrooms: 5,
                  description: 'Villa avec plusieurs pièces.',
                  status: 'published',
                  availabilityStatus: 'available',
                  favoritesCount: 12,
                ),
                compact: true,
                onTap: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Disponible'), findsOneWidget);
    expect(find.text('750 USD / mois'), findsOneWidget);
  });
}
