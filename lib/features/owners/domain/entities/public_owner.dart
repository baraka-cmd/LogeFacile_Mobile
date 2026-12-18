class PublicOwner {
  const PublicOwner({
    required this.id,
    required this.name,
    required this.listingsCount,
    this.city,
    this.country,
    this.avatarUrl,
    this.publicPhone,
  });

  final int id;
  final String name;
  final int listingsCount;
  final String? city;
  final String? country;
  final String? avatarUrl;
  final String? publicPhone;

  String get location => [
    if (city?.trim().isNotEmpty == true) city!.trim(),
    if (country?.trim().isNotEmpty == true) country!.trim(),
  ].join(', ');

  factory PublicOwner.fromJson(Map<String, dynamic> json) => PublicOwner(
    id: (json['id'] as num).toInt(),
    name: json['name']?.toString() ?? 'Propriétaire',
    listingsCount: (json['listings_count'] as num? ?? 0).toInt(),
    city: json['city']?.toString(),
    country: json['country']?.toString(),
    avatarUrl: json['avatar_url']?.toString(),
    publicPhone: json['public_phone']?.toString(),
  );
}
