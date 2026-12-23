import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/locataire/owners/data/models/public_owner_model.dart';

void main() {
  test('parses the public owner fields returned by the API', () {
    final owner = PublicOwnerModel.fromJson({
      'id': '24',
      'name': '  Aline M.  ',
      'listings_count': '3',
      'city': 'Goma',
      'country': 'RDC',
      'avatar_url': 'https://example.test/avatar.jpg',
      'public_phone': '+243810000000',
    });

    expect(owner.id, 24);
    expect(owner.name, 'Aline M.');
    expect(owner.listingsCount, 3);
    expect(owner.location, 'Goma, RDC');
    expect(owner.avatarUrl, 'https://example.test/avatar.jpg');
    expect(owner.publicPhone, '+243810000000');
  });

  test('rejects an invalid public owner identifier', () {
    expect(
      () => PublicOwnerModel.fromJson({'id': 0, 'name': 'Invalid'}),
      throwsFormatException,
    );
  });
}
