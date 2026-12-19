import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/support/domain/entities/support_ticket.dart';

void main() {
  SupportTicket ticketWithStatus(String status) => SupportTicket(
        id: 1,
        ticketNumber: 'LF-SUP-1',
        userId: 2,
        subject: 'Demande de support',
        description: 'Description',
        status: status,
      );

  test('user support recognizes administrative in-progress status', () {
    final ticket = ticketWithStatus('in_progress');

    expect(ticket.statusLabel, 'En cours de traitement');
    expect(ticket.isInProgress, isTrue);
    expect(ticket.isActive, isTrue);
  });

  test('user support recognizes waiting-for-user status', () {
    final ticket = ticketWithStatus('waiting_user');

    expect(ticket.statusLabel, 'En attente de votre réponse');
    expect(ticket.isWaitingUser, isTrue);
    expect(ticket.isActive, isTrue);
  });
}
