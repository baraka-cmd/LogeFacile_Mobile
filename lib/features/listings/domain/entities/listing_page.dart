import 'listing.dart';

class ListingPage {
  const ListingPage({
    required this.listings,
    required this.currentPage,
    required this.hasMore,
  });

  final List<Listing> listings;
  final int currentPage;
  final bool hasMore;
}
