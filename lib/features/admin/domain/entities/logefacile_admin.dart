class LogeFacileAdminDashboard {
  final int totalUsers;
  final int totalOwners;
  final int totalTenants;
  final int totalListings;
  final int publishedListings;
  final int availableListings;
  final int rentedListings;
  final int removedListings;

  const LogeFacileAdminDashboard({
    required this.totalUsers,
    required this.totalOwners,
    required this.totalTenants,
    required this.totalListings,
    required this.publishedListings,
    required this.availableListings,
    required this.rentedListings,
    required this.removedListings,
  });

  factory LogeFacileAdminDashboard.fromJson(Map<String, dynamic> json) {
    final statistics = Map<String, dynamic>.from(json['statistics'] as Map);
    return LogeFacileAdminDashboard(
      totalUsers: (statistics['total_utilisateurs'] as num? ?? 0).toInt(),
      totalOwners: (statistics['total_proprietaires'] as num? ?? 0).toInt(),
      totalTenants: (statistics['total_locataires'] as num? ?? 0).toInt(),
      totalListings: (statistics['total_annonces'] as num? ?? 0).toInt(),
      publishedListings: (statistics['annonces_publiees'] as num? ?? 0).toInt(),
      availableListings: (statistics['logements_disponibles'] as num? ?? 0)
          .toInt(),
      rentedListings: (statistics['logements_loues'] as num? ?? 0).toInt(),
      removedListings: (statistics['annonces_retirees'] as num? ?? 0).toInt(),
    );
  }
}

class AdminUserSummary {
  final int id;
  final String name;
  final String email;
  final String accountStatus;
  final List<String> roles;

  const AdminUserSummary({
    required this.id,
    required this.name,
    required this.email,
    required this.accountStatus,
    required this.roles,
  });

  factory AdminUserSummary.fromJson(Map<String, dynamic> json) {
    final roles = (json['roles'] as List<dynamic>? ?? [])
        .map((role) {
          if (role is Map) return role['name']?.toString() ?? '';
          return role.toString();
        })
        .where((role) => role.isNotEmpty)
        .toList();

    return AdminUserSummary(
      id: (json['id'] as num).toInt(),
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      accountStatus: json['account_status']?.toString() ?? 'active',
      roles: roles,
    );
  }

  bool get isActive => accountStatus == 'active';
}

class AdminListingSummary {
  final int id;
  final String title;
  final String description;
  final String propertyType;
  final String neighborhood;
  final String province;
  final String city;
  final double monthlyRent;
  final String currency;
  final int bedrooms;
  final String status;
  final String availabilityStatus;
  final String moderationStatus;
  final String lifecycleStatus;
  final String? archivedAt;
  final String? moderationReason;
  final String? moderatedAt;
  final int? moderatedBy;
  final String? photoUrl;
  final List<AdminListingPhoto> photos;
  final int? ownerId;
  final String? ownerName;
  final String? ownerPhone;
  final String? ownerAccountStatus;
  final bool? ownerIsActive;
  final String? ownerVerificationStatus;
  final String? ownerIdentityStatus;
  final String? ownerAuthorityStatus;
  final int visitsTotal;
  final int visitsPending;
  final int visitsConfirmed;
  final int visitsCompleted;
  final int visitsCancelled;
  final int reviewsCount;
  final double? reviewsAverage;
  final int reportsCount;
  final int openReportsCount;
  final String? createdAt;
  final String? publishedAt;

  const AdminListingSummary({
    required this.id,
    required this.title,
    required this.description,
    required this.propertyType,
    required this.neighborhood,
    required this.province,
    required this.city,
    required this.monthlyRent,
    required this.currency,
    required this.bedrooms,
    required this.status,
    required this.availabilityStatus,
    required this.moderationStatus,
    required this.lifecycleStatus,
    required this.photos,
    required this.visitsTotal,
    required this.visitsPending,
    required this.visitsConfirmed,
    required this.visitsCompleted,
    required this.visitsCancelled,
    required this.reviewsCount,
    required this.reportsCount,
    required this.openReportsCount,
    this.moderationReason,
    this.archivedAt,
    this.moderatedAt,
    this.moderatedBy,
    this.photoUrl,
    this.ownerId,
    this.ownerName,
    this.ownerPhone,
    this.ownerAccountStatus,
    this.ownerIsActive,
    this.ownerVerificationStatus,
    this.ownerIdentityStatus,
    this.ownerAuthorityStatus,
    this.reviewsAverage,
    this.createdAt,
    this.publishedAt,
  });

  factory AdminListingSummary.fromJson(Map<String, dynamic> json) {
    final owner = json['proprietaire'] is Map
        ? Map<String, dynamic>.from(json['proprietaire'] as Map)
        : <String, dynamic>{};
    final verification = owner['verification'] is Map
        ? Map<String, dynamic>.from(owner['verification'] as Map)
        : <String, dynamic>{};
    final photo = json['photo'] is Map
        ? Map<String, dynamic>.from(json['photo'] as Map)
        : <String, dynamic>{};
    final visits = json['visits'] is Map
        ? Map<String, dynamic>.from(json['visits'] as Map)
        : <String, dynamic>{};
    final reviews = json['reviews'] is Map
        ? Map<String, dynamic>.from(json['reviews'] as Map)
        : <String, dynamic>{};
    final photos = (json['photos'] as List<dynamic>? ?? const [])
        .whereType<Map>()
        .map((item) => AdminListingPhoto.fromJson(
              Map<String, dynamic>.from(item),
            ))
        .toList();

    return AdminListingSummary(
      id: (json['id'] as num).toInt(),
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      propertyType: json['property_type']?.toString() ?? '',
      neighborhood: json['neighborhood']?.toString() ?? '',
      province: json['province']?.toString() ?? '',
      city: json['city']?.toString() ?? '',
      monthlyRent: (json['monthly_rent'] as num? ?? 0).toDouble(),
      currency: json['currency']?.toString() ?? 'USD',
      bedrooms: (json['bedrooms'] as num? ?? 0).toInt(),
      status: json['publication_status']?.toString() ??
          json['status']?.toString() ?? 'draft',
      availabilityStatus: json['availability_status']?.toString() ?? 'available',
      moderationStatus: json['moderation_status']?.toString() ?? 'normal',
      lifecycleStatus: json['lifecycle_status']?.toString() ?? 'active',
      archivedAt: json['archived_at']?.toString(),
      moderationReason: json['moderation_reason']?.toString(),
      moderatedAt: json['moderated_at']?.toString(),
      moderatedBy: (json['moderated_by'] as num?)?.toInt(),
      photoUrl: photo['url']?.toString(),
      photos: photos,
      ownerId: (owner['id'] as num?)?.toInt(),
      ownerName: owner['nom']?.toString(),
      ownerPhone: owner['telephone']?.toString(),
      ownerAccountStatus: owner['account_status']?.toString(),
      ownerIsActive: owner['is_active'] as bool?,
      ownerVerificationStatus: verification['status']?.toString(),
      ownerIdentityStatus: verification['identity_status']?.toString(),
      ownerAuthorityStatus: verification['authority_status']?.toString(),
      visitsTotal: (visits['total'] as num? ?? 0).toInt(),
      visitsPending: (visits['pending'] as num? ?? 0).toInt(),
      visitsConfirmed: (visits['confirmed'] as num? ?? 0).toInt(),
      visitsCompleted: (visits['completed'] as num? ?? 0).toInt(),
      visitsCancelled: (visits['cancelled'] as num? ?? 0).toInt(),
      reviewsCount: (reviews['count'] as num? ?? 0).toInt(),
      reviewsAverage: (reviews['average'] as num?)?.toDouble(),
      reportsCount: (json['reports_count'] as num? ?? 0).toInt(),
      openReportsCount: (json['open_reports_count'] as num? ?? 0).toInt(),
      createdAt: json['created_at']?.toString(),
      publishedAt: json['published_at']?.toString(),
    );
  }
}

class AdminListingPage {
  final List<AdminListingSummary> items;
  final Map<String, int> statistics;
  final int total;
  final int currentPage;
  final int lastPage;
  final bool hasMore;

  const AdminListingPage({
    required this.items,
    required this.statistics,
    required this.total,
    required this.currentPage,
    required this.lastPage,
    required this.hasMore,
  });

  factory AdminListingPage.fromJson(Map<String, dynamic> json) {
    final data = (json['data'] as List<dynamic>? ?? const [])
        .whereType<Map>()
        .map((item) => AdminListingSummary.fromJson(
              Map<String, dynamic>.from(item),
            ))
        .toList();
    final rawStats = json['statistics'] is Map
        ? Map<String, dynamic>.from(json['statistics'] as Map)
        : <String, dynamic>{};
    final rawPagination = json['pagination'] is Map
        ? Map<String, dynamic>.from(json['pagination'] as Map)
        : <String, dynamic>{};
    return AdminListingPage(
      items: data,
      statistics: rawStats.map(
        (key, value) => MapEntry(key, (value as num? ?? 0).toInt()),
      ),
      total: (rawPagination['total'] as num? ?? data.length).toInt(),
      currentPage: (rawPagination['current_page'] as num? ?? 1).toInt(),
      lastPage: (rawPagination['last_page'] as num? ?? 1).toInt(),
      hasMore: rawPagination['has_more'] as bool? ?? false,
    );
  }
}

class AdminListingPhoto {
  final int id;
  final String url;
  final String mimeType;
  final int position;

  const AdminListingPhoto({
    required this.id,
    required this.url,
    required this.mimeType,
    required this.position,
  });

  factory AdminListingPhoto.fromJson(Map<String, dynamic> json) {
    return AdminListingPhoto(
      id: (json['id'] as num).toInt(),
      url: json['url']?.toString() ?? '',
      mimeType: json['mime_type']?.toString() ?? '',
      position: (json['position'] as num? ?? 0).toInt(),
    );
  }
}

class AdminListingReportSummary {
  final int id;
  final int? listingId;
  final String? listingTitle;
  final String reasonCode;
  final String? description;
  final String status;
  final int? reporterId;
  final String? reporterName;
  final int? assignedTo;
  final String? assigneeName;
  final String? assignedAt;
  final String? reviewedAt;
  final String? resolutionCode;
  final String? resolution;
  final String? createdAt;

  const AdminListingReportSummary({
    required this.id,
    required this.reasonCode,
    required this.status,
    this.listingId,
    this.listingTitle,
    this.description,
    this.reporterId,
    this.reporterName,
    this.assignedTo,
    this.assigneeName,
    this.assignedAt,
    this.reviewedAt,
    this.resolutionCode,
    this.resolution,
    this.createdAt,
  });

  factory AdminListingReportSummary.fromJson(Map<String, dynamic> json) {
    final listing = json['listing'] is Map
        ? Map<String, dynamic>.from(json['listing'] as Map)
        : <String, dynamic>{};
    final reporter = json['reporter'] is Map
        ? Map<String, dynamic>.from(json['reporter'] as Map)
        : <String, dynamic>{};
    final assignee = json['assignee'] is Map
        ? Map<String, dynamic>.from(json['assignee'] as Map)
        : <String, dynamic>{};
    return AdminListingReportSummary(
      id: (json['id'] as num).toInt(),
      listingId: (listing['id'] as num?)?.toInt(),
      listingTitle: listing['title']?.toString(),
      reasonCode: json['reason_code']?.toString() ?? '',
      description: json['description']?.toString(),
      status: json['status']?.toString() ?? 'open',
      reporterId: (reporter['id'] as num?)?.toInt(),
      reporterName: reporter['name']?.toString(),
      assignedTo: (json['assigned_to'] as num?)?.toInt(),
      assigneeName: assignee['name']?.toString(),
      assignedAt: json['assigned_at']?.toString(),
      reviewedAt: json['reviewed_at']?.toString(),
      resolutionCode: json['resolution_code']?.toString(),
      resolution: json['resolution']?.toString(),
      createdAt: json['created_at']?.toString(),
    );
  }
}

class AdminListingReportsPage {
  final List<AdminListingReportSummary> items;
  final int total;
  final int currentPage;
  final int lastPage;
  final bool hasMore;

  const AdminListingReportsPage({
    required this.items,
    required this.total,
    required this.currentPage,
    required this.lastPage,
    required this.hasMore,
  });

  factory AdminListingReportsPage.fromJson(Map<String, dynamic> json) {
    final rawItems = json['data'] as List? ?? const [];
    final pagination = json['pagination'] as Map<String, dynamic>? ?? const {};
    final currentPage = (pagination['current_page'] as num?)?.toInt() ?? 1;
    final lastPage = (pagination['last_page'] as num?)?.toInt() ?? 1;
    return AdminListingReportsPage(
      items: rawItems
          .whereType<Map>()
          .map((item) => AdminListingReportSummary.fromJson(
                Map<String, dynamic>.from(item),
              ))
          .toList(),
      total: (pagination['total'] as num?)?.toInt() ?? rawItems.length,
      currentPage: currentPage,
      lastPage: lastPage,
      hasMore: pagination['has_more'] == true || currentPage < lastPage,
    );
  }
}

class AdminListingModerationEventSummary {
  final int id;
  final String action;
  final String reasonCode;
  final String reason;
  final Map<String, dynamic> oldValues;
  final Map<String, dynamic> newValues;
  final String? actorName;
  final String? createdAt;

  const AdminListingModerationEventSummary({
    required this.id,
    required this.action,
    required this.reasonCode,
    required this.reason,
    required this.oldValues,
    required this.newValues,
    this.actorName,
    this.createdAt,
  });

  factory AdminListingModerationEventSummary.fromJson(
    Map<String, dynamic> json,
  ) {
    final actor = json['actor'] is Map
        ? Map<String, dynamic>.from(json['actor'] as Map)
        : <String, dynamic>{};
    return AdminListingModerationEventSummary(
      id: (json['id'] as num).toInt(),
      action: json['action']?.toString() ?? '',
      reasonCode: json['reason_code']?.toString() ?? '',
      reason: json['reason']?.toString() ?? '',
      oldValues: json['old_values'] is Map
          ? Map<String, dynamic>.from(json['old_values'] as Map)
          : const {},
      newValues: json['new_values'] is Map
          ? Map<String, dynamic>.from(json['new_values'] as Map)
          : const {},
      actorName: actor['name']?.toString(),
      createdAt: json['created_at']?.toString(),
    );
  }
}
