import '../entities/public_owner_page.dart';

abstract interface class PublicOwnerRepository {
  Future<PublicOwnerPage> list({int page = 1, String? query});

  Future<PublicOwnerDetails> getById(int ownerId, {int page = 1});
}
