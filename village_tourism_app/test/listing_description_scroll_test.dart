import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setu/theme/app_theme.dart';
import 'package:setu/widgets/listing_description.dart';

void main() {
  final paragraphs = List.generate(
    35,
    (index) => 'Paragraph $index explores local village crafts and traditions.',
  );
  final longText = '${paragraphs.join('\n\n')}\nEnd of description';
  final longHtml =
      '${paragraphs.map((text) => '<p>$text</p>').join()}'
      '<p><strong>End of description</strong></p>';

  Future<void> pumpDescription(
    WidgetTester tester, {
    required String text,
    String html = '',
    double textScale = 1,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: Scaffold(
          body: ListView(
            children: [
              const SizedBox(
                height: 80,
                child: Center(child: Text('Page scroll area')),
              ),
              ListingDescription(text: text, html: html),
              const Text('Videos below description'),
              const SizedBox(height: 600),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder innerScrollable() => find.descendant(
    of: find.byType(ListingDescription),
    matching: find.byType(Scrollable),
  );

  for (final formatted in [false, true]) {
    testWidgets(
      'long ${formatted ? 'formatted' : 'plain'} text scrolls within its height limit',
      (tester) async {
        await pumpDescription(
          tester,
          text: longText,
          html: formatted ? longHtml : '',
        );
        final description = find.byType(ListingDescription);
        final inner = tester.state<ScrollableState>(innerScrollable()).position;
        final outer = tester
            .state<ScrollableState>(find.byType(Scrollable).first)
            .position;
        expect(tester.getSize(description).height, 220);
        expect(inner.maxScrollExtent, greaterThan(0));
        expect(
          find.text('Videos below description').hitTestable(),
          findsOneWidget,
        );
        expect(
          tester.widget<Scrollbar>(find.byType(Scrollbar)).thumbVisibility,
          isTrue,
        );

        await tester.drag(description, const Offset(0, -180));
        await tester.pumpAndSettle();
        expect(inner.pixels, greaterThan(0));
        expect(outer.pixels, 0);
        if (formatted) {
          final lastParagraph = find.text(
            'End of description',
            findRichText: true,
          );
          await tester.drag(description, const Offset(0, -4000));
          await tester.pumpAndSettle();
          expect(lastParagraph.hitTestable(), findsOneWidget);
          expect(outer.pixels, 0);
        } else {
          expect(find.text(longText), findsOneWidget);
        }
        final innerOffset = inner.pixels;
        await tester.drag(find.text('Page scroll area'), const Offset(0, -120));
        await tester.pumpAndSettle();
        expect(outer.pixels, greaterThan(0));
        expect(inner.pixels, innerOffset);
        expect(
          find.text('Videos below description').hitTestable(),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'short descriptions keep their natural height and allow page scrolling',
    (tester) async {
      await pumpDescription(tester, text: 'A short description.');
      final description = find.byType(ListingDescription);
      final inner = tester.state<ScrollableState>(innerScrollable()).position;
      expect(tester.getSize(description).height, lessThan(60));
      expect(inner.maxScrollExtent, 0);
      await tester.drag(description, const Offset(0, -100));
      await tester.pumpAndSettle();
      final outer = tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position;
      expect(outer.pixels, greaterThan(0));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('replacing a description starts the new text at the top', (
    tester,
  ) async {
    await pumpDescription(tester, text: longText, html: longHtml);
    await tester.drag(find.byType(ListingDescription), const Offset(0, -150));
    await tester.pumpAndSettle();
    expect(
      tester.state<ScrollableState>(innerScrollable()).position.pixels,
      greaterThan(0),
    );
    await pumpDescription(
      tester,
      text: '$longText updated',
      html: '<p>New introduction</p>$longHtml',
    );
    expect(tester.state<ScrollableState>(innerScrollable()).position.pixels, 0);
    expect(
      find.text('New introduction', findRichText: true).hitTestable(),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  for (final size in [const Size(320, 568), const Size(640, 320)]) {
    testWidgets('long formatted content fits $size with large text', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpDescription(
        tester,
        text: longText,
        html: longHtml,
        textScale: 2,
      );
      expect(tester.getSize(find.byType(ListingDescription)).height, 220);
      await tester.drag(find.byType(ListingDescription), const Offset(0, -60));
      await tester.pumpAndSettle();
      expect(
        tester.state<ScrollableState>(innerScrollable()).position.pixels,
        greaterThan(0),
      );
      expect(tester.takeException(), isNull);
    });
  }
}
