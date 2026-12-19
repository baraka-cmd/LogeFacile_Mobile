class AdminSupportStats {
  final int total;
  final int open;
  final int pending;
  final int inProgress;
  final int waitingUser;
  final int resolved;
  final int closed;
  final int reopened;
  final int urgent;
  final int unassigned;
  final int unreadUserMessages;

  const AdminSupportStats({
    this.total = 0,
    this.open = 0,
    this.pending = 0,
    this.inProgress = 0,
    this.waitingUser = 0,
    this.resolved = 0,
    this.closed = 0,
    this.reopened = 0,
    this.urgent = 0,
    this.unassigned = 0,
    this.unreadUserMessages = 0,
  });

  factory AdminSupportStats.fromJson(Map<String, dynamic> json) {
    int read(String key) => (json[key] as num?)?.toInt() ?? 0;
    return AdminSupportStats(
      total: read('total'),
      open: read('open'),
      pending: read('pending'),
      inProgress: read('in_progress'),
      waitingUser: read('waiting_user'),
      resolved: read('resolved'),
      closed: read('closed'),
      reopened: read('reopened'),
      urgent: read('urgent'),
      unassigned: read('unassigned'),
      unreadUserMessages: read('unread_user_messages'),
    );
  }
}

class AdminSupportAgent {
  final int id;
  final String name;
  final String email;
  final bool isActive;

  const AdminSupportAgent({
    required this.id,
    required this.name,
    required this.email,
    this.isActive = true,
  });

  factory AdminSupportAgent.fromJson(Map<String, dynamic> json) {
    return AdminSupportAgent(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name']?.toString() ?? 'Agent support',
      email: json['email']?.toString() ?? '',
      isActive: json['is_active'] == true,
    );
  }
}

class AdminSupportMessage {
  final int id;
  final int ticketId;
  final int? userId;
  final String senderType;
  final String senderName;
  final String message;
  final String? attachmentUrl;
  final bool isRead;
  final DateTime? createdAt;

  const AdminSupportMessage({
    required this.id,
    required this.ticketId,
    this.userId,
    required this.senderType,
    required this.senderName,
    required this.message,
    this.attachmentUrl,
    this.isRead = false,
    this.createdAt,
  });

  factory AdminSupportMessage.fromJson(Map<String, dynamic> json) {
    return AdminSupportMessage(
      id: (json['id'] as num?)?.toInt() ?? 0,
      ticketId: (json['ticket_id'] as num?)?.toInt() ?? 0,
      userId: (json['user_id'] as num?)?.toInt(),
      senderType: json['sender_type']?.toString() ?? 'user',
      senderName: json['sender_name']?.toString() ?? 'Utilisateur',
      message: json['message']?.toString() ?? '',
      attachmentUrl: json['attachment_url']?.toString(),
      isRead: json['is_read'] == true,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
    );
  }
}

class AdminSupportEvent {
  final int id;
  final String action;
  final String description;
  final String actor;
  final Map<String, dynamic>? oldData;
  final Map<String, dynamic>? newData;
  final DateTime? createdAt;

  const AdminSupportEvent({
    required this.id,
    required this.action,
    required this.description,
    required this.actor,
    this.oldData,
    this.newData,
    this.createdAt,
  });

  factory AdminSupportEvent.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic>? map(dynamic value) =>
        value is Map ? Map<String, dynamic>.from(value) : null;
    return AdminSupportEvent(
      id: (json['id'] as num?)?.toInt() ?? 0,
      action: json['action']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      actor: json['actor']?.toString() ?? 'Équipe support',
      oldData: map(json['old_data']),
      newData: map(json['new_data']),
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
    );
  }
}

class AdminSupportTicket {
  final int id;
  final String ticketNumber;
  final int userId;
  final int? annonceId;
  final String subject;
  final String description;
  final String category;
  final String status;
  final String priority;
  final Map<String, dynamic>? user;
  final Map<String, dynamic>? listing;
  final Map<String, dynamic>? visit;
  final Map<String, dynamic>? assignedAgent;
  final String? attachmentUrl;
  final DateTime? assignedAt;
  final DateTime? createdAt;
  final DateTime? lastActivityAt;
  final DateTime? resolvedAt;
  final DateTime? closedAt;
  final int unreadUserMessagesCount;
  final int messagesCount;
  final List<AdminSupportMessage> messages;
  final List<AdminSupportEvent> events;

  const AdminSupportTicket({
    required this.id,
    required this.ticketNumber,
    required this.userId,
    this.annonceId,
    required this.subject,
    required this.description,
    required this.category,
    required this.status,
    required this.priority,
    this.user,
    this.listing,
    this.visit,
    this.assignedAgent,
    this.attachmentUrl,
    this.assignedAt,
    this.createdAt,
    this.lastActivityAt,
    this.resolvedAt,
    this.closedAt,
    this.unreadUserMessagesCount = 0,
    this.messagesCount = 0,
    this.messages = const [],
    this.events = const [],
  });

  String get authorName => user?['name']?.toString() ?? 'Utilisateur';
  String get assignedAgentName =>
      assignedAgent?['name']?.toString() ?? 'Non affecté';
  String get categoryLabel => switch (category) {
    'listing_problem' => 'Annonce',
    'fraud_suspicion' => 'Suspicion de fraude',
    'owner_problem' => 'Propriétaire',
    'account_problem' => 'Compte',
    'favorite_problem' => 'Favoris',
    'visit_problem' => 'Visite',
    'technical_problem' => 'Technique',
    'order' => 'Ancienne demande commerciale · commande',
    'payment' => 'Ancienne demande commerciale · paiement',
    'delivery' => 'Ancienne demande commerciale · livraison',
    'product' => 'Ancienne demande commerciale · produit',
    'account' => 'Ancienne catégorie · compte',
    'technical' => 'Ancienne catégorie · technique',
    _ => 'Autre',
  };
  String get statusLabel => switch (status) {
    'open' => 'Ouvert',
    'pending' => 'En attente de traitement',
    'in_progress' => 'En cours',
    'waiting_user' => 'En attente utilisateur',
    'resolved' => 'Résolu',
    'closed' => 'Fermé',
    'reopened' => 'Rouvert',
    _ => status,
  };
  String get priorityLabel => switch (priority) {
    'urgent' => 'Urgente',
    'high' => 'Élevée',
    'medium' => 'Normale',
    'low' => 'Faible',
    _ => priority,
  };

  factory AdminSupportTicket.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic>? mapValue(dynamic value) =>
        value is Map ? Map<String, dynamic>.from(value) : null;
    final rawEvents = json['events'];
    final events = rawEvents is List
        ? rawEvents.whereType<Map>().map((item) => AdminSupportEvent.fromJson(
              Map<String, dynamic>.from(item),
            )).toList(growable: false)
        : const <AdminSupportEvent>[];
    final rawMessages = json['messages'];
    final messages = rawMessages is List
        ? rawMessages
            .whereType<Map>()
            .map((item) => AdminSupportMessage.fromJson(
                  Map<String, dynamic>.from(item),
                ))
            .toList(growable: false)
        : const <AdminSupportMessage>[];

    return AdminSupportTicket(
      id: (json['id'] as num?)?.toInt() ?? 0,
      ticketNumber: json['ticket_number']?.toString() ?? '',
      userId: (json['user_id'] as num?)?.toInt() ?? 0,
      annonceId: (json['annonce_id'] as num?)?.toInt(),
      subject: json['subject']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      category: json['category']?.toString() ?? 'other',
      status: json['status']?.toString() ?? 'open',
      priority: json['priority']?.toString() ?? 'medium',
      user: mapValue(json['user']),
      listing: mapValue(json['listing']),
      visit: mapValue(json['visit']),
      assignedAgent: mapValue(json['assigned_agent']),
      attachmentUrl: json['attachment_url']?.toString(),
      assignedAt: DateTime.tryParse(json['assigned_at']?.toString() ?? ''),
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
      lastActivityAt:
          DateTime.tryParse(json['last_activity_at']?.toString() ?? ''),
      resolvedAt: DateTime.tryParse(json['resolved_at']?.toString() ?? ''),
      closedAt: DateTime.tryParse(json['closed_at']?.toString() ?? ''),
      unreadUserMessagesCount:
          (json['unread_user_messages_count'] as num?)?.toInt() ?? 0,
      messagesCount: (json['messages_count'] as num?)?.toInt() ?? 0,
      messages: messages,
      events: events,
    );
  }
}
