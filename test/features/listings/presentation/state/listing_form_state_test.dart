import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/listings/domain/entities/listing.dart';
import 'package:logefacile/features/listings/presentation/state/listing_form_state.dart';

void main() {
  group('ListingFormState', () {
    test('keeps missing type and bedroom count distinct from real values', () {
      final state = ListingFormState();
      addTearDown(state.dispose);

      final payload = state.toPayload();

      expect(payload['property_type'], isNull);
      expect(payload['bedrooms'], isNull);
      expect(payload['monthly_rent'], isNull);
    });

    test('preserves zero bedrooms and decimal rent in the API payload', () {
      final state = ListingFormState();
      addTearDown(state.dispose);
      state.propertyType = 'studio';
      state.bedrooms.text = '0';
      state.rent.text = '150.75';
      state.currency = 'USD';

      final payload = state.toPayload();

      expect(payload['property_type'], 'studio');
      expect(payload['bedrooms'], 0);
      expect(payload['monthly_rent'], 150.75);
      expect(payload['currency'], 'USD');
    });

    test('restores exact rent and leaves unknown bedrooms blank', () {
      final state = ListingFormState();
      addTearDown(state.dispose);
      state.fillFromListing(
        const Listing(
          id: 42,
          title: 'Studio à louer',
          propertyType: null,
          neighborhood: 'Himbi',
          monthlyRent: 150.75,
          currency: 'USD',
          bedrooms: null,
          description: 'Studio lumineux proche des services.',
          status: 'draft',
          availabilityStatus: 'available',
        ),
      );

      expect(state.rent.text, '150.75');
      expect(state.bedrooms.text, isEmpty);
      expect(state.propertyType, isNull);
    });
  });
}
