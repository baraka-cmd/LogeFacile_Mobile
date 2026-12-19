class AdminListingReview {
  final int id;
  final int listingId;
  final int rating;
  final String content;
  final String status;
  final DateTime? createdAt;
  final Map<String, dynamic>? tenant;
  final Map<String, dynamic>? owner;
  final Map<String, dynamic>? listing;
  final List<Map<String, dynamic>> images;
  final Map<String, dynamic>? ownerResponse;
  final List<Map<String, dynamic>> reports;
  final int reportsCount;
  final int openReportsCount;

  const AdminListingReview({
    required this.id,
    required this.listingId,
    required this.rating,
    required this.content,
    required this.status,
    this.createdAt,
    this.tenant,
    this.owner,
    this.listing,
    this.images = const [],
    this.ownerResponse,
    this.reports = const [],
    this.reportsCount = 0,
    this.openReportsCount = 0,
  });

  factory AdminListingReview.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic>? mapValue(dynamic value) =>
        value is Map ? Map<String, dynamic>.from(value) : null;
    List<Map<String, dynamic>> listValue(dynamic value) =>
        value is List
            ? value.whereType<Map>().map((item) => Map<String, dynamic>.from(item)).toList()
            : <Map<String, dynamic>>[];
    return AdminListingReview(
      id: (json['id'] as num).toInt(),
      listingId: (json['listing_id'] as num? ?? 0).toInt(),
      rating: (json['rating'] as num? ?? 0).toInt(),
      content: json['content']?.toString() ?? '',
      status: json['publication_status']?.toString() ?? 'unknown',
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
      tenant: mapValue(json['tenant']),
      owner: mapValue(json['owner']),
      listing: mapValue(json['listing']),
      images: listValue(json['images']),
      ownerResponse: mapValue(json['owner_response']),
      reports: listValue(json['reports']),
      reportsCount: (json['reports_count'] as num? ?? 0).toInt(),
      openReportsCount: (json['open_reports_count'] as num? ?? 0).toInt(),
    );
  }
}

class AdminListingReviewReport {
  final int id;
  final String reason;
  final String? details;
  final String status;
  final DateTime? createdAt;
  final Map<String, dynamic>? review;

  const AdminListingReviewReport({
    required this.id,
    required this.reason,
    required this.status,
    this.details,
    this.createdAt,
    this.review,
  });

  factory AdminListingReviewReport.fromJson(Map<String, dynamic> json) =>
      AdminListingReviewReport(
        id: (json['id'] as num).toInt(),
        reason: json['reason']?.toString() ?? 'other',
        details: json['details']?.toString(),
        status: json['status']?.toString() ?? 'unknown',
        createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
        review: json['review'] is Map
            ? Map<String, dynamic>.from(json['review'] as Map)
            : null,
      );
}
