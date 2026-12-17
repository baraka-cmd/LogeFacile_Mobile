import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:logefacile/features/admin/data/models/admin_notification_campaign_model.dart';
import 'package:logefacile/features/admin/data/sources/admin_notification_campaign_api.dart';
import 'package:logefacile/features/admin/presentation/pages/admin_notification_campaigns_screen.dart';
import 'package:logefacile/features/auth/domain/repositories/auth_repository.dart';
import 'package:logefacile/features/auth/presentation/providers/auth_provider.dart';

void main() {
  testWidgets('search and status filters narrow the campaign list', (
    tester,
  ) async {
    final api = _FakeCampaignApi([
      const AdminNotificationCampaignModel(
        id: 1,
        title: 'Lancement été',
        body: 'Découvrez la nouvelle collection.',
        audience: 'client',
        status: 'draft',
        totalRecipients: 120,
        sentCount: 0,
        failedCount: 0,
        channels: ['in_app'],
      ),
      const AdminNotificationCampaignModel(
        id: 2,
        title: 'Info livraison',
        body: 'Les horaires changent ce week-end.',
        audience: 'all',
        status: 'sent',
        totalRecipients: 80,
        sentCount: 80,
        failedCount: 0,
        channels: ['in_app'],
      ),
    ]);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>(
            create: (_) => AuthProvider(authRepository: _AuthRepositoryFake()),
          ),
        ],
        child: MaterialApp(home: AdminNotificationCampaignsScreen(api: api)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Lancement été'), findsOneWidget);
    expect(find.text('Info livraison'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'été');
    await tester.pumpAndSettle();

    expect(find.text('Lancement été'), findsOneWidget);
    expect(find.text('Info livraison'), findsNothing);

    await tester.ensureVisible(find.byTooltip('Effacer la recherche'));
    await tester.tap(find.byTooltip('Effacer la recherche'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Envoyées'));
    await tester.tap(find.text('Envoyées'));
    await tester.pumpAndSettle();

    expect(find.text('Lancement été'), findsNothing);
    expect(find.text('Info livraison'), findsOneWidget);
  });
}

class _FakeCampaignApi extends AdminNotificationCampaignApi {
  _FakeCampaignApi(this.campaigns) : super(dio: Dio());

  final List<AdminNotificationCampaignModel> campaigns;

  @override
  Future<List<AdminNotificationCampaignModel>> getCampaigns() async =>
      campaigns;
}

class _AuthRepositoryFake implements AuthRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
