import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/shared/home/data/models/banner_model.dart';
import 'package:logefacile/features/shared/home/data/sources/banner_api.dart';
import 'package:logefacile/features/shared/home/presentation/providers/banner_provider.dart';

void main() {
  test('does not reuse another audience cached banners after role switch', () async {
    final api = _AudienceBannerApi();
    final provider = BannerProvider(bannerApi: api);
    addTearDown(provider.dispose);

    await provider.loadBanners(audience: 'tenant');
    expect(provider.homeTopBanners, hasLength(1));

    api.failOwnerRequests = true;
    await provider.loadBanners(audience: 'owner');

    expect(provider.homeTopBanners, isEmpty);
    expect(provider.status, BannerStatus.error);
  });

  test('requests banners for the intended audience and retries once', () async {
    final api = _RetryingBannerApi();
    final provider = BannerProvider(bannerApi: api);
    addTearDown(provider.dispose);

    await provider.loadBanners(audience: 'tenant');

    expect(api.audiences, ['tenant', 'tenant']);

    expect(api.attempts, 2);
    expect(provider.status, BannerStatus.loaded);
    expect(provider.homeTopBanners.map((banner) => banner.id), [7]);
    expect(provider.errorMessage, isNull);
  });
}

class _RetryingBannerApi extends BannerApi {
  _RetryingBannerApi() : super();

  int attempts = 0;
  final List<String> audiences = [];

  @override
  Future<List<BannerModel>> getBanners({
    String? position,
    String audience = 'all',
  }) async {
    attempts++;
    audiences.add(audience);
    if (attempts == 1) throw Exception('Temporary network error');

    return const [BannerModel(id: 7, title: 'Bienvenue', position: 'home_top')];
  }
}

class _AudienceBannerApi extends BannerApi {
  _AudienceBannerApi() : super();

  bool failOwnerRequests = false;

  @override
  Future<List<BannerModel>> getBanners({
    String? position,
    String audience = 'all',
  }) async {
    if (audience == 'owner' && failOwnerRequests) {
      throw Exception('Owner banners unavailable');
    }
    return [
      BannerModel(
        id: 8,
        title: 'Bannière locataire',
        position: 'home_top',
        audience: audience,
      ),
    ];
  }
}
