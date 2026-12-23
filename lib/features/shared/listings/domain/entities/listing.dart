import '../../../../../core/services/api_media_url_resolver.dart';

class Listing {
  static const propertyTypes = ['apartment', 'house', 'studio', 'villa'];

  final int id;
  final int? ownerId;
  final String title;
  final String? propertyType;
  final String neighborhood;
  final String? province;
  final String? city;
  final String? territory;
  final String? commune;
  final double monthlyRent;
  final String currency;
  final int? bedrooms;
  final String description;
  final String status;
  final String availabilityStatus;
  final String moderationStatus;
  final String? moderationReason;
  final DateTime? archivedAt;
  final String? photoUrl;
  final List<ListingPhoto> photos;
  final List<String> photoUrls;
  final int favoritesCount;
  final int visitsCount;
  final int visitRequestsCount;
  final int confirmedVisitsCount;
  final int completedVisitsCount;
  final String? ownerName;
  final String? ownerPhone;
  final DateTime? favoritedAt;
  final bool isUnavailable;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const Listing({
    required this.id,
    this.ownerId,
    required this.title,
    this.propertyType = 'apartment',
    required this.neighborhood,
    this.province,
    this.city,
    this.territory,
    this.commune,
    required this.monthlyRent,
    required this.currency,
    required this.bedrooms,
    required this.description,
    required this.status,
    required this.availabilityStatus,
    this.moderationStatus = 'normal',
    this.moderationReason,
    this.archivedAt,
    this.photoUrl,
    this.photos = const [],
    this.photoUrls = const [],
    this.favoritesCount = 0,
    this.visitsCount = 0,
    this.visitRequestsCount = 0,
    this.confirmedVisitsCount = 0,
    this.completedVisitsCount = 0,
    this.ownerName,
    this.ownerPhone,
    this.favoritedAt,
    this.isUnavailable = false,
    this.createdAt,
    this.updatedAt,
  });

  bool get isDraft => status == 'draft';
  bool get isPublished => status == 'published';
  bool get isRented => availabilityStatus == 'rented';
  bool get isAvailable => availabilityStatus == 'available';
  bool get isArchived => archivedAt != null;
  List<String> get galleryUrls => photos.isNotEmpty
      ? photos.map((photo) => photo.url).toList(growable: false)
      : photoUrls.isNotEmpty
      ? photoUrls
      : photoUrl == null
      ? const []
      : [photoUrl!];

  String get propertyTypeLabel => propertyTypeName(propertyType);
  String get locationLabel => [
    province,
    city,
    territory,
    commune,
    neighborhood,
  ].where((part) => part != null && part.trim().isNotEmpty).join(' · ');

  static String propertyTypeName(String? propertyType) =>
      switch (propertyType) {
        'house' => 'Maison',
        'studio' => 'Studio',
        'villa' => 'Villa',
        'apartment' => 'Appartement',
        _ => 'Type à compléter',
      };

  factory Listing.fromJson(Map<String, dynamic> json) {
    final photo = json['photo'];
    final owner = json['proprietaire'];
    final photos = (json['photos'] is List ? json['photos'] as List : const [])
        .whereType<Map>()
        .map((item) => ListingPhoto.fromJson(Map<String, dynamic>.from(item)))
        .where((item) => item.url.isNotEmpty)
        .toList();
    final photoUrls =
        (json['photos'] is List ? json['photos'] as List : const [])
            .whereType<Map>()
            .map((item) => ApiMediaUrlResolver.resolve(item['url']?.toString()))
            .whereType<String>()
            .where((url) => url.isNotEmpty)
            .toList();
    final primaryPhotoUrl = ApiMediaUrlResolver.resolve(
      (photo is Map ? photo['url']?.toString() : null) ??
          (json['photo_url'] ?? json['image_url'])?.toString(),
    );
    return Listing(
      id: (json['id'] as num).toInt(),
      ownerId: (json['owner_id'] as num?)?.toInt(),
      title: json['title']?.toString() ?? '',
      propertyType: json.containsKey('property_type')
          ? json['property_type'] as String?
          : 'apartment',
      neighborhood: json['neighborhood']?.toString() ?? '',
      province: json['province']?.toString(),
      city: json['city']?.toString(),
      territory: json['territory']?.toString(),
      commune: json['commune']?.toString(),
      monthlyRent: (json['monthly_rent'] as num?)?.toDouble() ?? 0,
      currency: json['currency'] as String? ?? 'USD',
      bedrooms: (json['bedrooms'] as num?)?.toInt(),
      description: json['description']?.toString() ?? '',
      status: json['status'] as String? ?? 'draft',
      availabilityStatus: json['availability_status'] as String? ?? 'available',
      moderationStatus: json['moderation_status'] as String? ?? 'normal',
      moderationReason: json['moderation_reason'] as String?,
      archivedAt: DateTime.tryParse(json['archived_at']?.toString() ?? ''),
      photoUrl: primaryPhotoUrl ?? (photoUrls.isEmpty ? null : photoUrls.first),
      photos: photos,
      photoUrls: photoUrls,
      favoritesCount: (json['favorites_count'] as num?)?.toInt() ?? 0,
      visitsCount:
          (json['visit_requests_count'] as num?)?.toInt() ??
          (json['visits_count'] as num?)?.toInt() ??
          0,
      visitRequestsCount:
          (json['visit_requests_count'] as num?)?.toInt() ??
          (json['visits_count'] as num?)?.toInt() ??
          0,
      confirmedVisitsCount:
          (json['confirmed_visits_count'] as num?)?.toInt() ?? 0,
      completedVisitsCount:
          (json['completed_visits_count'] as num?)?.toInt() ?? 0,
      ownerName: owner is Map<String, dynamic> ? owner['nom'] as String? : null,
      ownerPhone: owner is Map<String, dynamic>
          ? owner['telephone'] as String?
          : null,
      favoritedAt: DateTime.tryParse(json['favorited_at']?.toString() ?? ''),
      isUnavailable: json['is_unavailable'] as bool? ?? false,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
      updatedAt: DateTime.tryParse(json['updated_at']?.toString() ?? ''),
    );
  }
}

class ListingPhoto {
  const ListingPhoto({
    required this.id,
    required this.url,
    this.mimeType,
    this.position = 0,
  });

  final int? id;
  final String url;
  final String? mimeType;
  final int position;

  factory ListingPhoto.fromJson(Map<String, dynamic> json) => ListingPhoto(
    id: (json['id'] as num?)?.toInt(),
    url: ApiMediaUrlResolver.resolve(json['url']?.toString()) ?? '',
    mimeType: json['mime_type']?.toString(),
    position: (json['position'] as num?)?.toInt() ?? 0,
  );
}
