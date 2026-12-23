import '../constants/api_constants.dart';

class ApiMediaUrlResolver {
  const ApiMediaUrlResolver._();

  static String? resolve(String? value) {
    if (value == null || value.isEmpty) return value;

    final mediaUri = Uri.tryParse(value);
    if (mediaUri == null || mediaUri.hasAuthority && !mediaUri.hasScheme) {
      return value;
    }

    final isAbsoluteUrl = mediaUri.hasScheme;
    if (isAbsoluteUrl && !mediaUri.path.startsWith('/storage/')) return value;

    final relativePath = mediaUri.path.replaceFirst(RegExp(r'^/+'), '');
    if (relativePath.isEmpty) return value;
    final storagePath = mediaUri.path.startsWith('/storage/')
        ? mediaUri.path
        : '/storage/$relativePath';

    return Uri.parse(ApiConstants.baseUrl)
        .replace(
          path: storagePath,
          query: mediaUri.hasQuery ? mediaUri.query : null,
          fragment: mediaUri.hasFragment ? mediaUri.fragment : null,
        )
        .toString();
  }
}
