import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:logefacile/features/admin/data/sources/admin_real_estate_report_api.dart';
import 'package:logefacile/features/admin/presentation/pages/admin_real_estate_reports_screen.dart';
import 'package:logefacile/features/auth/domain/entities/user.dart';
import 'package:logefacile/features/auth/presentation/providers/auth_provider.dart';

class _FakeAuthProvider extends AuthProvider {
  @override
  User? get user => const User(
        id: 7,
        name: 'Agent administratif',
        email: 'agent@example.test',
        roles: ['admin_staff'],
        permissions: ['admin.visits.view'],
      );
}

class _FakeRealEstateReportApi extends AdminRealEstateReportApi {
  @override
  Future<Map<String, dynamic>> getReport({
    required String report,
    String period = '30d',
    String? from,
    String? to,
    String? timezone,
    String? groupBy,
    Map<String, String> filters = const {},
    int page = 1,
    int perPage = 25,
  }) async {
    expect(report, 'visits');
    expect(timezone, 'Africa/Kinshasa');
    return {
      'domain': 'visits',
      'period': {
        'from': '2026-11-19T00:00:00+02:00',
        'to_exclusive': '2026-12-19T00:00:00+02:00',
        'timezone': 'Africa/Kinshasa',
        'group_by': 'day',
      },
      'generated_at': '2026-12-19T10:00:00+02:00',
      'summary': {
        'requests_received': 2,
        'average_first_owner_action_minutes': 20,
        'requests_without_owner_action': 1,
      },
      'comparison': {'metrics': {}},
      'rows': {
        'data': [],
        'current_page': 1,
        'last_page': 1,
        'total': 0,
      },
      'series': [],
      'breakdown': {},
      'unavailable_metrics': {},
      'definitions': {},
    };
  }
}

void main() {
  testWidgets('renders real-estate visit metrics from the API', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>(
        create: (_) => _FakeAuthProvider(),
        child: MaterialApp(
          home: AdminRealEstateReportsScreen(
            api: _FakeRealEstateReportApi(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Analyses immobilières'), findsOneWidget);
    expect(find.text('Requests received'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('Average first owner action minutes'), findsOneWidget);
    expect(find.text('20'), findsOneWidget);
    expect(find.text('Requests without owner action'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
