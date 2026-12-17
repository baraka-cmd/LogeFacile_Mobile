class Visit {
  const Visit({
    required this.id,
    required this.reference,
    required this.listingId,
    required this.tenantId,
    required this.ownerId,
    required this.status,
    this.requestedAt,
    this.requestedFor,
    this.proposedFor,
    this.proposedBy,
    this.scheduledAt,
    this.message,
    this.rejectionReason,
    this.cancellationReason,
    this.completedAt,
    this.cancelledAt,
    this.noShowBy,
    this.noShowReason,
    this.listingTitle = 'Logement',
    this.propertyType = 'apartment',
    this.neighborhood = '',
    this.monthlyRent,
    this.currency = 'USD',
    this.photoUrl,
    this.tenantName = '',
    this.tenantPhone,
    this.tenantAvatarUrl,
    this.ownerName = '',
    this.ownerPhone,
    this.ownerAvatarUrl,
    this.history = const [],
  });

  final int id;
  final String reference;
  final int listingId;
  final int tenantId;
  final int ownerId;
  final String status;
  final DateTime? requestedAt;
  final DateTime? requestedFor;
  final DateTime? proposedFor;
  final int? proposedBy;
  final DateTime? scheduledAt;
  final String? message;
  final String? rejectionReason;
  final String? cancellationReason;
  final DateTime? completedAt;
  final DateTime? cancelledAt;
  final String? noShowBy;
  final String? noShowReason;
  final String listingTitle;
  final String propertyType;
  final String neighborhood;
  final double? monthlyRent;
  final String currency;
  final String? photoUrl;
  final String tenantName;
  final String? tenantPhone;
  final String? tenantAvatarUrl;
  final String ownerName;
  final String? ownerPhone;
  final String? ownerAvatarUrl;
  final List<VisitHistoryEvent> history;

  DateTime? get displayDateTime => status == 'reschedule_pending'
      ? proposedFor ?? requestedFor
      : scheduledAt ?? proposedFor ?? requestedFor;

  bool get isToday {
    final date = displayDateTime?.toLocal();
    final now = DateTime.now();
    return date != null &&
        date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }

  bool get isUpcoming =>
      status == 'confirmed' &&
      scheduledAt != null &&
      scheduledAt!.isAfter(DateTime.now());

  String get statusLabel => switch (status) {
    'pending' => 'En attente',
    'awaiting_tenant_confirmation' => 'À confirmer',
    'reschedule_pending' => 'Créneau proposé',
    'confirmed' => 'Confirmée',
    'rejected' => 'Refusée',
    'cancelled' => 'Annulée',
    'completed' => 'Terminée',
    'no_show' => 'Non honorée',
    'expired' => 'Expirée',
    _ => status,
  };

  String get propertyTypeLabel => switch (propertyType) {
    'house' => 'Maison',
    'studio' => 'Studio',
    'villa' => 'Villa',
    _ => 'Appartement',
  };
}

class VisitHistoryEvent {
  const VisitHistoryEvent({
    required this.action,
    required this.status,
    required this.createdAt,
    this.actorName,
    this.reason,
    this.proposedFor,
  });

  final String action;
  final String status;
  final DateTime? createdAt;
  final String? actorName;
  final String? reason;
  final DateTime? proposedFor;

  String get label => switch (action) {
    'requested' => 'Demande envoyée',
    'owner_accepted' => 'Disponibilité acceptée',
    'confirmed' => 'Visite confirmée',
    'rejected' => 'Demande refusée',
    'time_proposed' => 'Nouveau créneau proposé',
    'cancelled' => 'Visite annulée',
    'completed' => 'Visite terminée',
    'no_show' => 'Visite non honorée',
    _ => 'Statut mis à jour',
  };
}
