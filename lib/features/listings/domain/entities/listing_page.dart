import 'listing.dart';

class ListingPage {
  const ListingPage({
    required this.listings,
    required this.currentPage,
    required this.hasMore,
    this.total = 0,
    this.perPage = 15,
    this.lastPage = 1,
  });

  final List<Listing> listings;
  final int currentPage;
  final bool hasMore;
  final int total;
  final int perPage;
  final int lastPage;

  int get totalResults => total;
}
