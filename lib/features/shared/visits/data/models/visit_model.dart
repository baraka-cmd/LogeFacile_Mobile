import '../../../../../core/services/api_media_url_resolver.dart';
import '../../domain/entities/visit.dart';

class VisitModel extends Visit {
  const VisitModel({
    required super.id,
    required super.reference,
    required super.listingId,
    required super.tenantId,
    required super.ownerId,
    required super.status,
    super.requestedAt,
    super.requestedFor,
    super.proposedFor,
    super.proposedBy,
    super.proposedByName,
    super.scheduledAt,
    super.activeScheduledAt,
    super.nextActionBy,
    super.message,
    super.rejectionReason,
    super.cancellationReason,
    super.completedAt,
    super.cancelledAt,
    super.noShowBy,
    super.noShowReason,
    super.noShowReportedBy,
    super.listingTitle,
    super.propertyType,
    super.neighborhood,
    super.monthlyRent,
    super.currency,
    super.photoUrl,
    super.availabilityStatus,
    super.bedrooms,
    super.tenantName,
    super.tenantPhone,
    super.tenantAvatarUrl,
    super.ownerName,
    super.ownerPhone,
    super.ownerAvatarUrl,
    super.history,
    super.permissions,
  });

  factory VisitModel.fromJson(Map<String, dynamic> json) {
    final listing = _asMap(json['listing']);
    final tenant = _asMap(json['tenant']);
    final owner = _asMap(json['owner']);
    final history = json['history'] is List
        ? (json['history'] as List)
              .whereType<Map>()
              .map(
                (event) => _historyFromJson(Map<String, dynamic>.from(event)),
              )
              .toList(growable: false)
        : const <VisitHistoryEvent>[];
    final rawPermissions = _asMap(json['permissions']);

    return VisitModel(
      id: _asInt(json['id']),
      reference: json['reference']?.toString() ?? 'VST-${json['id']}',
      listingId: _asInt(json['listing_id']),
      tenantId: _asInt(json['tenant_id']),
      ownerId: _asInt(json['owner_id']),
      status: json['status']?.toString() ?? 'pending',
      requestedAt: _asDate(json['requested_at'] ?? json['created_at']),
      requestedFor: _asDate(json['requested_for']),
      proposedFor: _asDate(json['proposed_for']),
      proposedBy: json['proposed_by'] == null
          ? null
          : _asInt(json['proposed_by']),
      proposedByName: json['proposed_by_name']?.toString(),
      scheduledAt: _asDate(json['scheduled_at']),
      activeScheduledAt: _asDate(json['active_scheduled_at']),
      nextActionBy: json['next_action_by']?.toString() ?? 'none',
      message: json['message']?.toString(),
      rejectionReason: json['rejection_reason']?.toString(),
      cancellationReason: json['cancellation_reason']?.toString(),
      completedAt: _asDate(json['completed_at']),
      cancelledAt: _asDate(json['cancelled_at']),
      noShowBy: json['no_show_by']?.toString(),
      noShowReason: json['no_show_reason']?.toString(),
      noShowReportedBy: json['no_show_reported_by'] == null
          ? null
          : _asInt(json['no_show_reported_by']),
      listingTitle: listing['title']?.toString() ?? 'Logement',
      propertyType: listing['property_type']?.toString() ?? 'apartment',
      neighborhood: listing['neighborhood']?.toString() ?? '',
      monthlyRent: (listing['monthly_rent'] as num?)?.toDouble(),
      currency: listing['currency']?.toString() ?? 'USD',
      photoUrl: ApiMediaUrlResolver.resolve(
        listing['photo_url']?.toString() ??
            (listing['photo'] is Map
                ? (listing['photo'] as Map)['url']?.toString()
                : null),
      ),
      availabilityStatus: listing['availability_status']?.toString(),
      bedrooms: listing['bedrooms'] == null
          ? null
          : _asInt(listing['bedrooms']),
      tenantName: tenant['name']?.toString() ?? '',
      tenantPhone: tenant['phone']?.toString(),
      tenantAvatarUrl: tenant['avatar_url']?.toString(),
      ownerName: owner['name']?.toString() ?? '',
      ownerPhone: owner['phone']?.toString(),
      ownerAvatarUrl: owner['avatar_url']?.toString(),
      history: history,
      permissions: rawPermissions.map(
        (key, value) => MapEntry(key, value == true),
      ),
    );
  }

  static VisitHistoryEvent _historyFromJson(Map<String, dynamic> json) {
    final metadata = _asMap(json['metadata']);
    return VisitHistoryEvent(
      action: json['action']?.toString() ?? '',
      status: json['new_status']?.toString() ?? '',
      oldStatus: json['old_status']?.toString(),
      createdAt: _asDate(json['created_at']),
      actorName: json['actor_name']?.toString(),
      reason: json['reason']?.toString(),
      proposedFor: _asDate(metadata['proposed_for']),
      previousScheduledAt: _asDate(metadata['previous_scheduled_at']),
      metadata: metadata,
    );
  }

  static Map<String, dynamic> _asMap(Object? value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return const {};
  }

  static DateTime? _asDate(Object? value) =>
      value == null ? null : DateTime.tryParse(value.toString());

  static int _asInt(Object? value) => (value as num).toInt();
}
