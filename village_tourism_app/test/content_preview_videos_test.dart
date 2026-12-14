import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setu/screens/villager_content/content_preview_media.dart';
import 'package:setu/theme/app_theme.dart';

const urls = [
  'https://youtu.be/dQw4w9WgXcQ',
  'https://www.youtube.com/watch?v=jNQXAC9IVRw',
  'https://youtu.be/9bZkp7q19f0',
  'https://youtu.be/L_jWHffIx5E',
  'https://youtu.be/kJQP7kiw5Fk',
];

Future<void> pumpVideos(WidgetTester tester, List<String> videos) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: ContentPreviewVideos(urls: videos),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('one valid video retains its full-width horizontal card', (
    tester,
  ) async {
    await pumpVideos(tester, [urls.first]);
    expect(find.text('Watch on YouTube'), findsOneWidget);
    expect(find.text('Video 1'), findsNothing);
    expect(
      tester.getSize(find.byKey(const ValueKey('preview-video-0'))).width,
      768,
    );
    expect(
      tester.getSize(find.byKey(const ValueKey('preview-video-0'))).height,
      72,
    );
  });

  for (final count in [2, 3, 5]) {
    for (final size in [const Size(320, 568), const Size(640, 360)]) {
      testWidgets('$count videos form two columns on $size with large text', (
        tester,
      ) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pumpVideos(tester, urls.take(count).toList());
        final first = find.byKey(const ValueKey('preview-video-0'));
        final second = find.byKey(const ValueKey('preview-video-1'));
        expect(tester.getTopLeft(first).dy, tester.getTopLeft(second).dy);
        expect(
          tester.getTopLeft(second).dx,
          greaterThan(tester.getTopRight(first).dx),
        );
        expect(tester.getSize(first).width, closeTo((size.width - 42) / 2, .1));
        expect(find.text('Watch on YouTube'), findsNothing);
        expect(find.text('Video $count'), findsNothing);
        expect(
          tester.getSize(first).height,
          closeTo(tester.getSize(first).width * 9 / 16, .1),
        );
        if (count > 2) {
          final third = find.byKey(const ValueKey('preview-video-2'));
          expect(tester.getTopLeft(third).dx, tester.getTopLeft(first).dx);
          expect(
            tester.getTopLeft(third).dy,
            greaterThan(tester.getBottomLeft(first).dy),
          );
        }
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets(
    'invalid URLs are excluded before choosing single or grid layout',
    (tester) async {
      await pumpVideos(tester, [
        'https://evil.test/watch?v=dQw4w9WgXcQ',
        urls.first,
      ]);
      expect(find.byKey(const ValueKey('preview-video-0')), findsNothing);
      expect(find.text('Watch on YouTube'), findsOneWidget);
      await pumpVideos(tester, ['invalid']);
      expect(find.byType(InkWell), findsNothing);
    },
  );

  testWidgets('each grid card opens its own video externally', (tester) async {
    final calls = <MethodCall>[];
    const channel = MethodChannel('plugins.flutter.io/url_launcher');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      calls.add(call);
      return true;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      ),
    );
    await pumpVideos(tester, urls.take(2).toList());
    final semantics = tester.ensureSemantics();
    try {
      expect(find.bySemanticsLabel('Watch video 2 on YouTube'), findsOneWidget);
    } finally {
      semantics.dispose();
    }
    for (final index in [0, 1]) {
      await tester.tap(find.byKey(ValueKey('preview-video-$index')));
      await tester.pumpAndSettle();
    }
    expect(calls.map((call) => (call.arguments as Map)['url']), [
      'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
      'https://www.youtube.com/watch?v=jNQXAC9IVRw',
    ]);
    expect(
      calls.every((call) => (call.arguments as Map)['useWebView'] == false),
      isTrue,
    );
  });
}
