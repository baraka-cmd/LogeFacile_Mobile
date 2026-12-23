import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/core/constants/api_constants.dart';
import 'package:logefacile/features/admin/domain/entities/logefacile_admin.dart';

void main() {
  group('AdminListingSummary', () {
    test('resolves admin listing image paths for the configured API host', () {
      final apiUri = Uri.parse(ApiConstants.baseUrl);
      final expected = apiUri
          .replace(path: '/storage/annonces/demo/cover.jpg')
          .toString();
      final listing = AdminListingSummary.fromJson({
        'id': 12,
        'title': 'Maison à Himbi',
        'photo': {'url': 'annonces/demo/cover.jpg'},
        'photos': [
          {
            'id': 1,
            'url': 'annonces/demo/cover.jpg',
            'mime_type': 'image/jpeg',
            'position': 0,
          },
        ],
      });

      expect(listing.photoUrl, expected);
      expect(listing.photos.single.url, expected);
    });

    test('keeps publication availability and moderation independent', () {
      final listing = AdminListingSummary.fromJson({
        'id': 12,
        'title': 'Maison à Himbi',
        'description': 'Maison avec trois chambres.',
        'property_type': 'house',
        'neighborhood': 'Himbi',
        'province': 'Nord-Kivu',
        'city': 'Goma',
        'monthly_rent': 350,
        'currency': 'USD',
        'bedrooms': 3,
        'publication_status': 'published',
        'availability_status': 'available',
        'moderation_status': 'under_review',
        'lifecycle_status': 'archived',
        'archived_at': '2026-12-19T10:00:00Z',
        'moderation_reason': 'Une vérification est nécessaire.',
        'proprietaire': {
          'id': 8,
          'nom': 'Propriétaire test',
          'verification': {
            'status': 'approved',
            'identity_status': 'verified',
            'authority_status': 'verified',
          },
        },
        'visits': {'total': 4, 'pending': 1, 'confirmed': 2},
        'reviews': {'count': 3, 'average': 4.5},
        'reports_count': 2,
        'open_reports_count': 1,
      });

      expect(listing.status, 'published');
      expect(listing.availabilityStatus, 'available');
      expect(listing.moderationStatus, 'under_review');
      expect(listing.lifecycleStatus, 'archived');
      expect(listing.archivedAt, '2026-12-19T10:00:00Z');
      expect(listing.ownerVerificationStatus, 'approved');
      expect(listing.visitsTotal, 4);
      expect(listing.visitsConfirmed, 2);
      expect(listing.reviewsCount, 3);
      expect(listing.reviewsAverage, 4.5);
      expect(listing.reportsCount, 2);
      expect(listing.openReportsCount, 1);
    });
  });

  group('AdminListingReportsPage', () {
    test('parses report inbox pagination', () {
      final page = AdminListingReportsPage.fromJson({
        'data': [
          {
            'id': 5,
            'listing_id': 12,
            'reason_code': 'photos_mismatch',
            'status': 'open',
            'description': 'Les photos ne correspondent pas.',
          },
        ],
        'pagination': {'total': 25, 'current_page': 1, 'last_page': 2},
      });

      expect(page.items, hasLength(1));
      expect(page.total, 25);
      expect(page.currentPage, 1);
      expect(page.lastPage, 2);
      expect(page.hasMore, isTrue);
    });
  });

  group('AdminListingPage', () {
    test('parses server pagination and statistics', () {
      final page = AdminListingPage.fromJson({
        'data': [
          {
            'id': 1,
            'title': 'Studio',
            'description': '',
            'property_type': 'studio',
            'neighborhood': 'Himbi',
            'province': 'Nord-Kivu',
            'city': 'Goma',
            'monthly_rent': 100,
            'currency': 'USD',
            'bedrooms': 1,
            'status': 'draft',
            'availability_status': 'available',
            'moderation_status': 'pending',
            'visits': {},
            'reviews': {},
          },
        ],
        'statistics': {'total': 12, 'pending': 4, 'open_reports': 2},
        'pagination': {
          'total': 12,
          'current_page': 2,
          'last_page': 3,
          'has_more': true,
        },
      });

      expect(page.items, hasLength(1));
      expect(page.statistics['pending'], 4);
      expect(page.total, 12);
      expect(page.currentPage, 2);
      expect(page.lastPage, 3);
      expect(page.hasMore, isTrue);
    });
  });
}
