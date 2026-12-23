import '../../../../../core/services/api_media_url_resolver.dart';
import '../../../listings/domain/entities/listing.dart';

class ReviewEligibility {
  const ReviewEligibility({
    required this.canReview,
    required this.status,
    this.experienceType,
  });

  final bool canReview;
  final String status;
  final String? experienceType;

  factory ReviewEligibility.fromJson(Map<String, dynamic> json) =>
      ReviewEligibility(
        canReview: json['can_review'] == true,
        status: json['review_status']?.toString() ?? 'not_eligible',
        experienceType: json['review_experience_type']?.toString(),
      );
}

class ListingReviewEntry {
  const ListingReviewEntry({
    required this.id,
    required this.listingId,
    required this.rating,
    required this.content,
    required this.experienceType,
    required this.tenantName,
    this.listingTitle,
    this.listingNeighborhood,
    this.title,
    this.createdAt,
    this.images = const [],
    this.response,
    this.responseCreatedAt,
    this.avatarUrl,
    this.status = 'published',
    this.conditionRating,
    this.listingAccuracyRating,
    this.locationRating,
    this.ownerBehaviorRating,
    this.valueRating,
    this.responseUpdatedAt,
    this.visitReference,
    this.visitScheduledAt,
    this.visitCompletedAt,
    this.listingPhotoUrl,
    this.monthlyRent,
    this.currency,
    this.bedrooms,
  });

  final int id;
  final int listingId;
  final int rating;
  final String content;
  final String experienceType;
  final String tenantName;
  final String? listingTitle;
  final String? listingNeighborhood;
  final String? title;
  final DateTime? createdAt;
  final List<String> images;
  final String? response;
  final DateTime? responseCreatedAt;
  final String? avatarUrl;
  final String status;
  final int? conditionRating;
  final int? listingAccuracyRating;
  final int? locationRating;
  final int? ownerBehaviorRating;
  final int? valueRating;
  final DateTime? responseUpdatedAt;
  final String? visitReference;
  final DateTime? visitScheduledAt;
  final DateTime? visitCompletedAt;
  final String? listingPhotoUrl;
  final double? monthlyRent;
  final String? currency;
  final int? bedrooms;

  factory ListingReviewEntry.fromJson(Map<String, dynamic> json) {
    final tenant = json['tenant'] is Map
        ? Map<String, dynamic>.from(json['tenant'] as Map)
        : const <String, dynamic>{};
    final response = json['response'] is Map
        ? Map<String, dynamic>.from(json['response'] as Map)
        : null;
    final listing = json['listing'] is Map
        ? Map<String, dynamic>.from(json['listing'] as Map)
        : null;
    final visit = json['visit'] is Map
        ? Map<String, dynamic>.from(json['visit'] as Map)
        : null;
    return ListingReviewEntry(
      id: (json['id'] as num).toInt(),
      listingId: (json['listing_id'] as num).toInt(),
      rating: (json['rating'] as num).toInt(),
      content: json['content']?.toString() ?? '',
      experienceType: json['experience_type']?.toString() ?? 'visit',
      tenantName: tenant['name']?.toString() ?? 'Locataire',
      listingTitle: listing?['title']?.toString(),
      listingNeighborhood: listing?['neighborhood']?.toString(),
      title: json['title']?.toString(),
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
      images: (json['images'] as List? ?? const [])
          .whereType<Map>()
          .map((image) => ApiMediaUrlResolver.resolve(image['url']?.toString()))
          .whereType<String>()
          .where((url) => url.isNotEmpty)
          .toList(growable: false),
      response: response?['content']?.toString(),
      responseCreatedAt: DateTime.tryParse(
        response?['created_at']?.toString() ?? '',
      ),
      avatarUrl: tenant['avatar_url']?.toString(),
      status: json['status']?.toString() ?? 'published',
      conditionRating: (json['condition_rating'] as num?)?.toInt(),
      listingAccuracyRating: (json['listing_accuracy_rating'] as num?)?.toInt(),
      locationRating: (json['location_rating'] as num?)?.toInt(),
      ownerBehaviorRating: (json['owner_behavior_rating'] as num?)?.toInt(),
      valueRating: (json['value_rating'] as num?)?.toInt(),
      responseUpdatedAt: DateTime.tryParse(
        response?['updated_at']?.toString() ?? '',
      ),
      visitReference: visit?['reference']?.toString(),
      visitScheduledAt: DateTime.tryParse(
        visit?['scheduled_at']?.toString() ?? '',
      ),
      visitCompletedAt: DateTime.tryParse(
        visit?['completed_at']?.toString() ?? '',
      ),
      listingPhotoUrl: ApiMediaUrlResolver.resolve(
        listing?['photo_url']?.toString() ??
            (listing?['photo'] is Map
                ? (listing?['photo'] as Map)['url']?.toString()
                : null),
      ),
      monthlyRent: (listing?['monthly_rent'] as num?)?.toDouble(),
      currency: listing?['currency']?.toString(),
      bedrooms: (listing?['bedrooms'] as num?)?.toInt(),
    );
  }
}

class ListingReviewSummary {
  const ListingReviewSummary({
    this.averageRating = 0,
    this.totalReviews = 0,
    this.reviewsWithPhotos = 0,
    this.distribution = const {},
  });

  final double averageRating;
  final int totalReviews;
  final int reviewsWithPhotos;
  final Map<int, int> distribution;

  factory ListingReviewSummary.fromJson(Map<String, dynamic>? json) {
    final counts = json?['rating_distribution'] is Map
        ? Map<String, dynamic>.from(json!['rating_distribution'] as Map)
        : const <String, dynamic>{};
    return ListingReviewSummary(
      averageRating: (json?['average_rating'] as num?)?.toDouble() ?? 0,
      totalReviews: (json?['total_reviews'] as num?)?.toInt() ?? 0,
      reviewsWithPhotos: (json?['reviews_with_photos'] as num?)?.toInt() ?? 0,
      distribution: {
        for (var rating = 1; rating <= 5; rating++)
          rating: (counts['$rating'] as num?)?.toInt() ?? 0,
      },
    );
  }
}

class OwnerReviewSummary {
  const OwnerReviewSummary({
    this.totalReviews = 0,
    this.averageRating = 0,
    this.publishedReviews = 0,
    this.unansweredReviews = 0,
    this.pendingReviews = 0,
    this.hiddenReviews = 0,
    this.negativeReviews = 0,
    this.evaluatedListings = 0,
    this.ratingDistribution = const {},
  });

  final int totalReviews;
  final double averageRating;
  final int publishedReviews;
  final int unansweredReviews;
  final int pendingReviews;
  final int hiddenReviews;
  final int negativeReviews;
  final int evaluatedListings;
  final Map<int, int> ratingDistribution;

  factory OwnerReviewSummary.fromJson(Map<String, dynamic> json) =>
      OwnerReviewSummary(
        totalReviews: (json['total_reviews'] as num?)?.toInt() ?? 0,
        averageRating: (json['average_rating'] as num?)?.toDouble() ?? 0,
        publishedReviews: (json['published_reviews'] as num?)?.toInt() ?? 0,
        unansweredReviews: (json['unanswered_reviews'] as num?)?.toInt() ?? 0,
        pendingReviews: (json['pending_reviews'] as num?)?.toInt() ?? 0,
        hiddenReviews: (json['hidden_reviews'] as num?)?.toInt() ?? 0,
        negativeReviews: (json['negative_reviews'] as num?)?.toInt() ?? 0,
        evaluatedListings: (json['evaluated_listings'] as num?)?.toInt() ?? 0,
        ratingDistribution: {
          for (var rating = 1; rating <= 5; rating++)
            rating:
                ((json['rating_distribution'] as Map?)?['$rating'] as num?)
                    ?.toInt() ??
                0,
        },
      );
}

class OwnerListingReviewSummary {
  const OwnerListingReviewSummary({
    required this.listing,
    required this.reviewsCount,
    required this.averageRating,
    required this.unansweredReviewsCount,
    this.reviewsWithPhotosCount = 0,
    this.ratingDistribution = const {},
    this.lastReviewAt,
  });

  final Listing listing;
  final int reviewsCount;
  final double averageRating;
  final int unansweredReviewsCount;
  final int reviewsWithPhotosCount;
  final Map<int, int> ratingDistribution;
  final DateTime? lastReviewAt;

  factory OwnerListingReviewSummary.fromJson(Map<String, dynamic> json) =>
      OwnerListingReviewSummary(
        listing: Listing.fromJson(
          Map<String, dynamic>.from(json['listing'] as Map),
        ),
        reviewsCount: (json['reviews_count'] as num?)?.toInt() ?? 0,
        averageRating: (json['average_rating'] as num?)?.toDouble() ?? 0,
        unansweredReviewsCount:
            (json['unanswered_reviews_count'] as num?)?.toInt() ?? 0,
        reviewsWithPhotosCount:
            (json['reviews_with_photos_count'] as num?)?.toInt() ?? 0,
        ratingDistribution: {
          for (var rating = 1; rating <= 5; rating++)
            rating:
                ((json['rating_distribution'] as Map?)?['$rating'] as num?)
                    ?.toInt() ??
                0,
        },
        lastReviewAt: DateTime.tryParse(
          json['last_review_at']?.toString() ?? '',
        ),
      );
}
