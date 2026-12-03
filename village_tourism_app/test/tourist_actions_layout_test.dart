import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setu/screens/activity/widgets/activity_card.dart';
import 'package:setu/screens/activity_details/activity_details_screen.dart';

import 'helpers/tourist_action_helpers.dart';

void main() {
  for (final size in [
    const Size(320, 700),
    const Size(390, 844),
    const Size(640, 360),
    const Size(1024, 768),
  ]) {
    testWidgets(
      'request, confirmation and activity fit $size at double text size',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetViewInsets);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await openSignedInRequest(tester, 'homestay');
        tester.view.viewInsets = FakeViewPadding(
          bottom: size.height < 500 ? 160 : 280,
        );
        await tester.pumpAndSettle();
        await enterRequestField(tester, 'request-name', 'Mira');
        await enterRequestField(
          tester,
          'request-message',
          'Could you share more information about a village stay?',
        );
        await tapVisible(tester, find.byKey(const Key('submit-request')));
        tester.view.resetViewInsets();
        await tester.pumpAndSettle();
        expect(find.text('Enquiry saved'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tapVisible(tester, find.text('View My Activity'));
        await tester.scrollUntilVisible(
          find.byType(ActivityCard),
          160,
          scrollable: find.byType(Scrollable).last,
        );
        await tapVisible(tester, find.byType(ActivityCard));
        expect(find.byType(ActivityDetailsScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
