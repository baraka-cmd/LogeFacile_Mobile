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
    this.proposedByName,
    this.scheduledAt,
    this.activeScheduledAt,
    this.nextActionBy = 'none',
    this.message,
    this.rejectionReason,
    this.cancellationReason,
    this.completedAt,
    this.cancelledAt,
    this.noShowBy,
    this.noShowReason,
    this.noShowReportedBy,
    this.listingTitle = 'Logement',
    this.propertyType = 'apartment',
    this.neighborhood = '',
    this.monthlyRent,
    this.currency = 'USD',
    this.photoUrl,
    this.availabilityStatus,
    this.bedrooms,
    this.tenantName = '',
    this.tenantPhone,
    this.tenantAvatarUrl,
    this.ownerName = '',
    this.ownerPhone,
    this.ownerAvatarUrl,
    this.history = const [],
    this.permissions = const {},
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
  final String? proposedByName;
  final DateTime? scheduledAt;
  final DateTime? activeScheduledAt;
  final String nextActionBy;
  final String? message;
  final String? rejectionReason;
  final String? cancellationReason;
  final DateTime? completedAt;
  final DateTime? cancelledAt;
  final String? noShowBy;
  final String? noShowReason;
  final int? noShowReportedBy;
  final String listingTitle;
  final String propertyType;
  final String neighborhood;
  final double? monthlyRent;
  final String currency;
  final String? photoUrl;
  final String? availabilityStatus;
  final int? bedrooms;
  final String tenantName;
  final String? tenantPhone;
  final String? tenantAvatarUrl;
  final String ownerName;
  final String? ownerPhone;
  final String? ownerAvatarUrl;
  final List<VisitHistoryEvent> history;
  final Map<String, bool> permissions;

  DateTime? get displayDateTime => activeScheduledAt ?? switch (status) {
    'awaiting_tenant_confirmation' || 'reschedule_pending' => proposedFor,
    'confirmed' || 'completed' || 'no_show' => scheduledAt,
    _ => requestedFor,
  };

  bool get isToday {
    final date = displayDateTime?.toLocal();
    final now = DateTime.now();
    return status == 'confirmed' && date != null &&
        date.year == now.year && date.month == now.month && date.day == now.day;
  }

  bool get isUpcoming => status == 'confirmed' &&
      scheduledAt != null && scheduledAt!.isAfter(DateTime.now());

  bool get needsOwnerAction => nextActionBy == 'owner';
  bool get needsTenantAction => nextActionBy == 'tenant';

  String statusLabelFor({required bool ownerMode}) => switch (status) {
    'pending' => ownerMode ? 'Nouvelle demande' : 'En attente du propriétaire',
    'awaiting_tenant_confirmation' => ownerMode ? 'En attente du locataire' : 'À confirmer par vous',
    'reschedule_pending' => nextActionBy == (ownerMode ? 'owner' : 'tenant')
        ? 'Créneau à examiner'
        : 'En attente de réponse',
    'confirmed' => 'Visite confirmée',
    'rejected' => 'Demande refusée',
    'cancelled' => 'Visite annulée',
    'completed' => 'Visite terminée',
    'no_show' => 'Absence constatée',
    'expired' => 'Demande expirée',
    _ => status,
  };

  String get statusLabel => switch (status) {
    'pending' => 'En attente de réponse',
    'awaiting_tenant_confirmation' => 'En attente de confirmation',
    'reschedule_pending' => 'Créneau proposé',
    'confirmed' => 'Visite confirmée',
    'rejected' => 'Demande refusée',
    'cancelled' => 'Visite annulée',
    'completed' => 'Visite terminée',
    'no_show' => 'Absence constatée',
    'expired' => 'Demande expirée',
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
    this.previousScheduledAt,
    this.oldStatus,
    this.metadata = const {},
  });

  final String action;
  final String status;
  final String? oldStatus;
  final DateTime? createdAt;
  final String? actorName;
  final String? reason;
  final DateTime? proposedFor;
  final DateTime? previousScheduledAt;
  final Map<String, dynamic> metadata;

  String get label => switch (action) {
    'requested' => 'Demande envoyée',
    'owner_accepted' => 'Disponibilité acceptée',
    'confirmed' => 'Visite confirmée',
    'rejected' => 'Demande refusée',
    'time_proposed' => 'Nouveau créneau proposé',
    'proposal_declined' => 'Proposition refusée',
    'proposal_expired' => 'Proposition expirée',
    'cancelled' => 'Visite annulée',
    'completed' => 'Visite terminée',
    'no_show' => 'Absence constatée',
    _ => 'Mise à jour de la visite',
  };
}

class VisitPage {
  const VisitPage({
    required this.visits,
    required this.total,
    required this.currentPage,
    required this.lastPage,
    required this.perPage,
    required this.hasMore,
    required this.summary,
  });

  final List<Visit> visits;
  final int total;
  final int currentPage;
  final int lastPage;
  final int perPage;
  final bool hasMore;
  final Map<String, int> summary;
}
