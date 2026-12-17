import '../constants/api_constants.dart';

class ApiMediaUrlResolver {
  const ApiMediaUrlResolver._();

  static String? resolve(String? value) {
    if (value == null || value.isEmpty) return value;

    final mediaUri = Uri.tryParse(value);
    if (mediaUri == null || !mediaUri.path.startsWith('/storage/')) {
      return value;
    }

    return Uri.parse(ApiConstants.baseUrl)
        .replace(
          path: mediaUri.path,
          query: mediaUri.hasQuery ? mediaUri.query : null,
          fragment: mediaUri.hasFragment ? mediaUri.fragment : null,
        )
        .toString();
  }
}
