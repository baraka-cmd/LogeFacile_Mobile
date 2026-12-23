import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/shared/auth/presentation/providers/auth_provider.dart';
import 'package:logefacile/features/shared/account/preferences/domain/entities/user_preferences.dart';
import 'package:logefacile/features/shared/account/preferences/domain/repositories/preferences_repository.dart';
import 'package:logefacile/features/shared/account/preferences/presentation/pages/data_storage_settings_screen.dart';
import 'package:logefacile/features/shared/account/preferences/presentation/pages/notification_settings_screen.dart';
import 'package:logefacile/features/shared/account/preferences/presentation/providers/preferences_provider.dart';
import 'package:logefacile/features/shared/support/presentation/widgets/contact_form.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('notification and storage settings fit a mobile screen', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final preferences = PreferencesProvider(
      repository: _FakePreferencesRepository(),
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>(create: (_) => AuthProvider()),
          ChangeNotifierProvider<PreferencesProvider>.value(value: preferences),
        ],
        child: const MaterialApp(home: NotificationSettingsScreen()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Restez informé'), findsOneWidget);
    expect(
      find.textContaining('Connectez-vous à votre compte'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      ChangeNotifierProvider<PreferencesProvider>.value(
        value: preferences,
        child: const MaterialApp(home: DataStorageSettingsScreen()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Thème conservé sur cet appareil'), findsOneWidget);
    expect(find.text('Nettoyage du cache'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    preferences.dispose();
  });

  testWidgets('contact form controls remain readable on mobile', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            padding: EdgeInsets.all(18),
            child: ContactForm(),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Catégorie'), findsOneWidget);
    expect(find.text('Priorité'), findsOneWidget);
    expect(find.text('Urgente'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _FakePreferencesRepository implements PreferencesRepository {
  UserPreferences local = const UserPreferences();

  @override
  Future<UserPreferences> loadLocal({int? userId}) async => local;

  @override
  Future<void> saveLocal(UserPreferences preferences, {int? userId}) async {
    local = preferences;
  }

  @override
  Future<Map<String, dynamic>?> loadPendingChanges({
    required int userId,
  }) async => null;

  @override
  Future<void> savePendingChanges({
    required int userId,
    required Map<String, dynamic> payload,
  }) async {}

  @override
  Future<void> clearPendingChanges({required int userId}) async {}

  @override
  Future<UserPreferences> loadRemote() async => const UserPreferences();

  @override
  Future<UserPreferences> saveRemote(Map<String, dynamic> payload) async =>
      const UserPreferences();
}
