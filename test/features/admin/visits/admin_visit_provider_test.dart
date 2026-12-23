import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/admin/visits/data/sources/admin_visit_api.dart';
import 'package:logefacile/features/admin/visits/presentation/providers/admin_visit_provider.dart';

class _DelayedAdminVisitApi extends AdminVisitApi {
  final firstResponse = Completer<Map<String, dynamic>>();
  final requests = <Map<String, String>>[];

  @override
  Future<Map<String, dynamic>> visits(Map<String, String> filters) {
    requests.add(Map.of(filters));
    if (requests.length == 1) return firstResponse.future;
    return Future.value(_visitPage());
  }

  @override
  Future<Map<String, dynamic>> owners(Map<String, String> filters) async => {
    'success': true,
    'data': const [],
    'pagination': {
      'current_page': 1,
      'last_page': 1,
      'per_page': 25,
      'total': 0,
    },
  };
}

Map<String, dynamic> _visitPage() => {
  'success': true,
  'data': const [],
  'summary': const {},
  'pagination': {'current_page': 1, 'last_page': 1, 'per_page': 25, 'total': 0},
};

void main() {
  test(
    'queues the latest visit filter while the first request is in flight',
    () async {
      final api = _DelayedAdminVisitApi();
      final provider = AdminVisitProvider(api: api);
      addTearDown(provider.dispose);

      final initialLoad = provider.loadVisits();
      expect(api.requests, [
        {'per_page': '25', 'page': '1'},
      ]);

      provider.visitFilters['has_dispute'] = 'true';
      await provider.loadVisits();
      expect(api.requests, hasLength(1));

      api.firstResponse.complete(_visitPage());
      await initialLoad;

      expect(api.requests, hasLength(2));
      expect(api.requests.last['has_dispute'], 'true');
      expect(provider.isLoading, isFalse);
    },
  );
}
