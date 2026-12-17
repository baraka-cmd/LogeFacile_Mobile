import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/features/listings/presentation/pages/listing_form_screen.dart';
import 'package:logefacile/features/listings/presentation/providers/listing_provider.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('listing form presents clear progress and required details', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => ListingProvider(),
        child: const MaterialApp(home: ListingFormScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Présentez votre logement'), findsOneWidget);
    expect(find.text('Étape 1/5'), findsOneWidget);
    expect(find.text('Titre de l’annonce'), findsOneWidget);
    expect(find.text('Continuer'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
