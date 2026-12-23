import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Keeps the refresh token behind native biometric access control when the
/// user opts in. Ordinary app storage never contains that token while enabled.
class BiometricCredentialStore {
  BiometricCredentialStore({
    FlutterSecureStorage? metadataStorage,
    FlutterSecureStorage? protectedStorage,
  }) : _metadataStorage = metadataStorage ?? const FlutterSecureStorage(),
       _injectedProtectedStorage = protectedStorage;

  static const enabledKey = 'logefacile_biometric_enabled';
  static const refreshTokenKey = 'logefacile_biometric_refresh_token';

  final FlutterSecureStorage _metadataStorage;
  final FlutterSecureStorage? _injectedProtectedStorage;
  late final FlutterSecureStorage _protectedStorage =
      _injectedProtectedStorage ?? _createProtectedStorage();

  bool get supportsPlatform => Platform.isAndroid || Platform.isIOS;

  Future<bool> get isEnabled async {
    // The marker has no meaning on desktop/web, where the protected native
    // storage is unavailable. Avoid invoking a platform channel there (also
    // keeps authentication initialization safe in desktop builds and tests).
    if (!supportsPlatform) return false;
    return await _metadataStorage.read(key: enabledKey) == 'true';
  }

  Future<String?> readRefreshToken() =>
      _protectedStorage.read(key: refreshTokenKey);

  Future<void> protectRefreshToken(String token) async {
    if (!supportsPlatform) {
      throw UnsupportedError(
        'La protection biométrique est disponible sur Android et iOS.',
      );
    }
    await _protectedStorage.write(key: refreshTokenKey, value: token);
    await _metadataStorage.delete(key: 'refresh_token');
    await _metadataStorage.write(key: enabledKey, value: 'true');
  }

  Future<void> disable({String? restoreTokenToOrdinaryStorage}) async {
    if (restoreTokenToOrdinaryStorage != null &&
        restoreTokenToOrdinaryStorage.isNotEmpty) {
      await _metadataStorage.write(
        key: 'refresh_token',
        value: restoreTokenToOrdinaryStorage,
      );
    }
    try {
      if (supportsPlatform) {
        await _protectedStorage.delete(key: refreshTokenKey);
      }
    } finally {
      await _metadataStorage.delete(key: enabledKey);
    }
  }

  Future<void> clear() async {
    try {
      if (supportsPlatform) {
        await _protectedStorage.delete(key: refreshTokenKey);
      }
    } finally {
      await _metadataStorage.delete(key: enabledKey);
    }
  }

  Future<void> storeRotatedRefreshToken(String token) async {
    await _protectedStorage.write(key: refreshTokenKey, value: token);
    await _metadataStorage.delete(key: 'refresh_token');
  }

  FlutterSecureStorage _createProtectedStorage() {
    if (Platform.isAndroid) {
      return const FlutterSecureStorage(
        aOptions: AndroidOptions.biometric(
          enforceBiometrics: true,
          biometricType: AndroidBiometricType.strongBiometricOnly,
          biometricPromptTitle: 'Confirmer votre identité',
          biometricPromptSubtitle: 'Protégez votre session LogeFacile',
          biometricPromptNegativeButton: 'Annuler',
          storageNamespace: 'logefacile_biometric_refresh_v1',
        ),
      );
    }

    if (Platform.isIOS) {
      return FlutterSecureStorage(
        iOptions: const IOSOptions(
          accountName: 'logefacile.biometric.refresh',
          accessibility: KeychainAccessibility.unlocked_this_device,
          accessControlFlags: [AccessControlFlag.biometryCurrentSet],
        ),
      );
    }

    throw UnsupportedError(
      'La protection biométrique est disponible sur Android et iOS.',
    );
  }
}
