import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/shared/listings/core/listing_contact_service.dart';

void main() {
  const service = ListingContactService();

  test('normalizes an international phone for telephone and WhatsApp', () {
    expect(service.normalizePhone('+243 810 000 000'), '243810000000');
    expect(
      service.telephoneUri('+243 810 000 000')?.toString(),
      'tel:243810000000',
    );
    expect(
      service
          .whatsappUri('+243 810 000 000', message: 'Bonjour & merci')
          ?.toString(),
      'https://wa.me/243810000000?text=Bonjour%20%26%20merci',
    );
  });

  test('rejects malformed phone numbers', () {
    expect(service.normalizePhone('abc'), isNull);
    expect(service.telephoneUri('123'), isNull);
  });
}
