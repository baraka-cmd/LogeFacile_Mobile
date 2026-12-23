import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:logefacile/features/shared/messaging/data/messaging_api.dart';
import 'package:logefacile/features/shared/messaging/data/messaging_repository.dart';
import 'package:logefacile/features/shared/messaging/domain/entities/conversation.dart';
import 'package:logefacile/features/shared/messaging/presentation/providers/messaging_provider.dart';

void main() {
  group('MessagingApi', () {
    test('builds the versioned inbox request and preserves filters', () async {
      late Uri requestUri;
      final api = MessagingApi(
        request: ({required method, required uri, body}) async {
          expect(method, 'GET');
          requestUri = uri;
          return http.Response(
            jsonEncode({
              'success': true,
              'data': [],
              'meta': {'current_page': 1, 'last_page': 1},
            }),
            200,
          );
        },
      );

      await api.getConversations(
        search: ' Jean ',
        unreadOnly: true,
        archived: true,
      );

      expect(requestUri.path, '/api/v1/conversations');
      expect(requestUri.queryParameters, {
        'page': '1',
        'per_page': '20',
        'search': 'Jean',
        'unread_only': '1',
        'archived': '1',
      });
    });

    test(
      'sends an idempotency key and reports API validation errors',
      () async {
        late Map<String, dynamic> sentBody;
        final api = MessagingApi(
          request: ({required method, required uri, body}) async {
            sentBody = body as Map<String, dynamic>;
            return http.Response(
              jsonEncode({
                'success': false,
                'message': 'Message invalide.',
                'errors': {
                  'body': ['Le message est requis.'],
                },
              }),
              422,
            );
          },
        );

        await expectLater(
          api.sendMessage(
            'conversation-uuid',
            body: 'Bonjour',
            idempotencyKey: 'b6dbd45b-008f-4f85-9953-d8ba45d92d20',
          ),
          throwsA(
            isA<MessagingApiException>().having(
              (error) => error.statusCode,
              'statusCode',
              422,
            ),
          ),
        );
        expect(
          sentBody['idempotency_key'],
          'b6dbd45b-008f-4f85-9953-d8ba45d92d20',
        );
      },
    );
  });

  group('MessagingProvider', () {
    test('retries a failed send with the same idempotency key', () async {
      final repository = _FakeMessagingRepository();
      final provider = MessagingProvider(repository: repository);
      provider.onAuthenticationChanged(
        authenticated: true,
        userId: 7,
        userName: 'Locataire',
      );

      expect(await provider.openConversation('conversation-uuid'), isTrue);
      expect(await provider.sendMessage('Bonjour'), isFalse);
      final failedMessage = provider.messages.single;
      expect(failedMessage.localState, MessageLocalState.failed);
      final originalKey = failedMessage.idempotencyKey;

      expect(
        await provider.sendMessage(failedMessage.body, retry: failedMessage),
        isTrue,
      );
      expect(repository.sentKeys, [originalKey, originalKey]);
      expect(provider.messages.single.localState, MessageLocalState.sent);
    });
  });
}

class _FakeMessagingRepository implements MessagingRepository {
  final List<String?> sentKeys = [];
  int _sendAttempts = 0;

  final Conversation _conversation = const Conversation(
    uuid: 'conversation-uuid',
    participant: ConversationParticipant(
      id: 8,
      name: 'Propriétaire',
      role: 'owner',
    ),
    unreadCount: 0,
    isArchived: false,
    isMuted: false,
  );

  @override
  Future<ConversationPage> getConversations({
    int page = 1,
    String? search,
    bool unreadOnly = false,
    bool archived = false,
  }) async =>
      ConversationPage(items: [_conversation], currentPage: 1, lastPage: 1);

  @override
  Future<Conversation> getConversation(String uuid) async => _conversation;

  @override
  Future<MessagePage> getMessages(
    String uuid, {
    int? beforeId,
    String? search,
  }) async => const MessagePage(items: [], nextBeforeId: null, hasMore: false);

  @override
  Future<void> markRead(String uuid) async {}

  @override
  Future<void> sendContactEmail(
    String uuid, {
    required String subject,
    required String body,
  }) async {}

  @override
  Future<Message> sendMessage(
    String uuid, {
    required String body,
    required String idempotencyKey,
    int? listingId,
    int? visitId,
  }) async {
    sentKeys.add(idempotencyKey);
    _sendAttempts++;
    if (_sendAttempts == 1) {
      throw const MessagingApiException('Réseau indisponible.');
    }
    return Message.fromJson({
      'id': 42,
      'uuid': 'server-message-uuid',
      'sender': {'id': 7, 'name': 'Locataire'},
      'body': body,
      'status': 'sent',
      'created_at': '2026-01-01T10:00:00Z',
    });
  }

  @override
  Future<void> setArchived(String uuid, bool archived) async {}

  @override
  Future<void> setMuted(String uuid, bool muted) async {}

  @override
  Future<Conversation> startConversation({
    int? listingId,
    int? visitId,
  }) async => _conversation;
}
