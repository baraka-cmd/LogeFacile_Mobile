import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/auth/domain/entities/user_role.dart';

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

  test('seller-only accounts keep the seller dashboard role', () {
    expect(UserRole.fromList(['seller']), UserRole.seller);
  });
}
