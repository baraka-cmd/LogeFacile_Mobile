import 'dart:io';

import 'package:google_sign_in/google_sign_in.dart';

abstract interface class GoogleSignInDataSource {
  /// Returns a short-lived Google ID token, or null when the user cancels.
  Future<String?> authenticate();
}

class NativeGoogleSignInDataSource implements GoogleSignInDataSource {
  NativeGoogleSignInDataSource({GoogleSignIn? signIn})
    : _signIn = signIn ?? GoogleSignIn.instance;

  static const _serverClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
    defaultValue:
        '173564939311-1uf66inp9v9dvtpsudem39pv9r7ukl2v.apps.googleusercontent.com',
  );
  static const _iosClientId = String.fromEnvironment('GOOGLE_IOS_CLIENT_ID');
  static Future<void>? _initializeFuture;

  final GoogleSignIn _signIn;

  @override
  Future<String?> authenticate() async {
    if (_serverClientId.isEmpty) {
      throw const GoogleSignInConfigurationException(
        'La connexion Google n’est pas configurée dans cette version de LogeFacile.',
      );
    }
    if (Platform.isIOS && _iosClientId.isEmpty) {
      throw const GoogleSignInConfigurationException(
        'Le client OAuth iOS de Google n’est pas configuré.',
      );
    }

    _initializeFuture ??= _signIn.initialize(
      serverClientId: _serverClientId,
      clientId: Platform.isIOS ? _iosClientId : null,
    );
    await _initializeFuture;

    if (!_signIn.supportsAuthenticate()) {
      throw const GoogleSignInConfigurationException(
        'Cette plateforme ne prend pas en charge la connexion Google native.',
      );
    }

    try {
      final account = await _signIn.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw const GoogleSignInConfigurationException(
          'Google n’a pas retourné de preuve d’identité. Vérifiez la configuration OAuth.',
        );
      }
      return idToken;
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) return null;
      throw GoogleSignInConfigurationException(
        error.code == GoogleSignInExceptionCode.clientConfigurationError
            ? 'La configuration Google de cette application est incorrecte.'
            : 'La connexion Google a échoué. Réessayez ou utilisez votre mot de passe.',
      );
    }
  }
}

class GoogleSignInConfigurationException implements Exception {
  const GoogleSignInConfigurationException(this.message);

  final String message;

  @override
  String toString() => message;
}
