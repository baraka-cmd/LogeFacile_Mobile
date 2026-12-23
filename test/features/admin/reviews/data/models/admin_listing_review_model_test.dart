import 'package:flutter_test/flutter_test.dart';

import 'package:logefacile/core/constants/api_constants.dart';
import 'package:logefacile/features/admin/reviews/data/models/admin_listing_review_model.dart';

void main() {
  group('AdminListingReviewModel', () {
    test('parses a rent value serialized as a decimal string', () {
      final review = AdminListingReviewModel.fromJson({
        'id': 43,
        'listing_id': 10,
        'rating': 4,
        'content': 'Bon séjour.',
        'publication_status': 'published',
        'listing': {'monthly_rent': '450.50'},
      });

      expect(review.monthlyRent, 450.5);
    });

    test('resolves relative review photo paths to the API host', () {
      final apiUri = Uri.parse(ApiConstants.baseUrl);
      final expected = apiUri
          .replace(path: '/storage/reviews/review-photo.jpg')
          .toString();
      final review = AdminListingReviewModel.fromJson({
        'id': 41,
        'listing_id': 8,
        'rating': 5,
        'content': 'Très bon logement.',
        'publication_status': 'published',
        'images': [
          {
            'id': 1,
            'position': 0,
            'available': true,
            'url': 'reviews/review-photo.jpg',
          },
        ],
      });

      expect(review.images.single.url, expected);
    });

    test(
      'parses review, listing, historical owner, photos and owner response',
      () {
        final review = AdminListingReviewModel.fromJson({
          'id': 41,
          'listing_id': 8,
          'rating': 2,
          'content': 'Le logement était sale.',
          'publication_status': 'published',
          'reports_count': 2,
          'open_reports_count': 1,
          'created_at': '2026-12-10T10:00:00Z',
          'tenant': {
            'id': 12,
            'name': 'Locataire A',
            'account_status': 'active',
            'created_at': '2026-01-02T10:00:00Z',
          },
          'owner': {
            'id': 5,
            'name': 'Ancien propriétaire',
            'account_status': 'suspended',
          },
          'listing': {
            'id': 8,
            'title': 'Maison Himbi',
            'neighborhood': 'Himbi',
            'property_type': 'house',
            'monthly_rent': 300,
            'currency': 'USD',
            'bedrooms': 3,
            'status': 'published',
            'availability_status': 'available',
          },
          'images': [
            {
              'id': 1,
              'position': 0,
              'available': true,
              'url': 'https://cdn.test/review.jpg',
            },
          ],
          'owner_response': {
            'content': 'Merci pour votre retour.',
            'owner_name': 'Ancien propriétaire',
            'created_at': '2026-12-11T10:00:00Z',
          },
        });

        expect(review.id, 41);
        expect(review.rating, 2);
        expect(review.reportsCount, 2);
        expect(review.openReportsCount, 1);
        expect(review.ownerId, 5);
        expect(review.ownerName, 'Ancien propriétaire');
        expect(review.tenantAccountStatus, 'active');
        expect(review.tenantCreatedAt, DateTime.parse('2026-01-02T10:00:00Z'));
        expect(review.ownerAccountStatus, 'suspended');
        expect(review.listingTitle, 'Maison Himbi');
        expect(review.images.single.available, isTrue);
        expect(review.ownerResponse?.content, 'Merci pour votre retour.');
      },
    );

    test('handles missing optional review relationships', () {
      final review = AdminListingReviewModel.fromJson({
        'id': 42,
        'listing_id': 9,
        'rating': 5,
        'content': 'Très bon logement.',
        'publication_status': 'published',
      });

      expect(review.tenantName, isNull);
      expect(review.ownerName, isNull);
      expect(review.images, isEmpty);
      expect(review.ownerResponse, isNull);
      expect(review.reports, isEmpty);
    });
  });

  group('AdminListingReviewReportModel', () {
    test('keeps report lifecycle and linked review context distinct', () {
      final report = AdminListingReviewReportModel.fromJson({
        'id': 7,
        'reason': 'insulting_content',
        'status': 'under_review',
        'details': 'Le contenu doit être examiné.',
        'created_at': '2026-12-12T09:00:00Z',
        'reporter': {'id': 4, 'name': 'Utilisateur B'},
        'review': {
          'id': 41,
          'rating': 2,
          'content_excerpt': 'Le logement était sale.',
          'publication_status': 'published',
          'tenant_name': 'Locataire A',
          'listing': {'title': 'Maison Himbi', 'neighborhood': 'Himbi'},
        },
      });

      expect(report.id, 7);
      expect(report.status, 'under_review');
      expect(report.reviewId, 41);
      expect(report.listingTitle, 'Maison Himbi');
      expect(report.reporterName, 'Utilisateur B');
    });
  });
}
