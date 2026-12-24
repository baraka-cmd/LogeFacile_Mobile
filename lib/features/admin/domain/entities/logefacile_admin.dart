import '../../../../core/services/api_media_url_resolver.dart';

class LogeFacileAdminDashboard {
  final int totalUsers;
  final int totalOwners;
  final int totalTenants;
  final int totalListings;
  final int publishedListings;
  final int availableListings;
  final int rentedListings;
  final int removedListings;
  final int draftListings;
  final int pendingModerationListings;
  final int flaggedListings;
  final String periodKey;
  final String timezone;
  final String? periodFrom;
  final String? periodTo;
  final Map<String, bool> permissions;
  final Map<String, dynamic> periodStatistics;
  final Map<String, dynamic> visits;
  final Map<String, dynamic> reviews;
  final Map<String, dynamic> support;
  final Map<String, List<Map<String, dynamic>>> charts;
  final Map<String, List<Map<String, dynamic>>> distributions;
  final List<AdminDashboardActivity> recentActivity;
  final Map<String, dynamic> recentActivityPagination;
  final Map<String, String> unavailableMetrics;

  const LogeFacileAdminDashboard({
    required this.totalUsers,
    required this.totalOwners,
    required this.totalTenants,
    required this.totalListings,
    required this.publishedListings,
    required this.availableListings,
    required this.rentedListings,
    required this.removedListings,
    this.draftListings = 0,
    this.pendingModerationListings = 0,
    this.flaggedListings = 0,
    this.periodKey = '30d',
    this.timezone = 'UTC',
    this.periodFrom,
    this.periodTo,
    this.permissions = const {},
    this.periodStatistics = const {},
    this.visits = const {},
    this.reviews = const {},
    this.support = const {},
    this.charts = const {},
    this.distributions = const {},
    this.recentActivity = const [],
    this.recentActivityPagination = const {},
    this.unavailableMetrics = const {},
  });

  factory LogeFacileAdminDashboard.fromJson(Map<String, dynamic> json) {
    final statistics = _asMap(json['statistics']);
    final period = _asMap(json['period']);
    final permissions = _asMap(json['permissions']).map(
      (key, value) => MapEntry(key, value == true),
    );
    final unavailable = _asMap(json['unavailable_metrics']).map(
      (key, value) => MapEntry(key, value.toString()),
    );
    final activity = _asMap(json['recent_activity']);

    return LogeFacileAdminDashboard(
      totalUsers: _intValue(statistics['total_utilisateurs']),
      totalOwners: _intValue(statistics['total_proprietaires']),
      totalTenants: _intValue(statistics['total_locataires']),
      totalListings: _intValue(statistics['total_annonces']),
      publishedListings: _intValue(statistics['annonces_publiees']),
      availableListings: _intValue(statistics['logements_disponibles']),
      rentedListings: _intValue(statistics['logements_loues']),
      removedListings: _intValue(statistics['annonces_retirees']),
      draftListings: _intValue(statistics['annonces_brouillons']),
      pendingModerationListings: _intValue(statistics['annonces_en_attente_moderation']),
      flaggedListings: _intValue(statistics['annonces_signalees']),
      periodKey: period['key']?.toString() ?? '30d',
      timezone: period['timezone']?.toString() ?? 'UTC',
      periodFrom: period['from']?.toString(),
      periodTo: period['to']?.toString(),
      permissions: permissions,
      periodStatistics: _asMap(json['period_statistics']),
      visits: _asMap(json['visits']),
      reviews: _asMap(json['reviews']),
      support: _asMap(json['support']),
      charts: _asListMap(json['charts']),
      distributions: _asListMap(json['distributions']),
      recentActivity: (activity['data'] as List<dynamic>? ?? [])
          .whereType<Map>()
          .map(
            (item) => AdminDashboardActivity.fromJson(
              Map<String, dynamic>.from(item),
            ),
          )
          .toList(growable: false),
      recentActivityPagination: _asMap(activity['pagination']),
      unavailableMetrics: unavailable,
    );
  }

  LogeFacileAdminDashboard withRecentActivity(
    List<AdminDashboardActivity> items,
    Map<String, dynamic> pagination,
  ) {
    return LogeFacileAdminDashboard(
      totalUsers: totalUsers,
      totalOwners: totalOwners,
      totalTenants: totalTenants,
      totalListings: totalListings,
      publishedListings: publishedListings,
      availableListings: availableListings,
      rentedListings: rentedListings,
      removedListings: removedListings,
      draftListings: draftListings,
      pendingModerationListings: pendingModerationListings,
      flaggedListings: flaggedListings,
      periodKey: periodKey,
      timezone: timezone,
      periodFrom: periodFrom,
      periodTo: periodTo,
      permissions: permissions,
      periodStatistics: periodStatistics,
      visits: visits,
      reviews: reviews,
      support: support,
      charts: charts,
      distributions: distributions,
      recentActivity: items,
      recentActivityPagination: pagination,
      unavailableMetrics: unavailableMetrics,
    );
  }

  bool canView(String group) => permissions[group] == true;

  int get activityPage =>
      _intValue(recentActivityPagination['current_page'], fallback: 1);

  bool get hasMoreActivity => recentActivityPagination['has_more'] == true;

  static Map<String, dynamic> _asMap(dynamic value) {
    if (value is Map) return Map<String, dynamic>.from(value);
    return <String, dynamic>{};
  }

  static Map<String, List<Map<String, dynamic>>> _asListMap(dynamic value) {
    final source = _asMap(value);
    return source.map((key, value) {
      final rows = value is List
          ? value
                .whereType<Map>()
                .map((row) => Map<String, dynamic>.from(row))
                .toList(growable: false)
          : <Map<String, dynamic>>[];
      return MapEntry(key, rows);
    });
  }

  static int _intValue(dynamic value, {int fallback = 0}) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }
}

class AdminDashboardActivity {
  final String id;
  final String type;
  final String label;
  final DateTime? occurredAt;
  final String? targetType;
  final int? targetId;

  const AdminDashboardActivity({
    required this.id,
    required this.type,
    required this.label,
    required this.occurredAt,
    this.targetType,
    this.targetId,
  });

  factory AdminDashboardActivity.fromJson(Map<String, dynamic> json) {
    final target = json['target'] is Map
        ? Map<String, dynamic>.from(json['target'] as Map)
        : <String, dynamic>{};
    final rawId = target['id'];
    return AdminDashboardActivity(
      id: json['id']?.toString() ?? '',
      type: json['type']?.toString() ?? 'unknown',
      label: json['label']?.toString() ?? '',
      occurredAt: DateTime.tryParse(json['occurred_at']?.toString() ?? ''),
      targetType: target['type']?.toString(),
      targetId: rawId is num
          ? rawId.toInt()
          : int.tryParse(rawId?.toString() ?? ''),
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
  final String neighborhood;
  final double monthlyRent;
  final String currency;
  final int bedrooms;
  final String status;
  final String moderationStatus;
  final String? moderationReason;
  final String? ownerName;
  final List<String> imageUrls;

  const AdminListingSummary({
    required this.id,
    required this.title,
    required this.neighborhood,
    required this.monthlyRent,
    required this.currency,
    required this.bedrooms,
    required this.status,
    required this.moderationStatus,
    this.moderationReason,
    this.ownerName,
    this.imageUrls = const [],
  });

  factory AdminListingSummary.fromJson(Map<String, dynamic> json) {
    final owner = json['proprietaire'];
    final imageUrls = <String>[];
    void addImage(dynamic value) {
      final resolved = ApiMediaUrlResolver.resolve(value?.toString());
      if (resolved != null && resolved.trim().isNotEmpty && !imageUrls.contains(resolved)) {
        imageUrls.add(resolved);
      }
    }

    final photo = json['photo'];
    if (photo is Map) addImage(photo['url']);
    addImage(json['photo_url']);
    final images = json['images'];
    if (images is List) {
      for (final image in images) {
        if (image is Map) addImage(image['url']);
      }
    }

    return AdminListingSummary(
      id: (json['id'] as num).toInt(),
      title: json['title']?.toString() ?? '',
      neighborhood: json['neighborhood']?.toString() ?? '',
      monthlyRent: (json['monthly_rent'] as num? ?? 0).toDouble(),
      currency: json['currency']?.toString() ?? 'USD',
      bedrooms: (json['bedrooms'] as num? ?? 0).toInt(),
      status: json['status']?.toString() ?? 'draft',
      moderationStatus: json['moderation_status']?.toString() ?? 'normal',
      moderationReason: json['moderation_reason']?.toString(),
      ownerName: owner is Map ? owner['nom']?.toString() : null,
      imageUrls: List.unmodifiable(imageUrls),
    );
  }
}
