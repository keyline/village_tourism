import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setu/data/demo_listings.dart';
import 'package:setu/models/listing.dart';
import 'package:setu/theme/app_theme.dart';
import 'package:setu/widgets/listing_preview_sheet.dart';
import 'package:setu/widgets/listing_price.dart';

Future<void> openPreview(WidgetTester tester, Listing listing) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => showListingPreview(context, listing),
            child: const Text('Open preview'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open preview'));
  await tester.pumpAndSettle();
}

String previewPrice(Listing listing) =>
    '${listingPrice(listing)}${listing.priceUnit.isEmpty ? '' : ' / ${listing.priceUnit}'}';

void main() {
  testWidgets('preview follows content height without a blank bottom section', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPadding);
    final heights = <double>[];

    for (final listing in [demoListings.first, demoListings.last]) {
      await openPreview(tester, listing);
      final action = find.widgetWithText(FilledButton, 'View full details');
      await tester.scrollUntilVisible(
        action,
        100,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      final sheet = tester.getRect(find.byType(ListingPreviewSheet));
      heights.add(sheet.height);
      expect(sheet.bottom, closeTo(844, 0.1));
      expect(
        sheet.bottom - tester.getRect(action).bottom,
        inInclusiveRange(24, 50),
      );
      await tester.scrollUntilVisible(
        find.byTooltip('Close preview'),
        -100,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.byTooltip('Close preview'));
      await tester.pumpAndSettle();
    }

    expect(heights.last, greaterThan(heights.first));
  });

  for (final size in [const Size(320, 568), const Size(640, 360)]) {
    testWidgets('preview scrolls on $size with enlarged text', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final listing = demoListings.last;
      await openPreview(tester, listing);
      final sheet = find.byType(ListingPreviewSheet);
      final scrollable = find.descendant(
        of: sheet,
        matching: find.byType(Scrollable),
      );
      final position = tester.state<ScrollableState>(scrollable).position;
      expect(position.maxScrollExtent, greaterThan(0));
      await tester.scrollUntilVisible(
        find.text(previewPrice(listing)),
        150,
        scrollable: scrollable,
      );
      await tester.pumpAndSettle();
      final price = tester.getRect(find.text(previewPrice(listing)));
      expect(price.bottom, lessThanOrEqualTo(tester.getRect(sheet).bottom));
      expect(price.top, greaterThanOrEqualTo(tester.getRect(sheet).top));
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
        find.byTooltip('Close preview'),
        -150,
        scrollable: scrollable,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Close preview'));
      await tester.pumpAndSettle();
      expect(sheet, findsNothing);
    });
  }
}
