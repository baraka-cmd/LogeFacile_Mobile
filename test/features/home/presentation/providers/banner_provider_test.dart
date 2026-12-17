import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/home/data/models/banner_model.dart';
import 'package:logefacile/features/home/data/sources/banner_api.dart';
import 'package:logefacile/features/home/presentation/providers/banner_provider.dart';

void main() {
  test('retries a failed first banner request during home startup', () async {
    final api = _RetryingBannerApi();
    final provider = BannerProvider(bannerApi: api);
    addTearDown(provider.dispose);

    await provider.loadBanners();

    expect(api.attempts, 2);
    expect(provider.status, BannerStatus.loaded);
    expect(provider.homeTopBanners.map((banner) => banner.id), [7]);
    expect(provider.errorMessage, isNull);
  });
}

class _RetryingBannerApi extends BannerApi {
  _RetryingBannerApi() : super(dio: Dio());

  int attempts = 0;

  @override
  Future<List<BannerModel>> getBanners({String? position}) async {
    attempts++;
    if (attempts == 1) throw Exception('Temporary network error');

    return const [BannerModel(id: 7, title: 'Bienvenue', position: 'home_top')];
  }
}
