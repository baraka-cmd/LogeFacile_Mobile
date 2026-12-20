class VisitDisputeModel {
  final int id;
  final int visitId;
  final String category;
  final String status;
  final String description;
  final String? visitReference;
  final String? listingTitle;
  final String? openerName;
  final String? assigneeName;
  final int? escalatedToId;
  final String? escalatedToName;
  final String? tenantName;
  final String? ownerName;
  final DateTime? createdAt;
  final DateTime? responseDueAt;
  final bool isOverdue;
  final bool evidenceAccess;
  final String? resolutionType;
  final String? resolutionReason;
  final DateTime? resolvedAt;
  final List<Map<String, dynamic>> messages;
  final List<Map<String, dynamic>> evidences;
  final List<Map<String, dynamic>> events;
  final List<int> contestedEventIds;
  final Map<String, dynamic>? visit;

  const VisitDisputeModel({
    required this.id, required this.visitId, required this.category,
    required this.status, required this.description, this.visitReference,
    this.listingTitle, this.openerName, this.assigneeName,
    this.escalatedToId, this.escalatedToName, this.tenantName,
    this.ownerName, this.createdAt,
    this.responseDueAt, this.isOverdue = false, this.evidenceAccess = true,
    this.resolutionType, this.resolutionReason, this.resolvedAt,
    this.messages = const [], this.evidences = const [], this.events = const [],
    this.contestedEventIds = const [], this.visit,
  });

  factory VisitDisputeModel.fromJson(Map<String, dynamic> json) {
    List<Map<String, dynamic>> list(dynamic value) => value is List
        ? value.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
        : <Map<String, dynamic>>[];
    DateTime? date(dynamic value) =>
        value == null ? null : DateTime.tryParse(value.toString());
    final visit = json['visit'] is Map
        ? Map<String, dynamic>.from(json['visit']) : null;
    final listing = visit?['listing'] is Map
        ? Map<String, dynamic>.from(visit!['listing']) : null;
    final tenant = visit?['tenant'] is Map
        ? Map<String, dynamic>.from(visit!['tenant']) : null;
    final owner = visit?['owner'] is Map
        ? Map<String, dynamic>.from(visit!['owner']) : null;
    return VisitDisputeModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      visitId: (json['visit_id'] as num?)?.toInt() ??
          (visit?['id'] as num?)?.toInt() ?? 0,
      category: json['category']?.toString() ?? 'other',
      status: json['status']?.toString() ?? 'open',
      description: json['description']?.toString() ?? '',
      visitReference: json['visit_reference']?.toString() ?? visit?['reference']?.toString(),
      listingTitle: json['listing_title']?.toString() ?? listing?['title']?.toString(),
      openerName: json['opener_name']?.toString(),
      assigneeName: json['assignee_name']?.toString() ??
          (json['assignee'] is Map ? json['assignee']['name']?.toString() : null),
      escalatedToId: (json['escalated_to'] as num?)?.toInt(),
      escalatedToName: json['escalated_to_name']?.toString(),
      tenantName: json['tenant_name']?.toString() ?? tenant?['name']?.toString(),
      ownerName: json['owner_name']?.toString() ?? owner?['name']?.toString(),
      createdAt: date(json['created_at']),
      responseDueAt: date(json['response_due_at']),
      isOverdue: json['is_overdue'] == true,
      evidenceAccess: json['evidence_access'] != false,
      resolutionType: json['resolution_type']?.toString(),
      resolutionReason: json['resolution_reason']?.toString(),
      resolvedAt: date(json['resolved_at']),
      messages: list(json['messages']), evidences: list(json['evidences']),
      events: list(json['events']),
      contestedEventIds: json['contested_event_ids'] is List
          ? (json['contested_event_ids'] as List)
              .whereType<num>()
              .map((value) => value.toInt())
              .toList()
          : const [],
      visit: visit,
    );
  }
}
