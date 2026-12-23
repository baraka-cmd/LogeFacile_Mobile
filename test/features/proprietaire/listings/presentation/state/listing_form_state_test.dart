import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/shared/listings/domain/entities/listing.dart';
import 'package:logefacile/features/proprietaire/listings/presentation/state/listing_form_state.dart';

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

    test('adds multiple photos without exceeding the gallery limit', () {
      final state = ListingFormState()
        ..existingPhotos = [
          const ListingPhoto(id: 1, url: 'https://example.test/cover.jpg'),
          const ListingPhoto(id: 2, url: 'https://example.test/room.jpg'),
          const ListingPhoto(id: 3, url: 'https://example.test/kitchen.jpg'),
          const ListingPhoto(id: 4, url: 'https://example.test/garden.jpg'),
          const ListingPhoto(id: 5, url: 'https://example.test/bathroom.jpg'),
          const ListingPhoto(id: 6, url: 'https://example.test/entry.jpg'),
          const ListingPhoto(id: 7, url: 'https://example.test/view.jpg'),
        ];
      addTearDown(state.dispose);

      final ignoredCount = state.addPhotos([
        File('photo-1.jpg'),
        File('photo-2.jpg'),
      ]);

      expect(state.newPhotos, hasLength(1));
      expect(state.newPhotos.single.path, 'photo-1.jpg');
      expect(ignoredCount, 1);
    });
  });
}
