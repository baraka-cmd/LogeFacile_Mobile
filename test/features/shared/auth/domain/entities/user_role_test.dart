import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/shared/auth/domain/entities/user_role.dart';
import 'package:logefacile/features/shared/auth/domain/entities/user.dart';

void main() {
  test('owner workspace takes precedence over the legacy seller role', () {
    expect(
      UserRole.fromList(['seller', 'owner']),
      UserRole.owner,
    );
    expect(
      UserRole.fromList(['owner', 'seller']),
      UserRole.owner,
    );
  });

  test('seller-only accounts keep seller identity without owner privileges', () {
    expect(UserRole.fromList(['seller']), UserRole.seller);
    const seller = User(
      id: 3,
      name: 'Seller',
      email: 'seller@example.test',
      roles: ['seller'],
    );
    expect(seller.isSeller, isTrue);
    expect(seller.isOwner, isFalse);
  });

  test('legacy seller role does not override a real owner identity', () {
    const owner = User(
      id: 4,
      name: 'Owner',
      email: 'owner@example.test',
      roles: ['seller', 'owner'],
    );
    expect(owner.isOwner, isTrue);
    expect(owner.isSeller, isFalse);
  });
}
