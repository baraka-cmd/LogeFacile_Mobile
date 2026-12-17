import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:logefacile/features/admin/data/sources/admin_brand_api.dart';
import 'package:logefacile/features/admin/presentation/pages/admin_brands_screen.dart';
import 'package:logefacile/features/admin/presentation/providers/admin_brand_provider.dart';
import 'package:logefacile/features/auth/domain/repositories/auth_repository.dart';
import 'package:logefacile/features/auth/presentation/providers/auth_provider.dart';

void main() {
  testWidgets('search filters the brand cards by name', (tester) async {
    final provider = AdminBrandProvider(
      api: _FakeAdminBrandApi([
        {
          'id': 1,
          'name': 'Atlas',
          'slug': 'atlas',
          'products_count': 8,
          'average_rating': 4.5,
          'is_active': true,
          'is_featured': true,
        },
        {
          'id': 2,
          'name': 'Boreal',
          'slug': 'boreal',
          'products_count': 0,
          'average_rating': 0,
          'is_active': false,
          'is_featured': false,
        },
      ]),
    );
    addTearDown(provider.dispose);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AdminBrandProvider>.value(value: provider),
          ChangeNotifierProvider<AuthProvider>(
            create: (_) => AuthProvider(authRepository: _AuthRepositoryFake()),
          ),
        ],
        child: const MaterialApp(home: AdminBrandsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Atlas'), findsNWidgets(2));
    expect(find.text('Boreal'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Atlas');
    await tester.pumpAndSettle();

    expect(find.text('1 résultat'), findsOneWidget);
    expect(find.text('Boreal'), findsNothing);
  });
}

class _FakeAdminBrandApi extends AdminBrandApi {
  _FakeAdminBrandApi(this.brands) : super(dio: Dio());

  final List<Map<String, dynamic>> brands;

  @override
  Future<Map<String, dynamic>> getBrands({int perPage = 100}) async {
    return {'data': brands};
  }
}

class _AuthRepositoryFake implements AuthRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
