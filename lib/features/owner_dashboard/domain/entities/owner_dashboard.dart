import '../../../listings/domain/entities/listing.dart';

class OwnerDashboard {
  final OwnerDashboardStatistics statistics;
  final List<Listing> recentListings;
  final List<OwnerRecentVisit> recentVisits;
  final List<OwnerRecentVisit> upcomingVisits;
  final List<OwnerRecentReview> recentReviews;
  final List<OwnerDashboardAlert> alerts;
  final String ownerName;
  final String? ownerPhone;
  final OwnerOnboarding onboarding;

  const OwnerDashboard({
    required this.statistics,
    required this.recentListings,
    this.recentVisits = const [],
    this.upcomingVisits = const [],
    this.recentReviews = const [],
    this.alerts = const [],
    required this.ownerName,
    this.ownerPhone,
    required this.onboarding,
  });

  factory OwnerDashboard.fromJson(Map<String, dynamic> json) {
    final statistics = Map<String, dynamic>.from(json['statistics'] as Map);
    final owner = Map<String, dynamic>.from(json['proprietaire'] as Map);
    final recent = (json['dernieres_annonces'] as List<dynamic>? ?? [])
        .map((item) => Listing.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
    final recentVisits = (json['visites_recentes'] as List<dynamic>? ?? [])
        .map(
          (item) =>
              OwnerRecentVisit.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList();
    final upcomingVisits = (json['prochaines_visites'] as List<dynamic>? ?? [])
        .map(
          (item) =>
              OwnerRecentVisit.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList();
    final recentReviews = (json['avis_recents'] as List<dynamic>? ?? [])
        .map(
          (item) => OwnerRecentReview.fromJson(
            Map<String, dynamic>.from(item as Map),
          ),
        )
        .toList();
    final alerts = (json['alerts'] as List<dynamic>? ?? [])
        .map(
          (item) => OwnerDashboardAlert.fromJson(
            Map<String, dynamic>.from(item as Map),
          ),
        )
        .toList();

    return OwnerDashboard(
      statistics: OwnerDashboardStatistics.fromJson(statistics),
      recentListings: recent,
      recentVisits: recentVisits,
      upcomingVisits: upcomingVisits,
      recentReviews: recentReviews,
      alerts: alerts,
      ownerName: owner['nom']?.toString() ?? '',
      ownerPhone: owner['telephone']?.toString(),
      onboarding: OwnerOnboarding.fromJson(
        Map<String, dynamic>.from(json['onboarding'] as Map? ?? const {}),
      ),
    );
  }
}

class OwnerOnboarding {
  final List<OwnerOnboardingStep> steps;
  final int completedCount;
  final int totalCount;
  final double progress;
  final bool dismissed;

  const OwnerOnboarding({
    required this.steps,
    required this.completedCount,
    required this.totalCount,
    required this.progress,
    required this.dismissed,
  });

  factory OwnerOnboarding.fromJson(Map<String, dynamic> json) {
    final rawSteps = json['steps'] as List<dynamic>? ?? [];
    return OwnerOnboarding(
      steps: rawSteps
          .whereType<Map>()
          .map(
            (step) =>
                OwnerOnboardingStep.fromJson(Map<String, dynamic>.from(step)),
          )
          .toList(),
      completedCount: (json['completed_count'] as num? ?? 0).toInt(),
      totalCount: (json['total_count'] as num? ?? 0).toInt(),
      progress: (json['progress'] as num? ?? 0).toDouble(),
      dismissed: json['dismissed'] == true,
    );
  }
}

class OwnerOnboardingStep {
  final String id;
  final String title;
  final bool completed;
  final String action;

  const OwnerOnboardingStep({
    required this.id,
    required this.title,
    required this.completed,
    required this.action,
  });

  factory OwnerOnboardingStep.fromJson(Map<String, dynamic> json) {
    return OwnerOnboardingStep(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      completed: json['completed'] == true,
      action: json['action']?.toString() ?? '',
    );
  }
}

class OwnerDashboardStatistics {
  final int totalListings;
  final int availableListings;
  final int rentedListings;
  final int pendingVisits;
  final int upcomingVisits;
  final int todayVisits;
  final int totalReviews;
  final int publishedReviews;
  final double averageRating;
  final int unansweredReviews;

  const OwnerDashboardStatistics({
    required this.totalListings,
    required this.availableListings,
    required this.rentedListings,
    this.pendingVisits = 0,
    this.upcomingVisits = 0,
    this.todayVisits = 0,
    this.totalReviews = 0,
    this.publishedReviews = 0,
    this.averageRating = 0,
    this.unansweredReviews = 0,
  });

  factory OwnerDashboardStatistics.fromJson(Map<String, dynamic> json) {
    return OwnerDashboardStatistics(
      totalListings: (json['total_annonces'] as num? ?? 0).toInt(),
      availableListings: (json['logements_disponibles'] as num? ?? 0).toInt(),
      rentedListings: (json['logements_loues'] as num? ?? 0).toInt(),
      pendingVisits: (json['visites_en_attente'] as num? ?? 0).toInt(),
      upcomingVisits: (json['visites_a_venir'] as num? ?? 0).toInt(),
      todayVisits: (json['visites_aujourdhui'] as num? ?? 0).toInt(),
      totalReviews: (json['avis_total'] as num? ?? 0).toInt(),
      publishedReviews: (json['avis_publies'] as num? ?? 0).toInt(),
      averageRating: (json['note_moyenne'] as num? ?? 0).toDouble(),
      unansweredReviews: (json['avis_sans_reponse'] as num? ?? 0).toInt(),
    );
  }
}

class OwnerRecentVisit {
  final int id;
  final String reference;
  final String status;
  final String listingTitle;
  final String tenantName;
  final DateTime? scheduledAt;

  const OwnerRecentVisit({
    required this.id,
    required this.reference,
    required this.status,
    required this.listingTitle,
    required this.tenantName,
    this.scheduledAt,
  });

  factory OwnerRecentVisit.fromJson(Map<String, dynamic> json) {
    final listing = json['listing'] is Map
        ? Map<String, dynamic>.from(json['listing'] as Map)
        : const <String, dynamic>{};
    final tenant = json['tenant'] is Map
        ? Map<String, dynamic>.from(json['tenant'] as Map)
        : const <String, dynamic>{};
    return OwnerRecentVisit(
      id: (json['id'] as num? ?? 0).toInt(),
      reference: json['reference']?.toString() ?? '',
      status: json['status']?.toString() ?? '',
      listingTitle:
          listing['title']?.toString() ??
          json['listing_title']?.toString() ??
          'Logement',
      tenantName:
          tenant['name']?.toString() ??
          json['tenant_name']?.toString() ??
          'Locataire',
      scheduledAt: DateTime.tryParse(json['scheduled_at']?.toString() ?? ''),
    );
  }
}

class OwnerRecentReview {
  final int id;
  final int listingId;
  final String listingTitle;
  final int rating;
  final String? title;
  final String? content;
  final String tenantName;

  const OwnerRecentReview({
    required this.id,
    required this.listingId,
    required this.listingTitle,
    required this.rating,
    this.title,
    this.content,
    required this.tenantName,
  });

  factory OwnerRecentReview.fromJson(Map<String, dynamic> json) {
    return OwnerRecentReview(
      id: (json['id'] as num? ?? 0).toInt(),
      listingId: (json['listing_id'] as num? ?? 0).toInt(),
      listingTitle: json['listing_title']?.toString() ?? 'Logement',
      rating: (json['rating'] as num? ?? 0).toInt(),
      title: json['title']?.toString(),
      content: json['content']?.toString(),
      tenantName: json['tenant_name']?.toString() ?? 'Locataire',
    );
  }
}

class OwnerDashboardAlert {
  final String id;
  final String title;
  final String message;
  final String action;

  const OwnerDashboardAlert({
    required this.id,
    required this.title,
    required this.message,
    required this.action,
  });

  factory OwnerDashboardAlert.fromJson(Map<String, dynamic> json) {
    return OwnerDashboardAlert(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      message: json['message']?.toString() ?? '',
      action: json['action']?.toString() ?? '',
    );
  }
}
