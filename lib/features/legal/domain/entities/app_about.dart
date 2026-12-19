class AppRealEstateConfig {
  const AppRealEstateConfig({
    this.allowedCurrencies = const ['USD', 'CDF'],
    this.defaultCurrency = 'USD',
    this.maxListingImages = 8,
    this.maxImageSizeKb = 5120,
    this.minimumTitleLength = 5,
    this.minimumDescriptionLength = 10,
    this.requirePhotoForPublication = true,
  });

  final List<String> allowedCurrencies;
  final String defaultCurrency;
  final int maxListingImages;
  final int maxImageSizeKb;
  final int minimumTitleLength;
  final int minimumDescriptionLength;
  final bool requirePhotoForPublication;

  factory AppRealEstateConfig.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const AppRealEstateConfig();
    final rawCurrencies = json['allowed_currencies'];
    final currencies = rawCurrencies is List
        ? rawCurrencies.map((value) => value.toString()).where((value) => value.isNotEmpty).toSet().toList()
        : const ['USD', 'CDF'];
    return AppRealEstateConfig(
      allowedCurrencies: currencies.isEmpty ? const ['USD', 'CDF'] : List.unmodifiable(currencies),
      defaultCurrency: json['default_currency']?.toString() ?? 'USD',
      maxListingImages: (json['max_listing_images'] as num?)?.toInt() ?? 8,
      maxImageSizeKb: (json['max_image_size_kb'] as num?)?.toInt() ?? 5120,
      minimumTitleLength: (json['minimum_title_length'] as num?)?.toInt() ?? 5,
      minimumDescriptionLength: (json['minimum_description_length'] as num?)?.toInt() ?? 10,
      requirePhotoForPublication: json['require_photo_for_publication'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
    'allowed_currencies': allowedCurrencies,
    'default_currency': defaultCurrency,
    'max_listing_images': maxListingImages,
    'max_image_size_kb': maxImageSizeKb,
    'minimum_title_length': minimumTitleLength,
    'minimum_description_length': minimumDescriptionLength,
    'require_photo_for_publication': requirePhotoForPublication,
  };
}

class AppAboutFeature {
  const AppAboutFeature({
    required this.title,
    required this.description,
    this.icon,
  });

  final String title;
  final String description;
  final String? icon;

  factory AppAboutFeature.fromJson(Map<String, dynamic> json) {
    return AppAboutFeature(
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      icon: json['icon']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'title': title,
    'description': description,
    'icon': icon,
  };
}

class AppAbout {
  const AppAbout({
    this.name = 'LogeFacile',
    this.description = 'Plateforme de mise en relation immobilière',
    this.mission = '',
    this.logoUrl,
    this.website,
    this.contactEmail,
    this.contactPhone,
    this.contactAddress,
    this.realEstate = const AppRealEstateConfig(),
    this.socialLinks = const {},
    this.features = const [],
    this.cachedAt,
    this.isStale = false,
  });

  final String name;
  final String description;
  final String mission;
  final String? logoUrl;
  final String? website;
  final String? contactEmail;
  final String? contactPhone;
  final String? contactAddress;
  final AppRealEstateConfig realEstate;
  final Map<String, String> socialLinks;
  final List<AppAboutFeature> features;
  final DateTime? cachedAt;
  final bool isStale;

  AppAbout copyWith({DateTime? cachedAt, bool? isStale}) => AppAbout(
    name: name,
    description: description,
    mission: mission,
    logoUrl: logoUrl,
    website: website,
    contactEmail: contactEmail,
    contactPhone: contactPhone,
    contactAddress: contactAddress,
    realEstate: realEstate,
    socialLinks: socialLinks,
    features: features,
    cachedAt: cachedAt ?? this.cachedAt,
    isStale: isStale ?? this.isStale,
  );

  Map<String, dynamic> toJson() => {
    'name': name,
    'description': description,
    'mission': mission,
    'logo_url': logoUrl,
    'website': website,
    'contact_email': contactEmail,
    'contact_phone': contactPhone,
    'contact_address': contactAddress,
    'real_estate': realEstate.toJson(),
    'social_links': socialLinks,
    'features': features.map((feature) => feature.toJson()).toList(),
    '_cached_at': cachedAt?.toIso8601String(),
  };

  factory AppAbout.fromJson(Map<String, dynamic> json, {bool isStale = false}) {
    final rawLinks = json['social_links'];
    final links = <String, String>{};
    if (rawLinks is Map) {
      for (final entry in rawLinks.entries) {
        final value = entry.value?.toString().trim() ?? '';
        if (value.isNotEmpty) links[entry.key.toString()] = value;
      }
    }

    final rawFeatures = json['features'];
    final features = rawFeatures is List
        ? rawFeatures
              .whereType<Map>()
              .map((item) => AppAboutFeature.fromJson(Map<String, dynamic>.from(item)))
              .where((item) => item.title.isNotEmpty)
              .toList(growable: false)
        : const <AppAboutFeature>[];

    String? optionalString(String key) {
      final value = json[key]?.toString().trim();
      return value == null || value.isEmpty ? null : value;
    }

    return AppAbout(
      name: optionalString('name') ?? 'LogeFacile',
      description: optionalString('description') ?? 'Plateforme de mise en relation immobilière',
      mission: optionalString('mission') ?? '',
      logoUrl: optionalString('logo_url'),
      website: optionalString('website'),
      contactEmail: optionalString('contact_email'),
      contactPhone: optionalString('contact_phone'),
      contactAddress: optionalString('contact_address'),
      realEstate: AppRealEstateConfig.fromJson(
        json['real_estate'] is Map ? Map<String, dynamic>.from(json['real_estate'] as Map) : null,
      ),
      socialLinks: Map.unmodifiable(links),
      features: features,
      cachedAt: DateTime.tryParse(optionalString('_cached_at') ?? ''),
      isStale: isStale,
    );
  }
}
