import 'package:flutter_test/flutter_test.dart';

import '../../../../../lib/features/admin/presentation/pages/admin_access_screen.dart';

void main() {
  test('AdminAccessScreen can be constructed', () {
    const screen = AdminAccessScreen();

    expect(screen, isA<AdminAccessScreen>());
  });
}
