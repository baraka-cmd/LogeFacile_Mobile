import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:logefacile/features/shared/auth/domain/repositories/auth_repository.dart';
import 'package:logefacile/features/shared/auth/presentation/providers/auth_provider.dart';
import 'package:logefacile/features/shared/support/domain/entities/faq.dart';
import 'package:logefacile/features/shared/support/domain/entities/faq_catalog_snapshot.dart';
import 'package:logefacile/features/shared/support/domain/repositories/support_repository.dart';
import 'package:logefacile/features/shared/support/presentation/pages/faq_screen.dart';
import 'package:logefacile/features/shared/support/presentation/providers/support_provider.dart';

void main() {
  testWidgets('hides the helpful vote action for guests', (tester) async {
    final faq = Faq(
      id: 1,
      question: 'Comment trouver un logement ?',
      answer: 'Utilisez les filtres de recherche.',
      slug: 'trouver-logement',
    );
    final authProvider = AuthProvider(authRepository: _UnusedAuthRepository());
    final supportProvider = SupportProvider(
      supportRepository: _FaqRepository(faq),
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
          ChangeNotifierProvider<SupportProvider>.value(value: supportProvider),
        ],
        child: const MaterialApp(home: FaqScreen()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(faq.question));
    await tester.pumpAndSettle();

    expect(find.text(faq.answer), findsOneWidget);
    expect(find.text('Utile'), findsNothing);
  });
}

class _FaqRepository implements SupportRepository {
  _FaqRepository(this.faq);

  final Faq faq;

  @override
  Future<FaqCatalogSnapshot> getFaqCatalog() async =>
      FaqCatalogSnapshot(faqs: [faq], categories: const [], isStale: false);

  @override
  Future<List<Faq>> searchFaqs(String query) async => [faq];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _UnusedAuthRepository implements AuthRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
