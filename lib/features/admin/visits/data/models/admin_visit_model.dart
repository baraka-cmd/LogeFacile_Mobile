import '../../../../../core/services/api_media_url_resolver.dart';

class AdminVisitModel {
  final int id;
  final String reference;
  final String status;
  final DateTime? createdAt;
  final DateTime? requestedFor;
  final DateTime? proposedFor;
  final DateTime? scheduledAt;
  final DateTime? confirmedAt;
  final DateTime? completedAt;
  final DateTime? cancelledAt;
  final String? rejectionReason;
  final String? cancellationReason;
  final String? noShowReason;
  final String? message;
  final Map<String, dynamic>? listing;
  final Map<String, dynamic>? tenant;
  final Map<String, dynamic>? owner;
  final List<Map<String, dynamic>> history;
  final List<Map<String, dynamic>> disputes;
  final bool historyAvailable;
  final bool disputesAvailable;

  const AdminVisitModel({
    required this.id,
    required this.reference,
    required this.status,
    this.createdAt,
    this.requestedFor,
    this.proposedFor,
    this.scheduledAt,
    this.confirmedAt,
    this.completedAt,
    this.cancelledAt,
    this.rejectionReason,
    this.cancellationReason,
    this.noShowReason,
    this.message,
    this.listing,
    this.tenant,
    this.owner,
    this.history = const [],
    this.disputes = const [],
    this.historyAvailable = true,
    this.disputesAvailable = true,
  });

  factory AdminVisitModel.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic>? map(dynamic value) =>
        value is Map ? Map<String, dynamic>.from(value) : null;
    List<Map<String, dynamic>> list(dynamic value) => value is List
        ? value
              .whereType<Map>()
              .map((entry) => Map<String, dynamic>.from(entry))
              .toList()
        : <Map<String, dynamic>>[];
    DateTime? date(dynamic value) =>
        value == null ? null : DateTime.tryParse(value.toString());
    final listing = map(json['listing']);
    if (listing?['photo'] is Map) {
      final photo = Map<String, dynamic>.from(listing!['photo'] as Map);
      photo['url'] = ApiMediaUrlResolver.resolve(photo['url']?.toString());
      listing['photo'] = photo;
    }

    return AdminVisitModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      reference: json['reference']?.toString() ?? 'VIS-${json['id'] ?? ''}',
      status: json['status']?.toString() ?? 'unknown',
      createdAt: date(json['requested_at'] ?? json['created_at']),
      requestedFor: date(json['requested_for']),
      proposedFor: date(json['proposed_for']),
      scheduledAt: date(json['scheduled_at']),
      confirmedAt: date(json['confirmed_at']),
      completedAt: date(json['completed_at']),
      cancelledAt: date(json['cancelled_at']),
      rejectionReason: json['rejection_reason']?.toString(),
      cancellationReason: json['cancellation_reason']?.toString(),
      noShowReason: json['no_show_reason']?.toString(),
      message: json['message']?.toString(),
      listing: listing,
      tenant: map(json['tenant']),
      owner: map(json['owner']),
      history: list(json['history']),
      disputes: list(json['disputes']),
      historyAvailable: json['history_available'] != false,
      disputesAvailable: json['disputes_available'] != false,
    );
  }

  String get listingTitle =>
      listing?['title']?.toString() ?? 'Logement non disponible';
  String? get listingPhotoUrl =>
      (listing?['photo'] as Map?)?['url']?.toString();
  String get tenantName => tenant?['name']?.toString() ?? 'Locataire inconnu';
  String get ownerName => owner?['name']?.toString() ?? 'Propriétaire inconnu';
  String get neighborhood =>
      listing?['neighborhood']?.toString() ?? 'Quartier non précisé';
}

class AdminVisitPage {
  final List<AdminVisitModel> visits;
  final Map<String, dynamic> summary;
  final int currentPage;
  final int lastPage;
  final int total;
  final int perPage;

  const AdminVisitPage({
    required this.visits,
    required this.summary,
    required this.currentPage,
    required this.lastPage,
    required this.total,
    required this.perPage,
  });

  factory AdminVisitPage.fromJson(Map<String, dynamic> json) {
    final raw = json['data'] is Map
        ? (json['data']['data'] ?? [])
        : json['data'];
    final data = raw is List ? raw : <dynamic>[];
    final pagination = json['pagination'] is Map
        ? Map<String, dynamic>.from(json['pagination'])
        : <String, dynamic>{};

    return AdminVisitPage(
      visits: data
          .whereType<Map>()
          .map(
            (entry) =>
                AdminVisitModel.fromJson(Map<String, dynamic>.from(entry)),
          )
          .toList(),
      summary: json['summary'] is Map
          ? Map<String, dynamic>.from(json['summary'])
          : <String, dynamic>{},
      currentPage: (pagination['current_page'] as num?)?.toInt() ?? 1,
      lastPage: (pagination['last_page'] as num?)?.toInt() ?? 1,
      total: (pagination['total'] as num?)?.toInt() ?? data.length,
      perPage: (pagination['per_page'] as num?)?.toInt() ?? 25,
    );
  }
}
