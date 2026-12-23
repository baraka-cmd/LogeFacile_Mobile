import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../data/messaging_repository.dart';
import '../../domain/entities/conversation.dart';

class MessagingProvider extends ChangeNotifier {
  MessagingProvider({MessagingRepository? repository})
    : _repository = repository ?? ApiMessagingRepository();

  final MessagingRepository _repository;
  final Uuid _uuid = const Uuid();

  List<Conversation> _conversations = [];
  List<Message> _messages = [];
  Conversation? _activeConversation;
  String? _error;
  String _searchQuery = '';
  String _messageSearchQuery = '';
  bool _isLoadingInbox = false;
  bool _isLoadingMoreInbox = false;
  bool _isLoadingMessages = false;
  bool _isLoadingOlderMessages = false;
  bool _isSearchingMessages = false;
  final Map<String, int> _sendsByConversation = {};
  bool _hasMoreInbox = true;
  bool _hasOlderMessages = false;
  bool _unreadOnly = false;
  bool _archived = false;
  int _inboxPage = 1;
  int? _nextBeforeId;
  int? _userId;
  String _userName = 'Moi';
  int _inboxRequest = 0;
  int _conversationRequest = 0;

  List<Conversation> get conversations => List.unmodifiable(_conversations);
  List<Message> get messages => List.unmodifiable(_messages);
  Conversation? get activeConversation => _activeConversation;
  String? get error => _error;
  String get searchQuery => _searchQuery;
  String get messageSearchQuery => _messageSearchQuery;
  bool get isLoadingInbox => _isLoadingInbox;
  bool get isLoadingMoreInbox => _isLoadingMoreInbox;
  bool get isLoadingMessages => _isLoadingMessages;
  bool get isLoadingOlderMessages => _isLoadingOlderMessages;
  bool get isSearchingMessages => _isSearchingMessages;
  bool get isSending {
    final uuid = _activeConversation?.uuid;
    return uuid != null && (_sendsByConversation[uuid] ?? 0) > 0;
  }

  bool get hasMoreInbox => _hasMoreInbox;
  bool get hasOlderMessages => _hasOlderMessages;
  bool get unreadOnly => _unreadOnly;
  bool get archived => _archived;
  int get totalUnreadCount => _conversations.fold(
    0,
    (total, conversation) => total + conversation.unreadCount,
  );

  void onAuthenticationChanged({
    required bool authenticated,
    int? userId,
    String? userName,
  }) {
    final userChanged = authenticated && userId != null && userId != _userId;
    if (!authenticated || userId == null || userChanged) {
      _clear();
    }
    _userId = authenticated ? userId : null;
    _userName = userName?.trim().isNotEmpty == true ? userName!.trim() : 'Moi';
    if (userChanged) unawaited(loadInbox());
  }

  Future<void> loadInbox({
    String? search,
    bool? unreadOnly,
    bool? archived,
    bool refresh = true,
  }) async {
    _searchQuery = search ?? _searchQuery;
    _unreadOnly = unreadOnly ?? _unreadOnly;
    _archived = archived ?? _archived;
    if (!refresh && (_isLoadingMoreInbox || !_hasMoreInbox)) return;
    final requestId = ++_inboxRequest;
    if (refresh) {
      _isLoadingInbox = true;
      _isLoadingMoreInbox = false;
      _inboxPage = 1;
      _hasMoreInbox = true;
      _error = null;
    } else {
      _isLoadingMoreInbox = true;
    }
    notifyListeners();

    try {
      final page = await _repository.getConversations(
        page: refresh ? 1 : _inboxPage + 1,
        search: _searchQuery,
        unreadOnly: _unreadOnly,
        archived: _archived,
      );
      if (requestId != _inboxRequest) return;
      _inboxPage = page.currentPage;
      _hasMoreInbox = page.currentPage < page.lastPage;
      _conversations = refresh
          ? page.items
          : [..._conversations, ...page.items];
      _error = null;
    } catch (error) {
      if (requestId == _inboxRequest) _error = _messageFor(error);
    } finally {
      if (requestId == _inboxRequest) {
        _isLoadingInbox = false;
        _isLoadingMoreInbox = false;
        notifyListeners();
      }
    }
  }

  Future<Conversation?> startConversation({
    int? listingId,
    int? visitId,
  }) async {
    final initiatingUserId = _userId;
    _error = null;
    try {
      final conversation = await _repository.startConversation(
        listingId: listingId,
        visitId: visitId,
      );
      if (initiatingUserId != null && initiatingUserId == _userId) {
        _upsertConversation(conversation);
      }
      return conversation;
    } catch (error) {
      if (initiatingUserId == _userId) {
        _error = _messageFor(error);
        notifyListeners();
      }
      return null;
    }
  }

  Future<bool> openConversation(String uuid) async {
    final requestId = ++_conversationRequest;
    _isLoadingMessages = true;
    _isLoadingOlderMessages = false;
    _isSearchingMessages = false;
    _messageSearchQuery = '';
    _activeConversation = null;
    _messages = [];
    _nextBeforeId = null;
    _hasOlderMessages = false;
    _error = null;
    notifyListeners();
    try {
      final conversation = await _repository.getConversation(uuid);
      if (requestId != _conversationRequest) return false;
      _activeConversation = conversation;
      final page = await _repository.getMessages(uuid);
      if (requestId != _conversationRequest) return false;
      _messages = page.items;
      _nextBeforeId = page.nextBeforeId;
      _hasOlderMessages = page.hasMore;
      var markedRead = false;
      try {
        await _repository.markRead(uuid);
        markedRead = true;
      } catch (error) {
        if (requestId == _conversationRequest) _error = _messageFor(error);
      }
      if (requestId != _conversationRequest) return false;
      _activeConversation = conversation.copyWith(
        unreadCount: markedRead ? 0 : conversation.unreadCount,
      );
      _upsertConversation(_activeConversation!);
      return true;
    } catch (error) {
      if (requestId == _conversationRequest) _error = _messageFor(error);
      return false;
    } finally {
      if (requestId == _conversationRequest) {
        _isLoadingMessages = false;
        notifyListeners();
      }
    }
  }

  Future<void> refreshMessages() async {
    final conversation = _activeConversation;
    if (conversation == null ||
        _isLoadingMessages ||
        _messageSearchQuery.isNotEmpty) {
      return;
    }
    final requestId = _conversationRequest;
    try {
      final page = await _repository.getMessages(conversation.uuid);
      if (!_isCurrentConversation(conversation.uuid, requestId)) return;
      final existingIds = _messages.map((message) => message.uuid).toSet();
      final incoming = page.items.where(
        (message) => !existingIds.contains(message.uuid),
      );
      _messages = [..._messages, ...incoming];
      await _repository.markRead(conversation.uuid);
      if (!_isCurrentConversation(conversation.uuid, requestId)) return;
      _activeConversation = conversation.copyWith(unreadCount: 0);
      _upsertConversation(_activeConversation!);
      notifyListeners();
    } catch (error) {
      if (_isCurrentConversation(conversation.uuid, requestId)) {
        _error = _messageFor(error);
        notifyListeners();
      }
    }
  }

  Future<void> loadOlderMessages() async {
    final conversation = _activeConversation;
    final beforeId = _nextBeforeId;
    if (conversation == null ||
        beforeId == null ||
        !_hasOlderMessages ||
        _isLoadingOlderMessages) {
      return;
    }
    _isLoadingOlderMessages = true;
    final requestId = _conversationRequest;
    notifyListeners();
    try {
      final page = await _repository.getMessages(
        conversation.uuid,
        beforeId: beforeId,
      );
      if (!_isCurrentConversation(conversation.uuid, requestId)) return;
      final existingIds = _messages.map((message) => message.uuid).toSet();
      _messages = [
        ...page.items.where((message) => !existingIds.contains(message.uuid)),
        ..._messages,
      ];
      _nextBeforeId = page.nextBeforeId;
      _hasOlderMessages = page.hasMore;
    } catch (error) {
      if (_isCurrentConversation(conversation.uuid, requestId)) {
        _error = _messageFor(error);
      }
    } finally {
      if (_isCurrentConversation(conversation.uuid, requestId)) {
        _isLoadingOlderMessages = false;
        notifyListeners();
      }
    }
  }

  Future<void> searchMessages(String query) async {
    final conversation = _activeConversation;
    if (conversation == null) return;
    final trimmed = query.trim();
    _messageSearchQuery = trimmed;
    if (trimmed.isEmpty) {
      await openConversation(conversation.uuid);
      return;
    }
    _isSearchingMessages = true;
    final requestId = _conversationRequest;
    _error = null;
    notifyListeners();
    try {
      final page = await _repository.getMessages(
        conversation.uuid,
        search: trimmed,
      );
      if (_isCurrentConversation(conversation.uuid, requestId) &&
          _messageSearchQuery == trimmed) {
        _messages = page.items;
        _hasOlderMessages = false;
        _nextBeforeId = null;
      }
    } catch (error) {
      if (_isCurrentConversation(conversation.uuid, requestId) &&
          _messageSearchQuery == trimmed) {
        _error = _messageFor(error);
      }
    } finally {
      if (_isCurrentConversation(conversation.uuid, requestId) &&
          _messageSearchQuery == trimmed) {
        _isSearchingMessages = false;
        notifyListeners();
      }
    }
  }

  Future<bool> sendMessage(String body, {Message? retry}) async {
    final conversation = _activeConversation;
    final trimmed = body.trim();
    if (conversation == null || trimmed.isEmpty || _userId == null) {
      return false;
    }
    final senderId = _userId!;

    final pending =
        retry ??
        Message.pending(
          uuid: _uuid.v4(),
          senderId: senderId,
          senderName: _userName,
          body: trimmed,
          idempotencyKey: _uuid.v4(),
          listingId: conversation.context?.listingId,
          visitId: conversation.context?.visitId,
        );
    if (retry == null) _messages = [..._messages, pending];
    _sendsByConversation.update(
      conversation.uuid,
      (count) => count + 1,
      ifAbsent: () => 1,
    );
    _error = null;
    notifyListeners();
    try {
      final sent = await _repository.sendMessage(
        conversation.uuid,
        body: pending.body,
        idempotencyKey: pending.idempotencyKey!,
        listingId: pending.listingId,
        visitId: pending.visitId,
      );
      final updatedConversation = conversation.copyWith(
        lastMessage: sent,
        lastMessageAt: sent.createdAt,
      );
      if (_userId == senderId) {
        _upsertConversation(updatedConversation);
      }
      if (_userId == senderId &&
          _activeConversation?.uuid == conversation.uuid) {
        _messages = _messages
            .map((message) => message.uuid == pending.uuid ? sent : message)
            .toList();
        _activeConversation = updatedConversation;
      }
      return true;
    } catch (error) {
      if (_userId == senderId &&
          _activeConversation?.uuid == conversation.uuid) {
        _error = _messageFor(error);
        _messages = _messages
            .map(
              (message) => message.uuid == pending.uuid
                  ? message.withLocalState(MessageLocalState.failed)
                  : message,
            )
            .toList();
      }
      return false;
    } finally {
      final remaining = (_sendsByConversation[conversation.uuid] ?? 1) - 1;
      if (remaining == 0) {
        _sendsByConversation.remove(conversation.uuid);
      } else {
        _sendsByConversation[conversation.uuid] = remaining;
      }
      notifyListeners();
    }
  }

  Future<bool> setArchived(Conversation conversation, bool archived) async {
    final actorId = _userId;
    try {
      await _repository.setArchived(conversation.uuid, archived);
      if (actorId != null && actorId == _userId) {
        _upsertConversation(conversation.copyWith(isArchived: archived));
      }
      return true;
    } catch (error) {
      if (actorId == _userId) {
        _error = _messageFor(error);
        notifyListeners();
      }
      return false;
    }
  }

  Future<bool> setMuted(Conversation conversation, bool muted) async {
    final actorId = _userId;
    try {
      await _repository.setMuted(conversation.uuid, muted);
      if (actorId != null && actorId == _userId) {
        _upsertConversation(conversation.copyWith(isMuted: muted));
      }
      return true;
    } catch (error) {
      if (actorId == _userId) {
        _error = _messageFor(error);
        notifyListeners();
      }
      return false;
    }
  }

  Future<void> sendContactEmail({
    required String subject,
    required String body,
  }) async {
    final conversation = _activeConversation;
    if (conversation == null) throw StateError('Aucune conversation active.');
    await _repository.sendContactEmail(
      conversation.uuid,
      subject: subject,
      body: body,
    );
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  void _upsertConversation(Conversation conversation) {
    final index = _conversations.indexWhere(
      (item) => item.uuid == conversation.uuid,
    );
    if (index < 0) {
      _conversations = [conversation, ..._conversations];
    } else {
      final updated = [..._conversations];
      updated[index] = conversation;
      _conversations = updated;
    }
  }

  bool _isCurrentConversation(String uuid, int requestId) =>
      _conversationRequest == requestId && _activeConversation?.uuid == uuid;

  String _messageFor(Object error) => error.toString();

  void _clear() {
    _conversations = [];
    _messages = [];
    _activeConversation = null;
    _error = null;
    _searchQuery = '';
    _messageSearchQuery = '';
    _isLoadingInbox = false;
    _isLoadingMoreInbox = false;
    _isLoadingMessages = false;
    _isLoadingOlderMessages = false;
    _isSearchingMessages = false;
    _hasMoreInbox = true;
    _hasOlderMessages = false;
    _unreadOnly = false;
    _archived = false;
    _inboxPage = 1;
    _nextBeforeId = null;
    _inboxRequest++;
    _conversationRequest++;
    notifyListeners();
  }
}
