import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/foundation.dart';
import 'package:logefacile/core/constants/api_constants.dart';

void main() {
  group('API base URL resolution', () {
    test('uses the browser host and dedicated LogeFacile port on web', () {
      expect(
        ApiConstants.resolveBaseUrl(
          configuredBaseUrl: '',
          isWeb: true,
          targetPlatform: TargetPlatform.linux,
          browserUri: Uri.parse('http://localhost:54321/'),
        ),
        'http://127.0.0.1:8000/api/v1',
      );
    });

    test('uses the USB reverse tunnel for Android devices', () {
      expect(
        ApiConstants.resolveBaseUrl(
          configuredBaseUrl: '',
          isWeb: false,
          targetPlatform: TargetPlatform.android,
          browserUri: Uri(),
        ),
        'http://127.0.0.1:8001/api/v1',
      );
    });

    test('defaults native production builds to the hosted API', () {
      expect(
        ApiConstants.resolveBaseUrl(
          configuredBaseUrl: '',
          isWeb: false,
          targetPlatform: TargetPlatform.android,
          browserUri: Uri(),
          isProductionBuild: true,
        ),
        ApiConstants.productionBaseUrl,
      );
    });

    test('keeps an explicit local URL available in production builds', () {
      const localUrl = 'http://127.0.0.1:8001/api/v1';
      expect(
        ApiConstants.resolveBaseUrl(
          configuredBaseUrl: localUrl,
          isWeb: false,
          targetPlatform: TargetPlatform.android,
          browserUri: Uri(),
          isProductionBuild: true,
        ),
        localUrl,
      );
    });

    test('uses the Laravel port for other native platforms', () {
      expect(
        ApiConstants.resolveBaseUrl(
          configuredBaseUrl: '',
          isWeb: false,
          targetPlatform: TargetPlatform.iOS,
          browserUri: Uri(),
        ),
        'http://127.0.0.1:8000/api/v1',
      );
    });

    test('honors an explicit API URL for a physical device', () {
      const override = 'http://192.168.1.25:8000/api/v1';
      expect(
        ApiConstants.resolveBaseUrl(
          configuredBaseUrl: override,
          isWeb: false,
          targetPlatform: TargetPlatform.android,
          browserUri: Uri(),
        ),
        override,
      );
    });

    test('allows Render cold starts while keeping local timeouts short', () {
      expect(
        ApiConstants.timeoutMillisecondsForBaseUrl(
          'http://127.0.0.1:8001/api/v1',
        ),
        30000,
      );
      expect(
        ApiConstants.timeoutMillisecondsForBaseUrl(
          'https://logefacile-api.onrender.com/api/v1',
        ),
        90000,
      );
    });
  });
}
