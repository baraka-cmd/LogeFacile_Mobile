import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:logefacile/features/admin/data/models/admin_notification_campaign_model.dart';
import 'package:logefacile/features/admin/data/sources/admin_notification_campaign_api.dart';
import 'package:logefacile/features/admin/presentation/pages/admin_notification_campaigns_screen.dart';
import 'package:logefacile/features/shared/auth/domain/repositories/auth_repository.dart';
import 'package:logefacile/features/shared/auth/presentation/providers/auth_provider.dart';

void main() {
  testWidgets('search and status filters narrow the campaign list', (
    tester,
  ) async {
    final api = _FakeCampaignApi([
      const AdminNotificationCampaignModel(
        id: 1,
        title: 'Lancement été',
        body: 'Découvrez la nouvelle collection.',
        audience: 'tenant',
        status: 'draft',
        totalRecipients: 120,
        sentCount: 0,
        failedCount: 0,
        channels: ['in_app'],
      ),
      const AdminNotificationCampaignModel(
        id: 2,
        title: 'Info visites',
        body: 'Rappel des visites prévues cette semaine.',
        audience: 'owner',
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
    expect(find.text('Info visites'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'été');
    await tester.pumpAndSettle();

    expect(find.text('Lancement été'), findsOneWidget);
    expect(find.text('Info visites'), findsNothing);

    await tester.ensureVisible(find.byTooltip('Effacer la recherche'));
    await tester.tap(find.byTooltip('Effacer la recherche'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Envoyées'));
    await tester.tap(find.text('Envoyées'));
    await tester.pumpAndSettle();

    expect(find.text('Lancement été'), findsNothing);
    expect(find.text('Info visites'), findsOneWidget);
  });
}

class _FakeCampaignApi extends AdminNotificationCampaignApi {
  _FakeCampaignApi(this.campaigns) : super();

  final List<AdminNotificationCampaignModel> campaigns;

  @override
  Future<Map<String, dynamic>> getCampaignsPage({
    int page = 1,
    int perPage = 25,
    String? status,
    String? search,
    String? audience,
  }) async {
    var filtered = campaigns;
    if (status != null && status != 'all') {
      filtered = filtered.where((campaign) {
        if (status == 'sending')
          return ['processing', 'sending'].contains(campaign.status);
        if (status == 'partially_sent')
          return ['partial', 'partially_sent'].contains(campaign.status);
        return campaign.status == status;
      }).toList();
    }
    if (search != null && search.trim().isNotEmpty) {
      final term = search.toLowerCase();
      filtered = filtered
          .where(
            (campaign) =>
                campaign.title.toLowerCase().contains(term) ||
                campaign.name.toLowerCase().contains(term) ||
                campaign.body.toLowerCase().contains(term),
          )
          .toList();
    }
    if (audience != null && audience != 'all') {
      filtered = filtered
          .where((campaign) => campaign.audience == audience)
          .toList();
    }
    final start = (page - 1) * perPage;
    final items = filtered
        .skip(start)
        .take(perPage)
        .map(
          (campaign) => {
            'id': campaign.id,
            'name': campaign.name,
            'title': campaign.title,
            'body': campaign.body,
            'audience': campaign.audience,
            'status': campaign.status,
            'total_recipients': campaign.totalRecipients,
            'sent_count': campaign.sentCount,
            'failed_count': campaign.failedCount,
            'skipped_count': campaign.skippedCount,
            'processed_count': campaign.processedCount,
            'channels': campaign.channels,
            'requires_approval': campaign.requiresApproval,
            'created_by': campaign.createdBy,
            'approved_by': campaign.approvedBy,
            'approved_at': campaign.approvedAt?.toIso8601String(),
          },
        )
        .toList();
    return {
      'data': {
        'data': items,
        'current_page': page,
        'last_page': (filtered.length / perPage).ceil().clamp(1, 999),
        'total': filtered.length,
      },
    };
  }
}

class _AuthRepositoryFake implements AuthRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
