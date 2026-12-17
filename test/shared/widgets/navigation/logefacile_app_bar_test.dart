import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logefacile/shared/widgets/navigation/logefacile_app_bar.dart';

void main() {
  testWidgets('shared app bar renders a reactive title and opens the drawer', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          appBar: LogeFacileAppBar(
            title: 'Titre de secours',
            titleWidget: const Text('Notifications (2)'),
            showNotifications: false,
          ),
          drawer: const Drawer(
            child: Text('Navigation LogeFacile'),
          ),
          body: const SizedBox.expand(),
        ),
      ),
    );

    expect(find.text('Notifications (2)'), findsOneWidget);
    expect(find.text('Titre de secours'), findsNothing);
    expect(find.byTooltip('Notifications'), findsNothing);
    expect(find.byTooltip('Ouvrir le menu'), findsOneWidget);

    await tester.tap(find.byTooltip('Ouvrir le menu'));
    await tester.pumpAndSettle();

    expect(find.text('Navigation LogeFacile'), findsOneWidget);
  });
}
