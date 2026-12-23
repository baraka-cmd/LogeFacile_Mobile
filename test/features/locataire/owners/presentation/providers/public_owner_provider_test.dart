import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/shared/listings/domain/entities/listing.dart';
import 'package:logefacile/features/locataire/owners/data/sources/public_owner_api.dart';
import 'package:logefacile/features/locataire/owners/domain/entities/public_owner_page.dart';
import 'package:logefacile/features/locataire/owners/domain/entities/public_owner.dart';
import 'package:logefacile/features/locataire/owners/presentation/providers/public_owner_provider.dart';

void main() {
  test(
    'initial owner list loads and cached owners survive refresh failure',
    () async {
      final api = _FakePublicOwnerApi();
      final provider = PublicOwnerProvider(api: api);
      addTearDown(provider.dispose);

      await provider.loadOwners();
      expect(provider.owners, hasLength(2));

      api.failNext = true;
      await provider.loadOwners(refresh: true);

      expect(provider.owners, hasLength(2));
      expect(provider.error, isNotNull);
    },
  );

  test('owner details keep listings scoped to the selected owner', () async {
    final provider = PublicOwnerProvider(api: _FakePublicOwnerApi());

    await provider.loadOwners(refresh: true);
    expect(provider.owners.map((owner) => owner.id), [4, 9]);

    await provider.loadOwnerDetails(9);
    expect(provider.selectedOwner?.name, 'Aline');
    expect(provider.ownerListings.map((listing) => listing.id), [22]);
  });
}

class _FakePublicOwnerApi extends PublicOwnerApi {
  _FakePublicOwnerApi() : super();

  bool failNext = false;

  @override
  Future<PublicOwnerPage> list({int page = 1, String? query}) async {
    if (failNext) {
      failNext = false;
      throw Exception('Erreur réseau simulée.');
    }
    return const PublicOwnerPage(
      owners: [
        PublicOwner(id: 4, name: 'Jean', listingsCount: 2),
        PublicOwner(id: 9, name: 'Aline', listingsCount: 1),
      ],
      currentPage: 1,
      hasMore: false,
    );
  }

  @override
  Future<PublicOwnerDetails> getById(int ownerId, {int page = 1}) async =>
      PublicOwnerDetails(
        owner: PublicOwner(
          id: ownerId,
          name: ownerId == 9 ? 'Aline' : 'Jean',
          listingsCount: 1,
        ),
        listings: [
          Listing(
            id: ownerId == 9 ? 22 : 11,
            ownerId: ownerId,
            title: 'Logement',
            neighborhood: 'Katindo',
            monthlyRent: 180,
            currency: 'USD',
            bedrooms: 2,
            description: 'Logement disponible.',
            status: 'published',
            availabilityStatus: 'available',
          ),
        ],
        currentPage: page,
        hasMore: false,
      );
}
