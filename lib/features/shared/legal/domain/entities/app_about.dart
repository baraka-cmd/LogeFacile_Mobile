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
      socialLinks: Map.unmodifiable(links),
      features: features,
      cachedAt: DateTime.tryParse(optionalString('_cached_at') ?? ''),
      isStale: isStale,
    );
  }
}
