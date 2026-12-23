import '../../domain/entities/public_owner_page.dart';
import '../../domain/repositories/public_owner_repository.dart';
import '../sources/public_owner_api.dart';

class PublicOwnerRepositoryImpl implements PublicOwnerRepository {
  PublicOwnerRepositoryImpl({PublicOwnerApi? api})
    : _api = api ?? PublicOwnerApi();

  final PublicOwnerApi _api;

  @override
  Future<PublicOwnerPage> list({int page = 1, String? query}) =>
      _api.list(page: page, query: query);

  @override
  Future<PublicOwnerDetails> getById(int ownerId, {int page = 1}) =>
      _api.getById(ownerId, page: page);
}
