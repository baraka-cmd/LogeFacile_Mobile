import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/admin/domain/entities/logefacile_admin.dart';

void main() {
  group('LogeFacileAdminDashboard.fromJson', () {
    test('parses the complete real-estate dashboard contract', () {
      final dashboard = LogeFacileAdminDashboard.fromJson({
        'period': {
          'key': '30d',
          'timezone': 'Africa/Kinshasa',
          'from': '2026-11-20T00:00:00+02:00',
          'to': '2026-12-19T23:59:59+02:00',
          'granularity': 'day',
        },
        'permissions': {
          'users': true,
          'listings': true,
          'visits': true,
          'reviews': false,
          'support': true,
        },
        'statistics': {
          'total_utilisateurs': '12',
          'total_proprietaires': 4,
          'total_locataires': 8,
          'total_annonces': 6,
          'annonces_publiees': 3,
          'logements_disponibles': 2,
          'logements_loues': 1,
          'annonces_retirees': 1,
          'annonces_brouillons': 1,
          'annonces_en_attente_moderation': 2,
          'annonces_signalees': 1,
        },
        'period_statistics': {
          'inscriptions': {'total': 5, 'proprietaires': 2, 'locataires': 3},
        },
        'attention': {'owners_pending_verification': 2, 'owners_verified': 4},
        'visits': {
          'created': 3,
          'by_status': {'pending': 2, 'confirmed': 1},
        },
        'reviews': {'publies': 2, 'signalements_ouverts': 1},
        'support': {'ouverts': 2, 'urgents': 1},
        'charts': {
          'inscriptions': [
            {
              'date': '2026-12-18',
              'total': 2,
              'proprietaires': 1,
              'locataires': 1,
            },
          ],
        },
        'distributions': {
          'quartiers': [
            {'label': 'Himbi', 'count': 4},
          ],
        },
        'recent_activity': {
          'data': [
            {
              'id': 'listing:9',
              'type': 'listing',
              'label': 'Nouvelle annonce créée',
              'occurred_at': '2026-12-19T08:00:00Z',
              'target': {'type': 'listing', 'id': 9},
            },
          ],
          'pagination': {
            'total': 11,
            'current_page': 1,
            'per_page': 10,
            'has_more': true,
          },
        },
        'unavailable_metrics': {
          'visits_disputed': 'visit_dispute_workflow_not_available',
        },
      });

      expect(dashboard.totalUsers, 12);
      expect(dashboard.totalOwners, 4);
      expect(dashboard.attention['owners_pending_verification'], 2);
      expect(dashboard.attention['owners_verified'], 4);
      expect(dashboard.draftListings, 1);
      expect(dashboard.pendingModerationListings, 2);
      expect(dashboard.flaggedListings, 1);
      expect(dashboard.periodKey, '30d');
      expect(dashboard.timezone, 'Africa/Kinshasa');
      expect(dashboard.periodFrom, '2026-11-20T00:00:00+02:00');
      expect(dashboard.periodTo, '2026-12-19T23:59:59+02:00');
      expect(dashboard.canView('visits'), isTrue);
      expect(dashboard.canView('reviews'), isFalse);
      expect(dashboard.charts['inscriptions']!.single['total'], 2);
      expect(dashboard.distributions['quartiers']!.single['label'], 'Himbi');
      expect(dashboard.recentActivity.single.targetType, 'listing');
      expect(dashboard.recentActivity.single.targetId, 9);
      expect(dashboard.hasMoreActivity, isTrue);
      expect(dashboard.activityPage, 1);
      expect(
        dashboard.unavailableMetrics['visits_disputed'],
        'visit_dispute_workflow_not_available',
      );
    });

    test('accepts absent optional groups and partial statistics', () {
      final dashboard = LogeFacileAdminDashboard.fromJson({
        'statistics': {'total_utilisateurs': 3},
      });

      expect(dashboard.totalUsers, 3);
      expect(dashboard.totalOwners, 0);
      expect(dashboard.canView('visits'), isFalse);
      expect(dashboard.charts, isEmpty);
      expect(dashboard.recentActivity, isEmpty);
      expect(dashboard.hasMoreActivity, isFalse);
    });

    test(
      'appends a subsequent activity page without losing dashboard data',
      () {
        final dashboard = LogeFacileAdminDashboard.fromJson({
          'statistics': {'total_utilisateurs': 3},
          'recent_activity': {
            'data': [
              {
                'id': 'user:1',
                'type': 'user',
                'label': 'Nouveau compte créé',
                'occurred_at': '2026-12-19T08:00:00Z',
                'target': {'type': 'user', 'id': 1},
              },
            ],
            'pagination': {'current_page': 1, 'has_more': true},
          },
        });

        final nextPage = dashboard.withRecentActivity(
          [
            ...dashboard.recentActivity,
            const AdminDashboardActivity(
              id: 'listing:2',
              type: 'listing',
              label: 'Nouvelle annonce créée',
              occurredAt: null,
              targetType: 'listing',
              targetId: 2,
            ),
          ],
          {'current_page': 2, 'has_more': false},
        );

        expect(nextPage.totalUsers, 3);
        expect(nextPage.recentActivity, hasLength(2));
        expect(nextPage.activityPage, 2);
        expect(nextPage.hasMoreActivity, isFalse);
      },
    );
  });
}
