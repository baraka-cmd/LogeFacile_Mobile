import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:logefacile/features/admin/data/sources/admin_governance_api.dart';
import 'package:logefacile/features/admin/presentation/pages/admin_access_screen.dart';
import 'package:logefacile/features/shared/auth/domain/repositories/auth_repository.dart';
import 'package:logefacile/features/shared/auth/presentation/providers/auth_provider.dart';

void main() {
  testWidgets('sends the server role version when saving staff permissions', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final api = _AccessApiFake();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>(
            create: (_) => AuthProvider(authRepository: _AuthRepositoryFake()),
          ),
        ],
        child: MaterialApp(home: AdminAccessScreen(api: api)),
      ),
    );
    await tester.pumpAndSettle();

    final saveButton = find.text('Enregistrer les droits');
    await tester.ensureVisible(saveButton);
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    expect(api.savedExpectedVersion, 7);
    expect(api.savedPermissions, contains('admin.users.view'));
  });
}

class _AccessApiFake extends AdminGovernanceApi {
  int? savedExpectedVersion;
  List<String> savedPermissions = [];

  @override
  Future<List<Map<String, dynamic>>> getManageablePermissions() async => [
    {
      'name': 'admin.users.view',
      'display_name': 'Consulter les utilisateurs',
      'group': 'users',
      'assignable': true,
      'is_active': true,
    },
  ];

  @override
  Future<Map<String, dynamic>> getStaffRole() async => {
    'lock_version': 7,
    'assigned_users_count': 2,
    'permissions': [
      {'name': 'admin.users.view'},
    ],
  };

  @override
  Future<List<Map<String, dynamic>>> getAccessRoles() async => [];

  @override
  Future<Map<String, dynamic>> getAdminStaff({String? search, int page = 1}) async =>
      {'data': [], 'current_page': 1, 'last_page': 1};

  @override
  Future<void> updateStaffPermissions(
    List<String> permissionNames, {
    required int expectedVersion,
  }) async {
    savedExpectedVersion = expectedVersion;
    savedPermissions = permissionNames;
  }
}

class _AuthRepositoryFake implements AuthRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
