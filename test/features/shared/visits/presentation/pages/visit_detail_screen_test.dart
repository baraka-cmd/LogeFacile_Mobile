import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/core/theme/app_theme.dart';
import 'package:logefacile/features/shared/visits/domain/entities/visit.dart';
import 'package:logefacile/features/shared/visits/domain/repositories/visit_repository.dart';
import 'package:logefacile/features/shared/visits/presentation/pages/visit_detail_screen.dart';
import 'package:logefacile/features/shared/visits/presentation/providers/visit_provider.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets(
    'visit details show the appointment, listing, and actions clearly',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final provider = VisitProvider(repository: _VisitRepository());
      await tester.pumpWidget(
        ChangeNotifierProvider<VisitProvider>.value(
          value: provider,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const VisitDetailScreen(visitId: 12, ownerMode: false),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Détail de la visite'), findsOneWidget);
      expect(find.text('VST-20261218-ABC123'), findsWidgets);
      expect(find.text('CRÉNEAU DE VISITE'), findsOneWidget);
      expect(find.text('Logement concerné'), findsOneWidget);
      expect(find.text('Maison Himbi'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('PROPRIÉTAIRE'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('PROPRIÉTAIRE'), findsOneWidget);
      expect(find.text('Annuler la visite'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

class _VisitRepository implements VisitRepository {
  final _visit = Visit(
    id: 12,
    reference: 'VST-20261218-ABC123',
    listingId: 4,
    tenantId: 9,
    ownerId: 2,
    status: 'pending',
    requestedAt: DateTime(2026, 12, 18, 14, 47),
    requestedFor: DateTime(2026, 12, 20, 14),
    nextActionBy: 'owner',
    message: 'Je souhaite visiter le logement.',
    listingTitle: 'Maison Himbi',
    propertyType: 'house',
    neighborhood: 'Himbi',
    monthlyRent: 250,
    currency: 'USD',
    tenantName: 'Aline K.',
    ownerName: 'Jean Kambale',
    permissions: const {'can_cancel': true},
    history: [
      VisitHistoryEvent(
        action: 'requested',
        status: 'pending',
        createdAt: DateTime(2026, 12, 18, 14, 47),
        actorName: 'Aline K.',
      ),
    ],
  );

  @override
  Future<Visit> getVisit({required int id, required bool ownerMode}) async =>
      _visit;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
