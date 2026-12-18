import 'listing.dart';

class OwnerListingsPage {
  const OwnerListingsPage({
    required this.items,
    required this.total,
    required this.currentPage,
    required this.lastPage,
    required this.perPage,
    required this.hasMore,
    required this.summary,
  });

  final List<Listing> items;
  final int total;
  final int currentPage;
  final int lastPage;
  final int perPage;
  final bool hasMore;
  final Map<String, int> summary;
}
