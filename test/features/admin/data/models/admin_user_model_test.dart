import 'package:flutter_test/flutter_test.dart';

import 'package:logefacile/core/constants/api_constants.dart';
import 'package:logefacile/features/admin/data/models/admin_user_model.dart';

void main() {
  test('resolves relative admin avatar paths against the API host', () {
    final apiUri = Uri.parse(ApiConstants.baseUrl);
    final expected = apiUri
        .replace(path: '/storage/avatars/admin-user.jpg')
        .toString();

    final user = AdminUserModel.fromJson({
      'id': 8,
      'name': 'Utilisateur test',
      'email': 'user@example.test',
      'avatar': 'avatars/admin-user.jpg',
    });

    expect(user.avatar, expected);
  });
}
