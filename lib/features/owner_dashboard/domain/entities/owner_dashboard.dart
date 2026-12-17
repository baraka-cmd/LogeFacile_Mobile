import '../../../listings/domain/entities/listing.dart';

class OwnerDashboard {
  final OwnerDashboardStatistics statistics;
  final List<Listing> recentListings;
  final List<OwnerRecentVisit> pendingVisits;
  final List<OwnerRecentVisit> todayVisits;
  final List<OwnerRecentVisit> recentVisits;
  final List<OwnerRecentVisit> upcomingVisits;
  final List<OwnerRecentReview> recentReviews;
  final List<OwnerVisitTrendPoint> visitTrend;
  final List<OwnerDashboardAlert> alerts;
  final String ownerName;
  final String? ownerPhone;
  final String? ownerAvatarUrl;
  final OwnerOnboarding onboarding;

  const OwnerDashboard({
    required this.statistics,
    required this.recentListings,
    this.pendingVisits = const [],
    this.todayVisits = const [],
    this.recentVisits = const [],
    this.upcomingVisits = const [],
    this.recentReviews = const [],
    this.visitTrend = const [],
    this.alerts = const [],
    required this.ownerName,
    this.ownerPhone,
    this.ownerAvatarUrl,
    required this.onboarding,
  });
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
}

class OwnerOnboardingStep {
  final String id;
  final String title;
  final bool completed;
  final String action;
  final int? listingId;

  const OwnerOnboardingStep({
    required this.id,
    required this.title,
    required this.completed,
    required this.action,
    this.listingId,
  });
}

class OwnerDashboardStatistics {
  final int totalListings;
  final int availableListings;
  final int rentedListings;
  final int draftListings;
  final int listingsNeedingAttention;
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
    this.draftListings = 0,
    this.listingsNeedingAttention = 0,
    this.pendingVisits = 0,
    this.upcomingVisits = 0,
    this.todayVisits = 0,
    this.totalReviews = 0,
    this.publishedReviews = 0,
    this.averageRating = 0,
    this.unansweredReviews = 0,
  });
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
}


class OwnerVisitTrendPoint {
  final String date;
  final String label;
  final int count;

  const OwnerVisitTrendPoint({
    required this.date,
    required this.label,
    required this.count,
  });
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
}

class OwnerVisitTrendPoint {
  final String date;
  final String label;
  final int count;

  const OwnerVisitTrendPoint({
    required this.date,
    required this.label,
    required this.count,
  });
}
