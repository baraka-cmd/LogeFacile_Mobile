// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/shared/account/preferences/domain/entities/user_preferences.dart';
import 'package:logefacile/features/shared/account/preferences/domain/repositories/preferences_repository.dart';
import 'package:logefacile/features/shared/account/preferences/presentation/providers/preferences_provider.dart';

void main() {
  test('reads messaging notification preference from the account payload', () {
    final preferences = UserPreferences.fromJson({
      'notifications': {'messages': false},
    });

    expect(preferences.messages, isFalse);
  });

  test('rejects unsupported preference data', () {
    expect(
      () => UserPreferences.fromJson({'theme_mode': 'sepia'}),
      throwsFormatException,
    );
    expect(
      UserPreferences.fromJson({
        'notifications': {'platform_announcements': true},
      }).platformAnnouncements,
      isTrue,
    );
    expect(
      () => UserPreferences.fromJson({
        'notifications': {'security_alerts': false},
      }),
      throwsFormatException,
    );
  });

  late _FakePreferencesRepository repository;
  late PreferencesProvider provider;

  setUp(() {
    repository = _FakePreferencesRepository();
    provider = PreferencesProvider(repository: repository);
  });

  tearDown(() {
    provider.dispose();
  });

  test(
    'loads and persists the selected theme locally when signed out',
    () async {
      repository.devicePreferences = const UserPreferences(themeMode: 'dark');

      await provider.initializeLocal();
      expect(provider.themeMode.name, 'dark');

      await provider.setThemeMode('light');
      expect(repository.devicePreferences.themeMode, 'light');
      expect(repository.accountPreferences, isEmpty);
      expect(repository.savedPayloads, isEmpty);
    },
  );

  test(
    'restores an isolated local preference cache for each account',
    () async {
      repository.failRemoteReads = true;
      repository.devicePreferences = const UserPreferences(themeMode: 'dark');
      repository.accountPreferences[7] = const UserPreferences(
        favoriteAvailability: false,
      );
      repository.accountPreferences[8] = const UserPreferences(
        favoriteAvailability: true,
      );

      await provider.initializeLocal();
      provider.onAuthenticationChanged(authenticated: true, userId: 7);
      await Future<void>.delayed(Duration.zero);
      expect(provider.preferences.themeMode, 'dark');
      expect(provider.preferences.favoriteAvailability, isFalse);

      provider.onAuthenticationChanged(authenticated: true, userId: 8);
      await Future<void>.delayed(Duration.zero);
      expect(provider.preferences.themeMode, 'dark');
      expect(provider.preferences.favoriteAvailability, isTrue);
    },
  );

  test(
    'recovers remote preferences when an account cache is corrupted',
    () async {
      repository.failAccountCacheReads = true;
      repository.remote = const UserPreferences(
        themeMode: 'dark',
        favoriteAvailability: false,
      );

      provider.onAuthenticationChanged(authenticated: true, userId: 11);
      await Future<void>.delayed(Duration.zero);

      expect(provider.themeMode, ThemeMode.system);
      expect(provider.preferences.favoriteAvailability, isFalse);
      expect(provider.error, isNull);
      expect(repository.accountPreferences[11]!.themeMode, 'system');
    },
  );

  test(
    'keeps offline notification changes pending across logout and relogin',
    () async {
      provider.onAuthenticationChanged(authenticated: true, userId: 15);
      await Future<void>.delayed(Duration.zero);
      repository.failRemoteUpdates = true;

      await expectLater(
        provider.setNotificationPreference('visit_requests', false),
        throwsException,
      );
      expect(repository.pendingChanges[15], {
        'notifications': {'visit_requests': false},
      });

      provider.onAuthenticationChanged(authenticated: false);
      await Future<void>.delayed(Duration.zero);
      expect(provider.hasPendingChanges, isFalse);

      repository.failRemoteUpdates = false;
      provider.onAuthenticationChanged(authenticated: true, userId: 15);
      await Future<void>.delayed(Duration.zero);

      expect(repository.remote.visitRequests, isFalse);
      expect(repository.pendingChanges.containsKey(15), isFalse);
      expect(provider.hasPendingChanges, isFalse);
    },
  );

  test('keeps appearance local and stable when accounts change', () async {
    await provider.initializeLocal();
    provider.onAuthenticationChanged(authenticated: true, userId: 21);
    await Future<void>.delayed(Duration.zero);

    await provider.setThemeMode('dark');

    expect(provider.themeMode, ThemeMode.dark);
    expect(repository.devicePreferences.themeMode, 'dark');
    expect(repository.savedPayloads, isEmpty);

    provider.onAuthenticationChanged(authenticated: true, userId: 22);
    await Future<void>.delayed(Duration.zero);

    expect(provider.themeMode, ThemeMode.dark);
    expect(repository.devicePreferences.themeMode, 'dark');
    expect(repository.savedPayloads, isEmpty);
  });

  test(
    'synchronizes tenant notification preferences for the authenticated account',
    () async {
      provider.onAuthenticationChanged(authenticated: true, userId: 7);
      await Future<void>.delayed(Duration.zero);

      await provider.setNotificationPreference('favorite_availability', false);

      expect(repository.remote.favoriteAvailability, isFalse);
      expect(repository.savedPayloads, [
        {
          'notifications': {'favorite_availability': false},
        },
      ]);
    },
  );

  test('synchronizes owner visit notification preferences', () async {
    provider.onAuthenticationChanged(authenticated: true, userId: 8);
    await Future<void>.delayed(Duration.zero);

    await provider.setNotificationPreference('visit_requests', false);
    await provider.setNotificationPreference('visit_updates', false);

    expect(repository.remote.visitRequests, isFalse);
    expect(repository.remote.visitUpdates, isFalse);
    expect(repository.savedPayloads, [
      {
        'notifications': {'visit_requests': false},
      },
      {
        'notifications': {'visit_updates': false},
      },
    ]);
  });

  test('synchronizes shared platform announcement preferences', () async {
    provider.onAuthenticationChanged(authenticated: true, userId: 12);
    await Future<void>.delayed(Duration.zero);

    await provider.setNotificationPreference('platform_announcements', false);

    expect(repository.remote.platformAnnouncements, isFalse);
    expect(repository.savedPayloads.single, {
      'notifications': {'platform_announcements': false},
    });
  });

  test('synchronizes the messaging notification preference', () async {
    provider.onAuthenticationChanged(authenticated: true, userId: 18);
    await Future<void>.delayed(Duration.zero);

    await provider.setNotificationPreference('messages', false);

    expect(repository.remote.messages, isFalse);
    expect(repository.savedPayloads.single, {
      'notifications': {'messages': false},
    });
  });

  test('rolls back a preference when the API rejects the change', () async {
    provider.onAuthenticationChanged(authenticated: true, userId: 9);
    await Future<void>.delayed(Duration.zero);
    repository.rejectRemoteUpdates = true;

    await expectLater(
      provider.setNotificationPreference('favorite_availability', false),
      throwsA(isA<PreferencesRejectedException>()),
    );

    expect(provider.preferences.favoriteAvailability, isTrue);
    expect(repository.accountPreferences[9]!.favoriteAvailability, isTrue);
    expect(provider.error, contains('non autorisée'));
  });

  test(
    'requires an authenticated account to change notification preferences',
    () async {
      await expectLater(
        provider.setNotificationPreference('platform_announcements', false),
        throwsStateError,
      );
    },
  );

  test('rejects unsupported preference keys and theme values', () {
    expect(() => provider.setThemeMode('sepia'), throwsArgumentError);
    expect(
      () => provider.setNotificationPreference('security_alerts', false),
      throwsArgumentError,
    );
  });

  test(
    'retry sync sends pending notification changes without replacing other settings',
    () async {
      repository.remote = const UserPreferences(favoriteAvailability: false);
      provider.onAuthenticationChanged(authenticated: true, userId: 7);
      await Future<void>.delayed(Duration.zero);
      repository.failRemoteUpdates = true;

      await expectLater(
        provider.setNotificationPreference('visit_updates', false),
        throwsException,
      );
      repository.failRemoteUpdates = false;
      await provider.retrySync();

      expect(repository.remote.visitUpdates, isFalse);
      expect(repository.remote.favoriteAvailability, isFalse);
      expect(repository.savedPayloads.last, {
        'notifications': {'visit_updates': false},
      });
      expect(provider.hasPendingChanges, isFalse);
    },
  );
}

class _FakePreferencesRepository implements PreferencesRepository {
  UserPreferences devicePreferences = const UserPreferences();
  final Map<int, UserPreferences> accountPreferences = {};
  final Map<int, Map<String, dynamic>> pendingChanges = {};
  UserPreferences remote = const UserPreferences();
  final List<Map<String, dynamic>> savedPayloads = [];
  bool failRemoteUpdates = false;
  bool failRemoteReads = false;
  bool failAccountCacheReads = false;
  bool rejectRemoteUpdates = false;

  @override
  Future<UserPreferences> loadLocal({int? userId}) async {
    if (userId != null && failAccountCacheReads) {
      throw const FormatException('Cache local invalide');
    }
    return userId == null
        ? devicePreferences
        : accountPreferences[userId] ?? const UserPreferences();
  }

  @override
  Future<Map<String, dynamic>?> loadPendingChanges({
    required int userId,
  }) async {
    final payload = pendingChanges[userId];
    if (payload == null) return null;
    return {
      for (final entry in payload.entries)
        entry.key: entry.key == 'notifications' && entry.value is Map
            ? Map<String, dynamic>.from(entry.value as Map)
            : entry.value,
    };
  }

  @override
  Future<void> savePendingChanges({
    required int userId,
    required Map<String, dynamic> payload,
  }) async {
    pendingChanges[userId] = {
      for (final entry in payload.entries)
        entry.key: entry.key == 'notifications' && entry.value is Map
            ? Map<String, dynamic>.from(entry.value as Map)
            : entry.value,
    };
  }

  @override
  Future<void> clearPendingChanges({required int userId}) async {
    pendingChanges.remove(userId);
  }

  @override
  Future<UserPreferences> loadRemote() async {
    if (failRemoteReads) throw Exception('Lecture distante indisponible');
    return remote;
  }

  @override
  Future<void> saveLocal(UserPreferences preferences, {int? userId}) async {
    if (userId == null) {
      devicePreferences = preferences;
    } else {
      accountPreferences[userId] = preferences;
    }
  }

  @override
  Future<UserPreferences> saveRemote(Map<String, dynamic> payload) async {
    savedPayloads.add(payload);
    if (rejectRemoteUpdates) {
      throw const PreferencesRejectedException('Préférence non autorisée.');
    }
    if (failRemoteUpdates) throw Exception('Erreur de synchronisation');

    final themeMode = payload['theme_mode'];
    final notifications = payload['notifications'];
    if (notifications is Map<String, dynamic>) {
      remote = remote.copyWith(
        listingUpdates: notifications['listing_updates'] as bool?,
        favoriteAvailability: notifications['favorite_availability'] as bool?,
        visitRequests: notifications['visit_requests'] as bool?,
        visitUpdates: notifications['visit_updates'] as bool?,
        platformAnnouncements: notifications['platform_announcements'] as bool?,
        messages: notifications['messages'] as bool?,
      );
    }
    if (themeMode is String) remote = remote.copyWith(themeMode: themeMode);
    return remote;
  }
}
