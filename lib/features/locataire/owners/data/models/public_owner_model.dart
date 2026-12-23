import '../../domain/entities/public_owner.dart';

class PublicOwnerModel extends PublicOwner {
  const PublicOwnerModel({
    required super.id,
    required super.name,
    required super.listingsCount,
    super.city,
    super.country,
    super.avatarUrl,
    super.publicPhone,
  });

  factory PublicOwnerModel.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    final rawCount = json['listings_count'];
    final id = rawId is num ? rawId.toInt() : int.tryParse('$rawId');
    if (id == null || id <= 0) {
      throw const FormatException('Identifiant du propriétaire invalide.');
    }
    final count = rawCount is num
        ? rawCount.toInt()
        : int.tryParse(rawCount?.toString() ?? '') ?? 0;
    return PublicOwnerModel(
      id: id,
      name: json['name']?.toString().trim().isNotEmpty == true
          ? json['name'].toString().trim()
          : 'Propriétaire',
      listingsCount: count < 0 ? 0 : count,
      city: json['city']?.toString(),
      country: json['country']?.toString(),
      avatarUrl: json['avatar_url']?.toString(),
      publicPhone: json['public_phone']?.toString(),
    );
  }
}
