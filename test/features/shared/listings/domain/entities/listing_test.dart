import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/core/constants/api_constants.dart';
import 'package:logefacile/features/shared/listings/domain/entities/listing.dart';

void main() {
  test('listing parses its property type, gallery and saved count', () {
    final listing = Listing.fromJson({
      'id': 42,
      'title': 'Villa familiale',
      'property_type': 'villa',
      'neighborhood': 'Himbi',
      'monthly_rent': 450,
      'currency': 'USD',
      'bedrooms': 4,
      'description': 'Maison de démonstration.',
      'status': 'published',
      'availability_status': 'available',
      'photo': {'url': 'https://example.test/cover.jpg'},
      'photos': [
        {'id': 100, 'position': 0, 'url': 'https://example.test/cover.jpg'},
        {
          'id': 101,
          'position': 1,
          'url': 'https://example.test/living-room.jpg',
        },
      ],
      'favorites_count': 3,
      'visits_count': 5,
    });

    expect(listing.propertyTypeLabel, 'Villa');
    expect(listing.galleryUrls, [
      'https://example.test/cover.jpg',
      'https://example.test/living-room.jpg',
    ]);
    expect(listing.favoritesCount, 3);
    expect(listing.visitsCount, 5);
    expect(listing.photos.first.id, 100);
  });

  test('listing preserves explicitly missing draft characteristics', () {
    final listing = Listing.fromJson({
      'id': 44,
      'title': 'Brouillon incomplet',
      'property_type': null,
      'neighborhood': null,
      'monthly_rent': null,
      'currency': 'USD',
      'bedrooms': null,
      'description': null,
      'status': 'draft',
      'availability_status': 'available',
    });

    expect(listing.propertyType, isNull);
    expect(listing.propertyTypeLabel, 'Type à compléter');
    expect(listing.bedrooms, isNull);
    expect(listing.monthlyRent, 0);
  });

  test('listing keeps the legacy cover photo as a one-image gallery', () {
    final listing = Listing.fromJson({
      'id': 43,
      'title': 'Appartement classique',
      'neighborhood': 'Katindo',
      'monthly_rent': 180,
      'currency': 'USD',
      'bedrooms': 2,
      'description': 'Annonce ancienne sans galerie.',
      'status': 'published',
      'availability_status': 'available',
      'photo': {'url': 'https://example.test/legacy-cover.jpg'},
    });

    expect(listing.propertyTypeLabel, 'Appartement');
    expect(listing.galleryUrls, ['https://example.test/legacy-cover.jpg']);
  });

  test(
    'listing media URLs are reachable from the configured mobile API host',
    () {
      final expected = Uri.parse(
        ApiConstants.baseUrl,
      ).replace(path: '/storage/annonces/demo/cover.jpg').toString();
      final listing = Listing.fromJson({
        'id': 45,
        'title': 'Maison avec photos locales',
        'neighborhood': 'Himbi',
        'monthly_rent': 250,
        'currency': 'USD',
        'bedrooms': 3,
        'description': 'Annonce de démonstration.',
        'status': 'published',
        'availability_status': 'available',
        'photo': {
          'url': 'http://localhost:8000/storage/annonces/demo/cover.jpg',
        },
        'photos': [
          {
            'id': 1,
            'url': 'http://localhost:8000/storage/annonces/demo/cover.jpg',
          },
        ],
      });

      expect(listing.photoUrl, expected);
      expect(listing.galleryUrls, [expected]);
    },
  );
}
