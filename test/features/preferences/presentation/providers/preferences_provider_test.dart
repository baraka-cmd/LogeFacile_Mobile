import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/preferences/domain/entities/user_preferences.dart';
import 'package:logefacile/features/preferences/domain/repositories/preferences_repository.dart';
import 'package:logefacile/features/preferences/presentation/providers/preferences_provider.dart';

void main() {
  test('round-trips visit and review notification preferences', () {
    final preferences = UserPreferences.fromJson({
      'theme_mode': 'dark',
      'locale': 'fr',
      'notifications': {
        'all_notifications': false,
        'visit_updates': false,
        'listing_updates': true,
        'review_updates': false,
        'favorite_availability': true,
        'platform_announcements': true,
      },
    });

    expect(preferences.allNotifications, isFalse);
    expect(preferences.visitUpdates, isFalse);
    expect(preferences.reviewUpdates, isFalse);
    expect(preferences.toJson()['notifications'], {
      'all_notifications': false,
      'visit_updates': false,
      'listing_updates': true,
      'review_updates': false,
      'favorite_availability': true,
      'platform_announcements': true,
    });
  });

  test('rejects invalid preference data instead of silently defaulting', () {
    expect(
      () => UserPreferences.fromJson({'theme_mode': 'sepia'}),
      throwsFormatException,
    );
    expect(
      () => UserPreferences.fromJson({
        'notifications': {'security_alerts': 'disabled'},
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
      repository.local = const UserPreferences(themeMode: 'dark');

      await provider.initializeLocal();
      expect(provider.themeMode.name, 'dark');

      await provider.setThemeMode('light');
      expect(repository.local.themeMode, 'light');
      expect(repository.savedPayloads, isEmpty);
    },
  );

  test(
    'synchronizes notification preferences for the authenticated account',
    () async {
      provider.onAuthenticationChanged(authenticated: true, userId: 7);
      await Future<void>.delayed(Duration.zero);

      await provider.setNotificationPreference('all_notifications', false);
      await provider.setNotificationPreference('visit_updates', false);
      await provider.setNotificationPreference('review_updates', false);
      await provider.setNotificationPreference('favorite_availability', false);

      expect(repository.remote.allNotifications, isFalse);
      expect(repository.remote.visitUpdates, isFalse);
      expect(repository.remote.reviewUpdates, isFalse);
      expect(repository.remote.favoriteAvailability, isFalse);
      expect(repository.savedPayloads, [
        {
          'notifications': {'all_notifications': false},
        },
        {
          'notifications': {'visit_updates': false},
        },
        {
          'notifications': {'review_updates': false},
        },
        {
          'notifications': {'favorite_availability': false},
        },
      ]);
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
    'retry sync sends the pending changes without replacing other settings',
    () async {
      repository.remote = const UserPreferences(
        favoriteAvailability: false,
        platformAnnouncements: false,
      );
      provider.onAuthenticationChanged(authenticated: true, userId: 7);
      await Future<void>.delayed(Duration.zero);
      repository.failRemoteUpdates = true;

      await expectLater(provider.setThemeMode('dark'), throwsException);
      repository.failRemoteUpdates = false;
      await provider.retrySync();

      expect(repository.remote.themeMode, 'dark');
      expect(repository.remote.favoriteAvailability, isFalse);
      expect(repository.remote.platformAnnouncements, isFalse);
      expect(repository.savedPayloads.last, {'theme_mode': 'dark'});
    },
  );
}

class _FakePreferencesRepository implements PreferencesRepository {
  UserPreferences local = const UserPreferences();
  UserPreferences remote = const UserPreferences();
  final List<Map<String, dynamic>> savedPayloads = [];
  bool failRemoteUpdates = false;

  @override
  Future<UserPreferences> loadLocal() async => local;

  @override
  Future<UserPreferences> loadRemote() async => remote;

  @override
  Future<void> saveLocal(UserPreferences userPreferences) async {
    local = userPreferences;
  }

  @override
  Future<UserPreferences> saveRemote(Map<String, dynamic> payload) async {
    savedPayloads.add(payload);
    if (failRemoteUpdates) throw Exception('Erreur de synchronisation');
    final themeMode = payload['theme_mode'];
    final notifications = payload['notifications'];
    if (notifications is Map<String, dynamic>) {
      remote = remote.copyWith(
        allNotifications: notifications['all_notifications'] as bool?,
        visitUpdates: notifications['visit_updates'] as bool?,
        listingUpdates: notifications['listing_updates'] as bool?,
        reviewUpdates: notifications['review_updates'] as bool?,
        favoriteAvailability: notifications['favorite_availability'] as bool?,
        platformAnnouncements: notifications['platform_announcements'] as bool?,
      );
    }
    if (themeMode is String) remote = remote.copyWith(themeMode: themeMode);
    return remote;
  }
}
