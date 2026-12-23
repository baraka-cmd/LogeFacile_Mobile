import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:logefacile/features/shared/account/preferences/data/repositories/preferences_repository_impl.dart';
import 'package:logefacile/features/shared/account/preferences/data/sources/preferences_api.dart';
import 'package:logefacile/features/shared/account/preferences/domain/entities/user_preferences.dart';

void main() {
  late PreferencesRepositoryImpl repository;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final api = PreferencesApi(
      client: MockClient((_) async => http.Response('{}', 200)),
      authorizationHeader: () async => null,
    );
    repository = PreferencesRepositoryImpl(api: api);
  });

  tearDown(() {
    repository.close();
  });

  test('stores account preferences under isolated user keys', () async {
    await repository.saveLocal(
      const UserPreferences(
        themeMode: 'dark',
        favoriteAvailability: false,
      ),
      userId: 101,
    );
    await repository.saveLocal(
      const UserPreferences(
        themeMode: 'light',
        favoriteAvailability: true,
      ),
      userId: 202,
    );

    expect((await repository.loadLocal(userId: 101)).themeMode, 'dark');
    expect(
      (await repository.loadLocal(userId: 101)).favoriteAvailability,
      isFalse,
    );
    expect((await repository.loadLocal(userId: 202)).themeMode, 'light');
    expect(
      (await repository.loadLocal(userId: 202)).favoriteAvailability,
      isTrue,
    );
  });

  test('stores pending synchronization payloads separately for each account', () async {
    await repository.savePendingChanges(
      userId: 101,
      payload: {
        'notifications': {'visit_requests': false},
      },
    );

    expect(
      await repository.loadPendingChanges(userId: 101),
      {
        'notifications': {'visit_requests': false},
      },
    );
    expect(await repository.loadPendingChanges(userId: 202), isNull);

    await repository.clearPendingChanges(userId: 101);
    expect(await repository.loadPendingChanges(userId: 101), isNull);
  });

  test('keeps the device theme separate from authenticated account caches', () async {
    await repository.saveLocal(
      const UserPreferences(themeMode: 'dark'),
      userId: 101,
    );
    await repository.saveLocal(
      const UserPreferences(themeMode: 'light'),
    );

    expect((await repository.loadLocal()).themeMode, 'light');
    expect((await repository.loadLocal(userId: 101)).themeMode, 'dark');
    expect((await repository.loadLocal(userId: 202)).themeMode, 'system');
  });
}
