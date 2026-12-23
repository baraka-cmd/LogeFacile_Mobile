import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/shared/auth/domain/entities/user.dart';
import 'package:logefacile/features/shared/auth/domain/entities/user_role.dart';
import 'package:logefacile/features/shared/auth/presentation/providers/auth_provider.dart';
import 'package:logefacile/routes/role_route_guard.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('owner role cannot fall through to the legacy seller workspace', (tester) async {
    final ownerWithLegacySellerRole = _FakeAuthProvider(
      const User(
        id: 1,
        name: 'Owner',
        email: 'owner@example.test',
        roles: ['owner', 'seller'],
      ),
    );
    expect(ownerWithLegacySellerRole.user?.isOwner, isTrue);
    expect(ownerWithLegacySellerRole.user?.isSeller, isFalse);
    late BuildContext context;

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: ownerWithLegacySellerRole,
        child: Builder(
          builder: (value) {
            context = value;
            return const MaterialApp(home: SizedBox.shrink());
          },
        ),
      ),
    );

    expect(
      await RoleRouteGuard.checkAccess(
        context: context,
        requiredRole: UserRole.seller,
      ),
      isFalse,
    );
    expect(
      await RoleRouteGuard.checkAccess(
        context: context,
        requiredRole: UserRole.owner,
      ),
      isTrue,
    );
  });

  testWidgets('seller-only account cannot enter the owner workspace', (tester) async {
    final seller = _FakeAuthProvider(
      const User(
        id: 2,
        name: 'Seller',
        email: 'seller@example.test',
        roles: ['seller'],
      ),
    );
    expect(seller.user?.isOwner, isFalse);
    expect(seller.user?.isSeller, isTrue);
    late BuildContext context;

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: seller,
        child: Builder(
          builder: (value) {
            context = value;
            return const MaterialApp(home: SizedBox.shrink());
          },
        ),
      ),
    );

    expect(
      await RoleRouteGuard.checkAccess(
        context: context,
        requiredRole: UserRole.owner,
      ),
      isFalse,
    );
  });
}

class _FakeAuthProvider extends AuthProvider {
  final User _user;

  _FakeAuthProvider(this._user);

  @override
  bool get isAuthenticated => true;

  @override
  User get user => _user;
}
