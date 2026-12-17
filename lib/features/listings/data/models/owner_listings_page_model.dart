import '../../domain/entities/listing.dart';
import '../../domain/entities/owner_listings_page.dart';

class OwnerListingsPageModel extends OwnerListingsPage {
  const OwnerListingsPageModel({
    required super.items,
    required super.total,
    required super.currentPage,
    required super.lastPage,
    required super.perPage,
    required super.hasMore,
    required super.summary,
  });

  factory OwnerListingsPageModel.fromJson(Map<String, dynamic> json) {
    final rawItems = json['data'];
    final rawPagination = json['pagination'];
    final pagination = rawPagination is Map
        ? Map<String, dynamic>.from(rawPagination)
        : const <String, dynamic>{};
    final rawSummary = json['summary'];
    final summary = rawSummary is Map
        ? rawSummary.map(
            (key, value) => MapEntry(key.toString(), (value as num?)?.toInt() ?? 0),
          )
        : const <String, int>{};

    return OwnerListingsPageModel(
      items: rawItems is List
          ? rawItems
              .whereType<Map>()
              .map((item) => Listing.fromJson(Map<String, dynamic>.from(item)))
              .toList(growable: false)
          : const [],
      total: (pagination['total'] as num?)?.toInt() ?? 0,
      currentPage: (pagination['current_page'] as num?)?.toInt() ?? 1,
      lastPage: (pagination['last_page'] as num?)?.toInt() ?? 1,
      perPage: (pagination['per_page'] as num?)?.toInt() ?? 15,
      hasMore: pagination['has_more'] == true,
      summary: Map.unmodifiable(summary),
    );
  }
}
