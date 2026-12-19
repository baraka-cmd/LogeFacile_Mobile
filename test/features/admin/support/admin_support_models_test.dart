import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/admin/domain/entities/admin_support.dart';

void main() {
  test('parses support statistics and keeps urgency independent from status', () {
    final stats = AdminSupportStats.fromJson({
      'total': 15,
      'open': 2,
      'in_progress': 4,
      'waiting_user': 3,
      'urgent': 5,
      'unassigned': 1,
      'unread_user_messages': 7,
    });

    expect(stats.total, 15);
    expect(stats.inProgress, 4);
    expect(stats.waitingUser, 3);
    expect(stats.urgent, 5);
    expect(stats.unassigned, 1);
    expect(stats.unreadUserMessages, 7);
  });

  test('parses ticket author listing visit messages and audit events', () {
    final ticket = AdminSupportTicket.fromJson({
      'id': 125,
      'ticket_number': 'SUP-20261219-ABC123',
      'user_id': 18,
      'annonce_id': 73,
      'subject': 'Problème concernant une visite',
      'description': 'Le propriétaire ne s’est pas présenté.',
      'category': 'visit_problem',
      'status': 'waiting_user',
      'priority': 'urgent',
      'user': {
        'id': 18,
        'name': 'Locataire',
        'account_type': 'tenant',
        'email': null,
      },
      'listing': {'id': 73, 'title': 'Appartement', 'neighborhood': 'Himbi'},
      'visit': {
        'id': 42,
        'reference': 'VIS-2026-0042',
        'status': 'confirmed',
        'scheduled_at': '2026-12-20T10:00:00Z',
      },
      'assigned_agent': {'id': 9, 'name': 'Agent support'},
      'messages': [
        {
          'id': 1,
          'ticket_id': 125,
          'user_id': 18,
          'sender_type': 'user',
          'sender_name': 'Locataire',
          'message': 'Voici les précisions.',
          'is_read': true,
          'created_at': '2026-12-19T10:00:00Z',
        },
      ],
      'events': [
        {
          'id': 7,
          'action': 'assign_support_ticket',
          'description': 'Affectation du ticket',
          'actor': 'Responsable',
          'old_data': {'assigned_to': null},
          'new_data': {'assigned_to': 9},
          'created_at': '2026-12-19T11:00:00Z',
        },
      ],
    });

    expect(ticket.ticketNumber, 'SUP-20261219-ABC123');
    expect(ticket.statusLabel, 'En attente utilisateur');
    expect(ticket.priorityLabel, 'Urgente');
    expect(ticket.authorName, 'Locataire');
    expect(ticket.visit?['reference'], 'VIS-2026-0042');
    expect(ticket.messages.single.message, 'Voici les précisions.');
    expect(ticket.events.single.action, 'assign_support_ticket');
    expect(ticket.events.single.newData?['assigned_to'], 9);
  });

  test('keeps empty optional collections safe', () {
    final ticket = AdminSupportTicket.fromJson({
      'id': 1,
      'ticket_number': 'SUP-1',
      'user_id': 2,
      'subject': 'Question',
      'description': 'Description',
      'category': 'other',
      'status': 'open',
      'priority': 'medium',
    });

    expect(ticket.messages, isEmpty);
    expect(ticket.events, isEmpty);
    expect(ticket.listing, isNull);
    expect(ticket.visit, isNull);
  });
}
