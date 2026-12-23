import '../domain/entities/conversation.dart';
import 'messaging_api.dart';

class ConversationPage {
  const ConversationPage({
    required this.items,
    required this.currentPage,
    required this.lastPage,
  });

  final List<Conversation> items;
  final int currentPage;
  final int lastPage;
}

class MessagePage {
  const MessagePage({
    required this.items,
    required this.nextBeforeId,
    required this.hasMore,
  });

  final List<Message> items;
  final int? nextBeforeId;
  final bool hasMore;
}

abstract interface class MessagingRepository {
  Future<ConversationPage> getConversations({
    int page = 1,
    String? search,
    bool unreadOnly = false,
    bool archived = false,
  });

  Future<Conversation> startConversation({int? listingId, int? visitId});
  Future<Conversation> getConversation(String uuid);
  Future<MessagePage> getMessages(String uuid, {int? beforeId, String? search});
  Future<Message> sendMessage(
    String uuid, {
    required String body,
    required String idempotencyKey,
    int? listingId,
    int? visitId,
  });
  Future<void> markRead(String uuid);
  Future<void> setArchived(String uuid, bool archived);
  Future<void> setMuted(String uuid, bool muted);
  Future<void> sendContactEmail(
    String uuid, {
    required String subject,
    required String body,
  });
}

class ApiMessagingRepository implements MessagingRepository {
  ApiMessagingRepository({MessagingApi? api}) : _api = api ?? MessagingApi();

  final MessagingApi _api;

  @override
  Future<ConversationPage> getConversations({
    int page = 1,
    String? search,
    bool unreadOnly = false,
    bool archived = false,
  }) async {
    final response = await _api.getConversations(
      page: page,
      search: search,
      unreadOnly: unreadOnly,
      archived: archived,
    );
    final data = response['data'];
    if (data is! List) {
      throw const FormatException('La liste de conversations est invalide.');
    }
    final meta = response['meta'] as Map<String, dynamic>? ?? const {};
    return ConversationPage(
      items: data
          .whereType<Map<String, dynamic>>()
          .map(Conversation.fromJson)
          .toList(),
      currentPage: _asInt(meta['current_page'], 1),
      lastPage: _asInt(meta['last_page'], 1),
    );
  }

  @override
  Future<Conversation> startConversation({int? listingId, int? visitId}) async {
    final response = await _api.startConversation(
      listingId: listingId,
      visitId: visitId,
    );
    return _conversationData(response);
  }

  @override
  Future<Conversation> getConversation(String uuid) async =>
      _conversationData(await _api.getConversation(uuid));

  @override
  Future<MessagePage> getMessages(
    String uuid, {
    int? beforeId,
    String? search,
  }) async {
    final response = await _api.getMessages(
      uuid,
      beforeId: beforeId,
      search: search,
    );
    final data = response['data'];
    if (data is! List) {
      throw const FormatException('La liste de messages est invalide.');
    }
    final meta = response['meta'] as Map<String, dynamic>? ?? const {};
    return MessagePage(
      items: data
          .whereType<Map<String, dynamic>>()
          .map(Message.fromJson)
          .toList(),
      nextBeforeId: _asNullableInt(meta['next_before_id']),
      hasMore: meta['has_more'] == true,
    );
  }

  @override
  Future<Message> sendMessage(
    String uuid, {
    required String body,
    required String idempotencyKey,
    int? listingId,
    int? visitId,
  }) async {
    final response = await _api.sendMessage(
      uuid,
      body: body,
      idempotencyKey: idempotencyKey,
      listingId: listingId,
      visitId: visitId,
    );
    final data = response['data'];
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Le message envoyé est invalide.');
    }
    return Message.fromJson(data);
  }

  @override
  Future<void> markRead(String uuid) async {
    await _api.markRead(uuid);
  }

  @override
  Future<void> setArchived(String uuid, bool archived) async {
    await _api.setArchived(uuid, archived: archived);
  }

  @override
  Future<void> setMuted(String uuid, bool muted) async {
    await _api.setMuted(uuid, muted: muted);
  }

  @override
  Future<void> sendContactEmail(
    String uuid, {
    required String subject,
    required String body,
  }) async {
    await _api.sendContactEmail(uuid, subject: subject, body: body);
  }

  Conversation _conversationData(Map<String, dynamic> response) {
    final data = response['data'];
    if (data is! Map<String, dynamic>) {
      throw const FormatException('La conversation est invalide.');
    }
    return Conversation.fromJson(data);
  }
}

int _asInt(dynamic value, [int fallback = 0]) =>
    value is int ? value : int.tryParse(value?.toString() ?? '') ?? fallback;

int? _asNullableInt(dynamic value) {
  if (value == null) return null;
  return _asInt(value);
}
