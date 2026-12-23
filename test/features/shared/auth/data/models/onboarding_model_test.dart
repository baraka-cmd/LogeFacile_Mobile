import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:logefacile/features/shared/auth/data/models/onboarding_model.dart';
import 'package:logefacile/features/shared/auth/presentation/widgets/onboarding_slide.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('each onboarding step has a bundled illustration', () async {
    final slides = OnboardingModel.slides;

    expect(slides, hasLength(4));
    expect(slides.map((slide) => slide.imagePath).toList(), [
      'assets/images/onboarding/find-a-home.svg',
      'assets/images/onboarding/refine-search-by-location.svg',
      'assets/images/onboarding/save-favorite-homes.svg',
      'assets/images/onboarding/publish-a-home.svg',
    ]);
    for (final slide in slides) {
      await rootBundle.load(slide.imagePath);
    }

    expect(slides[0].description, contains('logements'));
    expect(slides[2].title, contains('favoris'));
  });

  testWidgets('renders the illustration without a circular frame', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(400, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(home: OnboardingSlide(model: OnboardingModel.slides.first)),
    );
    await tester.pumpAndSettle();

    final image = tester.widget<SvgPicture>(find.byType(SvgPicture).first);
    expect(image.fit, BoxFit.contain);
    expect(tester.takeException(), isNull);
    expect(find.byType(ClipRRect), findsNothing);
    expect(
      find.byWidgetPredicate((widget) {
        if (widget is! Container) {
          return false;
        }
        final decoration = widget.decoration;
        return decoration is BoxDecoration &&
            decoration.shape == BoxShape.circle;
      }),
      findsNothing,
    );
  });
}
