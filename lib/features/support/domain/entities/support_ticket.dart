// ============================================
// ENTITÉ SUPPORT TICKET (DOMAINE) - VERSION PREMIUM
// ============================================
// Représente un ticket de support client.
// Adapté à la table support_tickets existante.
// Design ShopPro.
// ============================================

import '../../../../core/constants/app_color_values.dart';

class SupportTicket {
  final int id;
  final String ticketNumber;
  final int userId;
  final int? orderId;
  final int? annonceId;
  final String subject;
  final String description;
  final String category;
  final String priority;
  final String status;
  final int? assignedTo;
  final DateTime? resolvedAt;
  final DateTime? closedAt;
  final DateTime? lastReplyAt;
  final String? lastMessagePreview;
  final String? lastMessageSenderLabel;
  final int? satisfactionRating;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const SupportTicket({
    required this.id,
    required this.ticketNumber,
    required this.userId,
    this.orderId,
    this.annonceId,
    required this.subject,
    required this.description,
    this.category = 'other',
    this.priority = 'medium',
    this.status = 'open',
    this.assignedTo,
    this.resolvedAt,
    this.closedAt,
    this.lastReplyAt,
    this.lastMessagePreview,
    this.lastMessageSenderLabel,
    this.satisfactionRating,
    this.createdAt,
    this.updatedAt,
  });

  // ============================================
  // LABELS
  // ============================================

  /// Label de la catégorie
  String get categoryLabel {
    switch (category) {
      case 'listing_problem':
        return 'Problème avec une annonce';
      case 'fraud_suspicion':
        return 'Suspicion d’arnaque';
      case 'owner_problem':
        return 'Problème avec un propriétaire ou un locataire';
      case 'visit_problem':
        return 'Problème concernant une visite';
      case 'account_problem':
        return 'Compte';
      case 'favorite_problem':
        return 'Favoris';
      case 'technical_problem':
        return 'Technique';
      case 'order':
        return 'Ancienne demande commerciale · commande';
      case 'payment':
        return 'Ancienne demande commerciale · paiement';
      case 'delivery':
        return 'Ancienne demande commerciale · livraison';
      case 'product':
        return 'Ancienne demande commerciale · produit';
      case 'account':
        return 'Ancienne catégorie · compte';
      case 'technical':
        return 'Ancienne catégorie · technique';
      case 'other':
        return 'Autre';
      default:
        return 'Autre';
    }
  }

  /// Label du statut
  String get statusLabel {
    switch (status) {
      case 'open':
        return 'Ouvert';
      case 'pending':
        return 'En attente';
      case 'in_progress':
        return 'En cours de traitement';
      case 'waiting_user':
        return 'En attente de votre réponse';
      case 'resolved':
        return 'Résolu';
      case 'closed':
        return 'Fermé';
      case 'reopened':
        return 'Rouvert';
      default:
        return 'Ouvert';
    }
  }

  /// Label de la priorité
  String get priorityLabel {
    switch (priority) {
      case 'low':
        return 'Basse';
      case 'medium':
        return 'Moyenne';
      case 'high':
        return 'Haute';
      case 'urgent':
        return 'Urgente';
      default:
        return 'Moyenne';
    }
  }

  // ============================================
  // COULEURS (HEX)
  // ============================================

  /// Couleur du statut
  int get statusColorHex {
    switch (status) {
      case 'open':
        return AppColorValues.textSecondary;
      case 'pending':
      case 'in_progress':
      case 'waiting_user':
        return AppColorValues.accent;
      case 'resolved':
        return AppColorValues.textSecondary;
      case 'closed':
        return AppColorValues.textMuted;
      case 'reopened':
        return AppColorValues.textSecondary;
      default:
        return AppColorValues.textMuted;
    }
  }

  /// Couleur de la priorité
  int get priorityColorHex {
    switch (priority) {
      case 'low':
        return 0xFF68756F; // Gris
      case 'medium':
        return AppColorValues.textSecondary;
      case 'high':
        return AppColorValues.accent;
      case 'urgent':
        return AppColorValues.danger;
      default:
        return 0xFF68756F;
    }
  }

  // ============================================
  // ÉTATS
  // ============================================

  /// Le ticket est-il ouvert ?
  bool get isOpen => status == 'open';

  /// Le ticket est-il en attente ?
  bool get isPending => status == 'pending';

  /// Le ticket est-il en cours de traitement ?
  bool get isInProgress => status == 'in_progress';

  /// Le ticket attend-il une réponse du demandeur ?
  bool get isWaitingUser => status == 'waiting_user';

  /// Le ticket est-il résolu ?
  bool get isResolved => status == 'resolved';

  /// Le ticket est-il fermé ?
  bool get isClosed => status == 'closed';

  /// Le ticket est-il rouvert ?
  bool get isReopened => status == 'reopened';

  /// Le ticket est-il actif ?
  bool get isActive =>
      status == 'open' ||
      status == 'pending' ||
      status == 'in_progress' ||
      status == 'waiting_user' ||
      status == 'reopened';

  // ============================================
  // VALIDATION
  // ============================================

  /// Le ticket a-t-il des données valides ?
  bool get isValid {
    return id > 0 &&
        ticketNumber.isNotEmpty &&
        subject.isNotEmpty &&
        description.isNotEmpty;
  }

  /// Le ticket a-t-il une commande liée ?
  bool get hasOrder => orderId != null;

  /// Le ticket a-t-il une note de satisfaction ?
  bool get hasSatisfactionRating => satisfactionRating != null;

  // ============================================
  // FORMATAGE
  // ============================================

  /// Date relative
  String get relativeTime {
    final now = DateTime.now();
    final difference = now.difference(createdAt ?? now);

    if (difference.inDays > 365) {
      return '${(difference.inDays / 365).floor()} an(s)';
    }
    if (difference.inDays > 30) {
      return '${(difference.inDays / 30).floor()} mois';
    }
    if (difference.inDays > 0) {
      return '${difference.inDays} jour(s)';
    }
    if (difference.inHours > 0) {
      return '${difference.inHours} heure(s)';
    }
    if (difference.inMinutes > 0) {
      return '${difference.inMinutes} min';
    }
    return 'À l\'instant';
  }

  // ============================================
  // MÉTHODES
  // ============================================

  /// Copier avec modifications
  SupportTicket copyWith({
    int? id,
    String? ticketNumber,
    int? userId,
    int? orderId,
    int? annonceId,
    String? subject,
    String? description,
    String? category,
    String? priority,
    String? status,
    int? assignedTo,
    DateTime? resolvedAt,
    DateTime? closedAt,
    DateTime? lastReplyAt,
    String? lastMessagePreview,
    String? lastMessageSenderLabel,
    int? satisfactionRating,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return SupportTicket(
      id: id ?? this.id,
      ticketNumber: ticketNumber ?? this.ticketNumber,
      userId: userId ?? this.userId,
      orderId: orderId ?? this.orderId,
      annonceId: annonceId ?? this.annonceId,
      subject: subject ?? this.subject,
      description: description ?? this.description,
      category: category ?? this.category,
      priority: priority ?? this.priority,
      status: status ?? this.status,
      assignedTo: assignedTo ?? this.assignedTo,
      resolvedAt: resolvedAt ?? this.resolvedAt,
      closedAt: closedAt ?? this.closedAt,
      lastReplyAt: lastReplyAt ?? this.lastReplyAt,
      lastMessagePreview: lastMessagePreview ?? this.lastMessagePreview,
      lastMessageSenderLabel: lastMessageSenderLabel ?? this.lastMessageSenderLabel,
      satisfactionRating: satisfactionRating ?? this.satisfactionRating,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  // ============================================
  // JSON
  // ============================================

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'ticket_number': ticketNumber,
      'user_id': userId,
      'order_id': orderId,
      'annonce_id': annonceId,
      'subject': subject,
      'description': description,
      'category': category,
      'priority': priority,
      'status': status,
      'assigned_to': assignedTo,
      'resolved_at': resolvedAt?.toIso8601String(),
      'closed_at': closedAt?.toIso8601String(),
      'last_reply_at': lastReplyAt?.toIso8601String(),
      'last_message': lastMessagePreview == null ? null : {
        'message': lastMessagePreview,
        'sender_label': lastMessageSenderLabel,
      },
      'satisfaction_rating': satisfactionRating,
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }

  factory SupportTicket.fromJson(Map<String, dynamic> json) {
    final rawLastMessage = json['last_message'];
    final lastMessage = rawLastMessage is Map
        ? Map<String, dynamic>.from(rawLastMessage)
        : const <String, dynamic>{};
    return SupportTicket(
      id: json['id'] as int? ?? 0,
      ticketNumber: json['ticket_number'] as String? ?? '',
      userId: json['user_id'] as int? ?? 0,
      orderId: json['order_id'] as int?,
      annonceId: json['annonce_id'] as int?,
      subject: json['subject'] as String? ?? '',
      description: json['description'] as String? ?? '',
      category: json['category'] as String? ?? 'other',
      priority: json['priority'] as String? ?? 'medium',
      status: json['status'] as String? ?? 'open',
      assignedTo: json['assigned_to'] as int?,
      resolvedAt: DateTime.tryParse(json['resolved_at'] as String? ?? ''),
      closedAt: DateTime.tryParse(json['closed_at'] as String? ?? ''),
      lastReplyAt: DateTime.tryParse(json['last_reply_at'] as String? ?? ''),
      lastMessagePreview: lastMessage['message'] as String?,
      lastMessageSenderLabel: lastMessage['sender_label'] as String?,
      satisfactionRating: json['satisfaction_rating'] as int?,
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
      updatedAt: DateTime.tryParse(json['updated_at'] as String? ?? ''),
    );
  }

  // ============================================
  // TOSTRING
  // ============================================

  @override
  String toString() {
    return 'SupportTicket(id: $id, number: $ticketNumber, '
        'status: $statusLabel, category: $categoryLabel, '
        'priority: $priorityLabel)';
  }
}
