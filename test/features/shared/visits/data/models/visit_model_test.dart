import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/core/constants/api_constants.dart';
import 'package:logefacile/features/shared/visits/data/models/visit_model.dart';

void main() {
  test(
    'visit model maps participant, listing, and chronological history data',
    () {
      final visit = VisitModel.fromJson({
        'id': 42,
        'reference': 'VST-20261216-ABC123',
        'listing_id': 9,
        'tenant_id': 4,
        'owner_id': 2,
        'status': 'reschedule_pending',
        'requested_at': '2026-12-10T09:00:00Z',
        'requested_for': '2026-12-18T12:00:00Z',
        'proposed_for': '2026-12-19T13:30:00Z',
        'proposed_by': 2,
        'proposed_by_name': 'Jean K.',
        'active_scheduled_at': '2026-12-19T13:30:00Z',
        'next_action_by': 'tenant',
        'permissions': {
          'can_confirm': true,
          'can_decline_proposal': true,
          'can_propose_time': true,
        },
        'listing': {
          'title': 'Maison Himbi',
          'property_type': 'house',
          'neighborhood': 'Himbi',
          'monthly_rent': 250,
          'currency': 'USD',
          'photo_url': 'https://example.test/maison.jpg',
          'bedrooms': 3,
          'availability_status': 'available',
        },
        'tenant': {'name': 'Aline M.', 'phone': '+243810000000'},
        'owner': {'name': 'Jean K.', 'phone': '+243820000000'},
        'history': [
          {
            'action': 'requested',
            'new_status': 'pending',
            'created_at': '2026-12-10T09:00:00Z',
            'actor_name': 'Aline M.',
          },
          {
            'action': 'time_proposed',
            'new_status': 'reschedule_pending',
            'created_at': '2026-12-11T09:00:00Z',
            'reason': 'Available uniquement le lendemain.',
            'metadata': {
              'proposed_for': '2026-12-19T13:30:00Z',
              'previous_scheduled_at': '2026-12-18T12:00:00Z',
            },
          },
        ],
      });

      expect(visit.id, 42);
      expect(visit.reference, 'VST-20261216-ABC123');
      expect(visit.listingTitle, 'Maison Himbi');
      expect(visit.propertyTypeLabel, 'Maison');
      expect(visit.photoUrl, 'https://example.test/maison.jpg');
      expect(visit.tenantName, 'Aline M.');
      expect(visit.ownerPhone, '+243820000000');
      expect(visit.proposedFor, DateTime.parse('2026-12-19T13:30:00Z'));
      expect(visit.activeScheduledAt, visit.proposedFor);
      expect(visit.nextActionBy, 'tenant');
      expect(visit.proposedByName, 'Jean K.');
      expect(visit.permissions['can_confirm'], isTrue);
      expect(visit.permissions['can_decline_proposal'], isTrue);
      expect(visit.bedrooms, 3);
      expect(visit.availabilityStatus, 'available');
      expect(visit.history, hasLength(2));
      expect(visit.history.last.label, 'Nouveau créneau proposé');
      expect(visit.history.last.proposedFor, visit.proposedFor);
      expect(
        visit.history.last.previousScheduledAt,
        DateTime.parse('2026-12-18T12:00:00Z'),
      );
      expect(visit.statusLabel, 'Créneau proposé');
    },
  );

  test('visit listing photo accepts both API image payload shapes', () {
    final expected = Uri.parse(
      ApiConstants.baseUrl,
    ).replace(path: '/storage/annonces/maison.jpg').toString();
    final fromLegacyField = VisitModel.fromJson({
      'id': 1,
      'reference': 'VST-1',
      'listing_id': 9,
      'tenant_id': 4,
      'owner_id': 2,
      'status': 'pending',
      'listing': {
        'photo_url': 'http://localhost:8000/storage/annonces/maison.jpg',
      },
    });
    final fromNestedPhoto = VisitModel.fromJson({
      'id': 2,
      'reference': 'VST-2',
      'listing_id': 9,
      'tenant_id': 4,
      'owner_id': 2,
      'status': 'pending',
      'listing': {
        'photo': {'url': 'http://localhost:8000/storage/annonces/maison.jpg'},
      },
    });

    expect(fromLegacyField.photoUrl, expected);
    expect(fromNestedPhoto.photoUrl, expected);
  });
}
