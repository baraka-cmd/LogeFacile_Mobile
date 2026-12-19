import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/admin/domain/entities/admin_user.dart';
import 'package:logefacile/features/admin/domain/repositories/admin_user_repository.dart';
import 'package:logefacile/features/admin/presentation/providers/admin_user_provider.dart';

void main() {
  test('maps soft-deleted accounts to the dedicated status', () {
    expect(AdminUserStatus.fromCode('deleted'), AdminUserStatus.deleted);
  });

  group('AdminUserProvider activity pagination', () {
    test('loads once, appends the next page and clears cached activity', () async {
      final repository = _ActivityRepositoryFake();
      final provider = AdminUserProvider(repository: repository);

      await provider.loadUserActivity(42, 'visits');

      expect(repository.calls, 1);
      expect(
        (provider.userActivityPages['42:visits']!['data'] as List),
        hasLength(1),
      );
      expect(provider.isLoadingUserActivity(42, 'visits'), isFalse);

      // Une section déjà chargée ne déclenche pas une deuxième requête.
      await provider.loadUserActivity(42, 'visits');
      expect(repository.calls, 1);

      await provider.loadUserActivity(42, 'visits', loadMore: true);

      final page = provider.userActivityPages['42:visits']!;
      expect(page['data'], hasLength(2));
      expect((page['pagination'] as Map)['current_page'], 2);
      expect((page['pagination'] as Map)['has_more'], isFalse);

      provider.clearUserActivity(42);
      expect(provider.userActivityPages.containsKey('42:visits'), isFalse);
      provider.dispose();
    });

    test('exposes an activity loading error so the screen can offer retry', () async {
      final repository = _ActivityRepositoryFake()..shouldFail = true;
      final provider = AdminUserProvider(repository: repository);

      await provider.loadUserActivity(42, 'support');

      expect(
        provider.userActivityError(42, 'support'),
        'activity unavailable',
      );
      expect(provider.isLoadingUserActivity(42, 'support'), isFalse);
      provider.dispose();
    });
  });
}

class _ActivityRepositoryFake implements AdminUserRepository {
  int calls = 0;
  bool shouldFail = false;

  @override
  Future<Map<String, dynamic>> getUserActivity(
    int id, {
    required String section,
    int page = 1,
    int perPage = 20,
  }) async {
    calls++;
    if (shouldFail) throw Exception('activity unavailable');

    return {
      'data': [
        {'id': page, 'status': 'confirmed'},
      ],
      'pagination': {
        'total': 2,
        'current_page': page,
        'per_page': perPage,
        'last_page': 2,
        'has_more': page == 1,
      },
    };
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
