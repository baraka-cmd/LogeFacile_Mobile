class ConversationParticipant {
  const ConversationParticipant({
    required this.id,
    required this.name,
    required this.role,
    this.avatar,
    this.phone,
    this.email,
  });

  final int id;
  final String name;
  final String role;
  final String? avatar;
  final String? phone;
  final String? email;

  factory ConversationParticipant.fromJson(Map<String, dynamic> json) {
    return ConversationParticipant(
      id: _asInt(json['id']),
      name: json['name'] as String? ?? 'Utilisateur',
      role: json['role'] as String? ?? '',
      avatar: json['avatar'] as String?,
      phone: json['phone'] as String?,
      email: json['email'] as String?,
    );
  }
}

class ConversationContext {
  const ConversationContext({
    this.listingId,
    this.title,
    this.visitId,
    this.visitReference,
  });

  final int? listingId;
  final String? title;
  final int? visitId;
  final String? visitReference;

  factory ConversationContext.fromJson(Map<String, dynamic>? json) {
    return ConversationContext(
      listingId: _asNullableInt(json?['listing_id']),
      title: json?['title'] as String?,
      visitId: _asNullableInt(json?['visit_id']),
      visitReference: json?['visit_reference'] as String?,
    );
  }
}

class Conversation {
  const Conversation({
    required this.uuid,
    required this.participant,
    required this.unreadCount,
    required this.isArchived,
    required this.isMuted,
    this.lastMessage,
    this.context,
    this.lastMessageAt,
  });

  final String uuid;
  final ConversationParticipant participant;
  final int unreadCount;
  final bool isArchived;
  final bool isMuted;
  final Message? lastMessage;
  final ConversationContext? context;
  final DateTime? lastMessageAt;

  Conversation copyWith({
    int? unreadCount,
    bool? isArchived,
    bool? isMuted,
    Message? lastMessage,
    DateTime? lastMessageAt,
  }) {
    return Conversation(
      uuid: uuid,
      participant: participant,
      unreadCount: unreadCount ?? this.unreadCount,
      isArchived: isArchived ?? this.isArchived,
      isMuted: isMuted ?? this.isMuted,
      lastMessage: lastMessage ?? this.lastMessage,
      context: context,
      lastMessageAt: lastMessageAt ?? this.lastMessageAt,
    );
  }

  factory Conversation.fromJson(Map<String, dynamic> json) {
    final participantJson = json['participant'];
    if (participantJson is! Map<String, dynamic>) {
      throw const FormatException(
        'Le participant de la conversation est absent.',
      );
    }

    final lastMessageJson = json['last_message'];
    final contextJson = json['context'];
    return Conversation(
      uuid: json['uuid'] as String? ?? '',
      participant: ConversationParticipant.fromJson(participantJson),
      unreadCount: _asInt(json['unread_count']),
      isArchived: json['is_archived'] == true,
      isMuted: json['is_muted'] == true,
      lastMessage: lastMessageJson is Map<String, dynamic>
          ? Message.fromJson(lastMessageJson)
          : null,
      context: contextJson is Map<String, dynamic>
          ? ConversationContext.fromJson(contextJson)
          : null,
      lastMessageAt: DateTime.tryParse(
        json['last_message_at'] as String? ?? '',
      ),
    );
  }
}

class Message {
  const Message({
    required this.id,
    required this.uuid,
    required this.senderId,
    required this.senderName,
    required this.body,
    required this.status,
    required this.createdAt,
    this.senderAvatar,
    this.senderRole,
    this.listingId,
    this.visitId,
    this.localState = MessageLocalState.sent,
    this.idempotencyKey,
  });

  final int id;
  final String uuid;
  final int senderId;
  final String senderName;
  final String? senderAvatar;
  final String? senderRole;
  final String body;
  final String status;
  final int? listingId;
  final int? visitId;
  final DateTime? createdAt;
  final MessageLocalState localState;
  final String? idempotencyKey;

  bool get isRead => status == 'read';

  Message withLocalState(MessageLocalState state) => Message(
    id: id,
    uuid: uuid,
    senderId: senderId,
    senderName: senderName,
    senderAvatar: senderAvatar,
    senderRole: senderRole,
    body: body,
    status: status,
    listingId: listingId,
    visitId: visitId,
    createdAt: createdAt,
    localState: state,
    idempotencyKey: idempotencyKey,
  );

  factory Message.fromJson(Map<String, dynamic> json) {
    final sender = json['sender'];
    final senderJson = sender is Map<String, dynamic> ? sender : const {};
    return Message(
      id: _asInt(json['id']),
      uuid: json['uuid'] as String? ?? '',
      senderId: _asInt(senderJson['id']),
      senderName: senderJson['name'] as String? ?? 'Utilisateur',
      senderAvatar:
          (senderJson['avatar_url'] ?? senderJson['avatar']) as String?,
      senderRole: senderJson['role'] as String?,
      body: json['body'] as String? ?? '',
      status: json['status'] as String? ?? 'sent',
      listingId: _asNullableInt(json['listing_id']),
      visitId: _asNullableInt(json['visit_id']),
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
    );
  }

  factory Message.pending({
    required String uuid,
    required int senderId,
    required String senderName,
    required String body,
    required String idempotencyKey,
    int? listingId,
    int? visitId,
  }) {
    return Message(
      id: -DateTime.now().microsecondsSinceEpoch,
      uuid: uuid,
      senderId: senderId,
      senderName: senderName,
      body: body,
      status: 'sending',
      listingId: listingId,
      visitId: visitId,
      createdAt: DateTime.now(),
      localState: MessageLocalState.sending,
      idempotencyKey: idempotencyKey,
    );
  }
}

enum MessageLocalState { sent, sending, failed }

int _asInt(dynamic value) {
  if (value is int) return value;
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

int? _asNullableInt(dynamic value) {
  if (value == null) return null;
  return _asInt(value);
}
