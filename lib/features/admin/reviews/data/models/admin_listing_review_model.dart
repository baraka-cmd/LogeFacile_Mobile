import '../../../../../core/services/api_media_url_resolver.dart';

class AdminListingReviewModel {
  const AdminListingReviewModel({
    required this.id,
    required this.listingId,
    required this.rating,
    required this.content,
    required this.publicationStatus,
    required this.reportsCount,
    required this.openReportsCount,
    this.title,
    this.tenantId,
    this.tenantName,
    this.tenantAccountStatus,
    this.tenantCreatedAt,
    this.ownerId,
    this.ownerName,
    this.ownerAccountStatus,
    this.listingTitle,
    this.neighborhood,
    this.propertyType,
    this.monthlyRent,
    this.currency,
    this.bedrooms,
    this.listingStatus,
    this.availabilityStatus,
    this.createdAt,
    this.images = const [],
    this.mediaAccessAllowed = false,
    this.ownerResponse,
    this.reports = const [],
  });

  final int id;
  final int listingId;
  final int rating;
  final String content;
  final String publicationStatus;
  final int reportsCount;
  final int openReportsCount;
  final String? title;
  final int? tenantId;
  final String? tenantName;
  final String? tenantAccountStatus;
  final DateTime? tenantCreatedAt;
  final int? ownerId;
  final String? ownerName;
  final String? ownerAccountStatus;
  final String? listingTitle;
  final String? neighborhood;
  final String? propertyType;
  final double? monthlyRent;
  final String? currency;
  final int? bedrooms;
  final String? listingStatus;
  final String? availabilityStatus;
  final DateTime? createdAt;
  final List<AdminReviewImage> images;
  final bool mediaAccessAllowed;
  final AdminOwnerReply? ownerResponse;
  final List<AdminListingReviewReportModel> reports;

  factory AdminListingReviewModel.fromJson(Map<String, dynamic> json) {
    final tenant = _map(json['tenant']);
    final owner = _map(json['owner']);
    final listing = _map(json['listing']);
    final response = _map(json['owner_response']);
    final images = json['images'] is List ? json['images'] as List : const [];
    final reports = json['reports'] is List
        ? json['reports'] as List
        : const [];
    return AdminListingReviewModel(
      id: _int(json['id']),
      listingId: _int(json['listing_id']),
      rating: _int(json['rating']),
      content: json['content']?.toString() ?? '',
      publicationStatus:
          json['publication_status']?.toString() ??
          json['status']?.toString() ??
          'unknown',
      reportsCount: _int(json['reports_count']),
      openReportsCount: _int(json['open_reports_count']),
      title: json['title']?.toString(),
      tenantId: _nullableInt(tenant['id']),
      tenantName: tenant['name']?.toString(),
      tenantAccountStatus: tenant['account_status']?.toString(),
      tenantCreatedAt: DateTime.tryParse(
        tenant['created_at']?.toString() ?? '',
      ),
      ownerId: _nullableInt(owner['id']),
      ownerName: owner['name']?.toString(),
      ownerAccountStatus: owner['account_status']?.toString(),
      listingTitle: listing['title']?.toString(),
      neighborhood: listing['neighborhood']?.toString(),
      propertyType: listing['property_type']?.toString(),
      monthlyRent: _nullableDouble(listing['monthly_rent']),
      currency: listing['currency']?.toString(),
      bedrooms: _nullableInt(listing['bedrooms']),
      listingStatus: listing['status']?.toString(),
      availabilityStatus: listing['availability_status']?.toString(),
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
      images: images
          .whereType<Map>()
          .map(
            (item) =>
                AdminReviewImage.fromJson(Map<String, dynamic>.from(item)),
          )
          .toList(),
      mediaAccessAllowed: json['media_access_allowed'] == true,
      ownerResponse: response.isEmpty
          ? null
          : AdminOwnerReply.fromJson(response),
      reports: reports
          .whereType<Map>()
          .map(
            (item) => AdminListingReviewReportModel.fromJson(
              Map<String, dynamic>.from(item),
            ),
          )
          .toList(),
    );
  }
}

class AdminReviewImage {
  const AdminReviewImage({
    required this.id,
    required this.position,
    required this.available,
    this.url,
  });
  final int id;
  final int position;
  final bool available;
  final String? url;

  factory AdminReviewImage.fromJson(Map<String, dynamic> json) =>
      AdminReviewImage(
        id: _int(json['id']),
        position: _int(json['position']),
        available: json['available'] == true,
        url: ApiMediaUrlResolver.resolve(json['url']?.toString()),
      );
}

class AdminOwnerReply {
  const AdminOwnerReply({
    required this.content,
    this.ownerName,
    this.createdAt,
    this.updatedAt,
  });
  final String content;
  final String? ownerName;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory AdminOwnerReply.fromJson(Map<String, dynamic> json) =>
      AdminOwnerReply(
        content: json['content']?.toString() ?? '',
        ownerName: json['owner_name']?.toString(),
        createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
        updatedAt: DateTime.tryParse(json['updated_at']?.toString() ?? ''),
      );
}

class AdminListingReviewReportModel {
  const AdminListingReviewReportModel({
    required this.id,
    required this.reason,
    required this.status,
    this.details,
    this.adminNote,
    this.reviewId,
    this.reviewRating,
    this.reviewExcerpt,
    this.reviewStatus,
    this.listingTitle,
    this.neighborhood,
    this.tenantName,
    this.ownerName,
    this.reporterName,
    this.latestDecision,
    this.createdAt,
  });
  final int id;
  final String reason;
  final String status;
  final String? details;
  final String? adminNote;
  final int? reviewId;
  final int? reviewRating;
  final String? reviewExcerpt;
  final String? reviewStatus;
  final String? listingTitle;
  final String? neighborhood;
  final String? tenantName;
  final String? ownerName;
  final String? reporterName;
  final Map<String, dynamic>? latestDecision;
  String? get agentName => latestDecision?['agent_name']?.toString();
  String? get decisionAction => latestDecision?['action']?.toString();
  String? get resolutionNote => latestDecision?['admin_note']?.toString();
  final DateTime? createdAt;

  factory AdminListingReviewReportModel.fromJson(Map<String, dynamic> json) {
    final review = _map(json['review']);
    final listing = _map(review['listing']);
    final reporter = _map(json['reporter']);
    final latestDecision = _map(json['latest_decision']);
    return AdminListingReviewReportModel(
      id: _int(json['id']),
      reason: json['reason']?.toString() ?? 'other',
      status: json['status']?.toString() ?? 'open',
      details: json['details']?.toString(),
      adminNote: json['admin_note']?.toString(),
      reviewId: _nullableInt(review['id']),
      reviewRating: _nullableInt(review['rating']),
      reviewExcerpt:
          review['content_excerpt']?.toString() ??
          review['content']?.toString(),
      reviewStatus: review['publication_status']?.toString(),
      listingTitle: listing['title']?.toString(),
      neighborhood: listing['neighborhood']?.toString(),
      tenantName: review['tenant_name']?.toString(),
      ownerName: review['owner_name']?.toString(),
      reporterName: reporter['name']?.toString(),
      latestDecision: latestDecision.isEmpty ? null : latestDecision,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
    );
  }
}

class AdminListingReviewHistoryModel {
  const AdminListingReviewHistoryModel({
    required this.id,
    required this.action,
    this.oldStatus,
    this.newStatus,
    this.reasonCode,
    this.adminNote,
    this.actorName,
    this.createdAt,
  });
  final int id;
  final String action;
  final String? oldStatus;
  final String? newStatus;
  final String? reasonCode;
  final String? adminNote;
  final String? actorName;
  final DateTime? createdAt;

  factory AdminListingReviewHistoryModel.fromJson(Map<String, dynamic> json) {
    final actor = _map(json['actor']);
    return AdminListingReviewHistoryModel(
      id: _int(json['id']),
      action: json['action']?.toString() ?? '',
      oldStatus: json['old_status']?.toString(),
      newStatus: json['new_status']?.toString(),
      reasonCode: json['reason_code']?.toString(),
      adminNote: json['admin_note']?.toString(),
      actorName: actor['name']?.toString(),
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
    );
  }
}

Map<String, dynamic> _map(dynamic value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};
int _int(dynamic value) =>
    value is num ? value.toInt() : int.tryParse('$value') ?? 0;
int? _nullableInt(dynamic value) =>
    value is num ? value.toInt() : int.tryParse('$value');
double? _nullableDouble(dynamic value) =>
    value is num ? value.toDouble() : double.tryParse('$value');
