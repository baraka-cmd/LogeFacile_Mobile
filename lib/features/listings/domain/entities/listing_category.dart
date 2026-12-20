/// Catégorie immobilière affichée dans le catalogue LogeFacile.
class ListingCategory {
  const ListingCategory({
    required this.id,
    required this.name,
    required this.slug,
    required this.icon,
    this.listingsCount = 0,
    this.isFeatured = false,
    this.position = 0,
  });

  final int id;
  final String name;
  final String slug;
  final String icon;
  final int listingsCount;
  final bool isFeatured;
  final int position;

  factory ListingCategory.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final count = json['listings_count'];
    final position = json['position'];
    return ListingCategory(
      id: id is num ? id.toInt() : 0,
      name: json['name']?.toString() ?? 'Logement',
      slug: json['slug']?.toString() ?? '',
      icon: json['icon']?.toString() ?? 'home_work',
      listingsCount: count is num ? count.toInt() : 0,
      isFeatured: json['is_featured'] == true,
      position: position is num ? position.toInt() : 0,
    );
  }
}
