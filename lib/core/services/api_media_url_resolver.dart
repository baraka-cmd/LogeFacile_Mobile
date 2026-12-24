import '../constants/api_constants.dart';

class ApiMediaUrlResolver {
  const ApiMediaUrlResolver._();

  static String? resolve(String? value) {
    final raw = value?.trim();
    if (raw == null || raw.isEmpty) return null;

    final mediaUri = Uri.tryParse(raw);
    if (mediaUri == null) return raw;

    // Les URL Cloudinary et les URL absolues restent inchangées.
    if (mediaUri.hasScheme || mediaUri.hasAuthority) return raw;

    var path = mediaUri.path;
    if (path.startsWith('/storage/')) {
      // URL de stockage relative déjà normalisée par Laravel.
    } else if (path.startsWith('storage/')) {
      path = '/$path';
    } else if (!path.startsWith('/')) {
      // Compatibilité avec les anciens enregistrements qui contiennent
      // directement le chemin du disque public (ex. banners/xxx.jpg).
      path = '/storage/$path';
    } else {
      return raw;
    }

    return Uri.parse(ApiConstants.baseUrl)
        .replace(
          path: path,
          query: mediaUri.hasQuery ? mediaUri.query : null,
          fragment: mediaUri.hasFragment ? mediaUri.fragment : null,
        )
        .toString();
  }
}
