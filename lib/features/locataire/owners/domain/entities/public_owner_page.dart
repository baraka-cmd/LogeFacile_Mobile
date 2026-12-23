import '../../../../shared/listings/domain/entities/listing.dart';
import 'public_owner.dart';

class PublicOwnerPage {
  const PublicOwnerPage({
    required this.owners,
    required this.currentPage,
    required this.hasMore,
  });

  final List<PublicOwner> owners;
  final int currentPage;
  final bool hasMore;
}

class PublicOwnerDetails {
  const PublicOwnerDetails({
    required this.owner,
    required this.listings,
    required this.currentPage,
    required this.hasMore,
  });

  final PublicOwner owner;
  final List<Listing> listings;
  final int currentPage;
  final bool hasMore;
}
