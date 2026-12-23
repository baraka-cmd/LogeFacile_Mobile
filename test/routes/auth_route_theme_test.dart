import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:logefacile/core/theme/app_theme.dart';
import 'package:logefacile/features/shared/auth/domain/repositories/auth_repository.dart';
import 'package:logefacile/features/shared/auth/presentation/pages/login_screen.dart';
import 'package:logefacile/features/shared/auth/presentation/pages/onboarding_screen.dart';
import 'package:logefacile/features/shared/auth/presentation/providers/auth_provider.dart';
import 'package:logefacile/routes/app_routes.dart';
import 'package:logefacile/routes/route_generator.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('onboarding stays light while the app preference is dark', (
    tester,
  ) async {
    await tester.pumpWidget(_appStartingAt(AppRoutes.onboarding));
    await tester.pump(const Duration(milliseconds: 300));

    final screen = find.byType(OnboardingScreen);
    expect(screen, findsOneWidget);
    expect(Theme.of(tester.element(screen)).brightness, Brightness.light);
  });

  testWidgets('login stays light while the app preference is dark', (
    tester,
  ) async {
    await tester.pumpWidget(_appStartingAt(AppRoutes.login));
    await tester.pump(const Duration(milliseconds: 300));

    final screen = find.byType(LoginScreen);
    expect(screen, findsOneWidget);
    expect(Theme.of(tester.element(screen)).brightness, Brightness.light);
  });
}

Widget _appStartingAt(String route) => ChangeNotifierProvider<AuthProvider>(
  create: (_) => AuthProvider(authRepository: _AuthRepositoryFake()),
  child: MaterialApp(
    theme: AppTheme.lightTheme,
    darkTheme: AppTheme.darkTheme,
    themeMode: ThemeMode.dark,
    initialRoute: route,
    onGenerateRoute: RouteGenerator.generate,
    onGenerateInitialRoutes: (routeName) => [
      RouteGenerator.generate(RouteSettings(name: routeName))!,
    ],
  ),
);

class _AuthRepositoryFake implements AuthRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
