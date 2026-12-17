import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/profile/data/models/profile_summary_model.dart';

void main() {
  group('ProfileSummaryModel', () {
    test('parses tenant counters without depending on loaded pages', () {
      final summary = ProfileSummaryModel.fromJson({
        'role': 'tenant',
        'activity': {
          'visits_total': 8,
          'visits_pending': 2,
          'favorites_total': 12,
          'notifications_unread': 3,
        },
      });

      expect(summary.isTenant, isTrue);
      expect(summary.visitsTotal, 8);
      expect(summary.visitsPending, 2);
      expect(summary.favoritesTotal, 12);
      expect(summary.notificationsUnread, 3);
      expect(summary.listingsTotal, 0);
    });

    test('parses owner counters without exposing tenant-only metrics', () {
      final summary = ProfileSummaryModel.fromJson({
        'role': 'owner',
        'activity': {
          'listings_total': 6,
          'visits_received': 14,
          'reviews_received': 9,
          'notifications_unread': 4,
        },
      });

      expect(summary.isOwner, isTrue);
      expect(summary.listingsTotal, 6);
      expect(summary.visitsReceived, 14);
      expect(summary.reviewsReceived, 9);
      expect(summary.favoritesTotal, 0);
    });

    test('rejects an unknown role instead of guessing a profile', () {
      expect(
        () => ProfileSummaryModel.fromJson({
          'role': 'admin',
          'activity': <String, dynamic>{},
        }),
        throwsFormatException,
      );
    });
  });
}
