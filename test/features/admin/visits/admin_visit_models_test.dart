import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/admin/visits/data/models/admin_visit_model.dart';
import 'package:logefacile/features/admin/visits/data/models/visit_dispute_model.dart';
import 'package:logefacile/features/shared/visits/data/models/participant_visit_dispute_model.dart';

void main() {
  group('AdminVisitModel', () {
    test('parses business status, proposed and confirmed slots separately', () {
      final visit = AdminVisitModel.fromJson({
        'id': 42,
        'reference': 'VST-42',
        'status': 'confirmed',
        'requested_for': '2026-12-20T09:00:00Z',
        'proposed_for': '2026-12-21T10:00:00Z',
        'scheduled_at': '2026-12-21T10:00:00Z',
        'rejection_reason': null,
        'cancellation_reason': null,
        'no_show_reason': null,
        'listing': {'id': 9, 'title': 'Maison', 'neighborhood': 'Himbi'},
        'tenant': {'id': 3, 'name': 'Locataire', 'phone': null},
        'owner': {'id': 4, 'name': 'Propriétaire', 'phone': null},
        'history': [
          {
            'action': 'confirmed',
            'old_status': 'pending',
            'new_status': 'confirmed',
          },
        ],
        'disputes': [],
      });

      expect(visit.id, 42);
      expect(visit.status, 'confirmed');
      expect(visit.requestedFor, isNotNull);
      expect(visit.proposedFor, isNotNull);
      expect(visit.scheduledAt, isNotNull);
      expect(visit.listingTitle, 'Maison');
      expect(visit.history, hasLength(1));
    });

    test('accepts absent optional relations and timestamps', () {
      final visit = AdminVisitModel.fromJson({'id': 8, 'status': 'pending'});
      expect(visit.owner, isNull);
      expect(visit.tenant, isNull);
      expect(visit.scheduledAt, isNull);
      expect(visit.disputes, isEmpty);
    });

    test('parses a paginated server response and backend summary', () {
      final page = AdminVisitPage.fromJson({
        'data': [
          {'id': 1, 'reference': 'VST-1', 'status': 'pending'},
        ],
        'summary': {'total': 1, 'pending': 1},
        'pagination': {
          'current_page': 1,
          'last_page': 2,
          'total': 26,
          'per_page': 25,
        },
      });
      expect(page.visits, hasLength(1));
      expect(page.summary['pending'], 1);
      expect(page.total, 26);
      expect(page.lastPage, 2);
    });
  });

  group('ParticipantVisitDisputeModel', () {
    test('parses only participant-visible messages and evidence metadata', () {
      final dispute = ParticipantVisitDisputeModel.fromJson({
        'id': 3,
        'visit_id': 11,
        'category': 'completion_contested',
        'description': 'La déclaration de fin est contestée.',
        'status': 'awaiting_response',
        'messages': [
          {
            'id': 5,
            'message_type': 'request',
            'recipient_id': 21,
            'body': 'Expliquez les faits.',
          },
        ],
        'evidences': [
          {
            'id': 8,
            'original_name': 'preuve.pdf',
            'mime_type': 'application/pdf',
          },
        ],
      });
      expect(dispute.id, 3);
      expect(dispute.status, 'awaiting_response');
      expect(dispute.messages.single['recipient_id'], 21);
      expect(dispute.evidences.single['original_name'], 'preuve.pdf');
    });
  });

  group('VisitDisputeModel', () {
    test(
      'keeps dispute state independent from visit state and parses deadlines',
      () {
        final dispute = VisitDisputeModel.fromJson({
          'id': 7,
          'visit_id': 42,
          'visit_reference': 'VST-42',
          'category': 'completion_contested',
          'status': 'awaiting_response',
          'description': 'La fin de la visite est contestée.',
          'response_due_at': '2026-12-22T12:00:00Z',
          'is_overdue': true,
          'assignee': {'id': 10, 'name': 'Agent'},
          'escalated_to': 12,
          'escalated_to_name': 'Responsable',
        });
        expect(dispute.status, 'awaiting_response');
        expect(dispute.visitId, 42);
        expect(dispute.visitReference, 'VST-42');
        expect(dispute.assigneeName, 'Agent');
        expect(dispute.escalatedToId, 12);
        expect(dispute.escalatedToName, 'Responsable');
        expect(dispute.responseDueAt, isNotNull);
        expect(dispute.isOverdue, isTrue);
      },
    );

    test('parses detailed messages, evidence metadata and events', () {
      final dispute = VisitDisputeModel.fromJson({
        'id': 2,
        'visit_id': 5,
        'category': 'no_show_contested',
        'status': 'under_review',
        'description': 'Une absence est contestée.',
        'messages': [
          {'id': 1, 'message_type': 'request', 'body': 'Expliquez-vous.'},
        ],
        'evidences': [
          {'id': 3, 'original_name': 'preuve.png'},
        ],
        'events': [
          {'id': 4, 'event_type': 'opened'},
        ],
      });
      expect(dispute.messages, hasLength(1));
      expect(dispute.evidences.single['original_name'], 'preuve.png');
      expect(dispute.events.single['event_type'], 'opened');
    });
  });
}
