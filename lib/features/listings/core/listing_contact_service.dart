import 'package:url_launcher/url_launcher.dart';

class ListingContactService {
  const ListingContactService();

  static final RegExp _validInternationalPhone = RegExp(r'^\d{8,15}$');

  String? normalizePhone(String? phone) {
    if (phone == null) return null;
    final normalized = phone.replaceAll(RegExp(r'[^\d]'), '');
    return _validInternationalPhone.hasMatch(normalized) ? normalized : null;
  }

  Uri? telephoneUri(String? phone) {
    final normalized = normalizePhone(phone);
    if (normalized == null) return null;
    return Uri(scheme: 'tel', path: normalized);
  }

  Uri? whatsappUri(String? phone, {required String message}) {
    final normalized = normalizePhone(phone);
    if (normalized == null) return null;
    return Uri.parse(
      'https://wa.me/$normalized?text=${Uri.encodeComponent(message)}',
    );
  }

  Future<bool> launch(Uri uri) {
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}
