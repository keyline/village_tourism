import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setu/screens/villager_content/content_multi_select_field.dart';
import 'package:setu/theme/app_theme.dart';

void main() {
  for (final scenario in [
    (name: 'portrait', size: const Size(360, 800), keyboard: 0.0),
    (name: 'portrait keyboard', size: const Size(360, 800), keyboard: 300.0),
    (name: 'landscape keyboard', size: const Size(640, 360), keyboard: 180.0),
  ]) {
    testWidgets('Done stays visible with a long list in ${scenario.name}', (
      tester,
    ) async {
      tester.view.physicalSize = scenario.size;
      tester.view.devicePixelRatio = 1;
      tester.view.viewPadding = const FakeViewPadding(bottom: 24);
      tester.view.padding = const FakeViewPadding(bottom: 24);
      addTearDown(tester.view.reset);
      Set<String>? result;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: ContentMultiSelectField(
              label: 'Offering types',
              options: {for (var i = 0; i < 40; i++) '$i': 'Option $i'},
              selected: const {'0'},
              onChanged: (value) => result = value,
            ),
          ),
        ),
      );
      await tester.tap(find.byType(ContentMultiSelectField));
      await tester.pumpAndSettle();
      final done = find.byKey(const Key('confirm-content-choices'));
      expect(done.hitTestable(), findsOneWidget);
      final initialPosition = tester.getTopLeft(done);
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(done), initialPosition);
      expect(done.hitTestable(), findsOneWidget);

      if (scenario.keyboard > 0) {
        await tester.drag(find.byType(CustomScrollView), const Offset(0, 1200));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('content-choice-search')));
        tester.view.viewInsets = FakeViewPadding(bottom: scenario.keyboard);
        tester.view.padding = FakeViewPadding.zero;
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);
      expect(done.hitTestable(), findsOneWidget);
      expect(
        tester.getBottomRight(done).dy,
        lessThanOrEqualTo(
          scenario.size.height -
              scenario.keyboard -
              (scenario.keyboard > 0 ? 0 : 24),
        ),
      );
      await tester.tap(done);
      await tester.pumpAndSettle();
      expect(result, {'0'});
      expect(find.byKey(const Key('content-choice-search')), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
