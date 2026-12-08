import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setu/models/youtube_video.dart';
import 'package:setu/screens/villager_content/content_video_fields.dart';

void main() {
  test('YouTube links accept video formats and reject unsafe addresses', () {
    const valid = [
      'https://youtu.be/dQw4w9WgXcQ',
      'https://www.youtube.com/watch?v=dQw4w9WgXcQ&t=3',
      'https://m.youtube.com/shorts/dQw4w9WgXcQ',
      'https://youtube.com/live/dQw4w9WgXcQ',
      'https://www.youtube-nocookie.com/embed/dQw4w9WgXcQ',
    ];
    for (final url in valid) {
      expect(YouTubeVideo.id(url), 'dQw4w9WgXcQ');
    }
    for (final url in [
      'https://youtu.be',
      'https://youtu.be/',
      'http://youtu.be/dQw4w9WgXcQ',
      'https://youtube.com.evil.test/watch?v=dQw4w9WgXcQ',
      'https://evil.test@youtube.com/watch?v=dQw4w9WgXcQ',
      'https://youtube.com:8443/watch?v=dQw4w9WgXcQ',
      'https://youtube.com/playlist?list=123',
      'javascript:alert(1)',
    ]) {
      expect(YouTubeVideo.id(url), isNull, reason: url);
    }
  });

  Future<void> open(
    WidgetTester tester, {
    List<String> urls = const [],
    required ValueChanged<List<String>> onChanged,
    GlobalKey<FormState>? form,
    int limit = 5,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Form(
              key: form,
              child: ContentVideoFields(
                urls: urls,
                limit: limit,
                onChanged: onChanged,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'add previews, open on YouTube, and remove existing and new videos',
    (tester) async {
      final calls = <MethodCall>[];
      const channel = MethodChannel('plugins.flutter.io/url_launcher');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            calls.add(call);
            return true;
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null),
      );
      var values = <String>[];
      await open(
        tester,
        urls: ['https://youtu.be/dQw4w9WgXcQ'],
        onChanged: (urls) => values = urls,
      );
      final image = tester.widget<Image>(find.byType(Image).first);
      expect(
        (image.image as NetworkImage).url,
        'https://i.ytimg.com/vi/dQw4w9WgXcQ/hqdefault.jpg',
      );
      await tester.tap(find.byKey(const Key('open-youtube-0')));
      await tester.pumpAndSettle();
      expect(calls.single.method, 'launch');
      expect(
        calls.single.arguments['url'],
        'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
      );
      expect(calls.single.arguments['useWebView'], isFalse);
      await tester.ensureVisible(find.byKey(const Key('add-youtube-link')));
      await tester.tap(find.byKey(const Key('add-youtube-link')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('youtube-link-1')),
        'https://youtube.com/shorts/aqz-KE-bpKQ',
      );
      await tester.pumpAndSettle();
      expect(values.length, 2);
      expect(find.byType(Image), findsNWidgets(2));
      await tester.ensureVisible(find.byTooltip('Remove video 1'));
      await tester.tap(find.byTooltip('Remove video 1'));
      await tester.pumpAndSettle();
      expect(values, ['https://youtube.com/shorts/aqz-KE-bpKQ']);
      expect(calls.length, 1);
      await tester.tap(find.byTooltip('Remove video 1'));
      await tester.pumpAndSettle();
      expect(values, isEmpty);
      expect(find.byType(Image), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('invalid, duplicate, empty rows and link limits are enforced', (
    tester,
  ) async {
    final form = GlobalKey<FormState>();
    await open(tester, form: form, limit: 2, onChanged: (_) {});
    await tester.ensureVisible(find.byKey(const Key('add-youtube-link')));
    await tester.tap(find.byKey(const Key('add-youtube-link')));
    await tester.pumpAndSettle();
    expect(form.currentState!.validate(), isFalse);
    await tester.enterText(
      find.byKey(const Key('youtube-link-0')),
      'https://example.test/video',
    );
    expect(form.currentState!.validate(), isFalse);
    await tester.enterText(
      find.byKey(const Key('youtube-link-0')),
      'https://youtu.be/dQw4w9WgXcQ',
    );
    await tester.pumpAndSettle();
    expect(form.currentState!.validate(), isTrue);
    await tester.ensureVisible(find.byKey(const Key('add-youtube-link')));
    await tester.ensureVisible(find.byKey(const Key('add-youtube-link')));
    await tester.tap(find.byKey(const Key('add-youtube-link')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('youtube-link-1')),
      'https://youtu.be/dQw4w9WgXcQ',
    );
    await tester.pumpAndSettle();
    expect(form.currentState!.validate(), isFalse);
    expect(
      tester
          .widget<TextButton>(find.byKey(const Key('add-youtube-link')))
          .onPressed,
      isNull,
    );
    await tester.enterText(
      find.byKey(const Key('youtube-link-1')),
      'https://youtu.be/aqz-KE-bpKQ',
    );
    expect(form.currentState!.validate(), isTrue);
  });

  testWidgets(
    'the default limit is five links and removing one allows another',
    (tester) async {
      var values = <String>[];
      await open(tester, onChanged: (urls) => values = urls);
      final add = find.byKey(const Key('add-youtube-link'));
      for (var index = 0; index < 5; index++) {
        await tester.ensureVisible(add);
        await tester.tap(add);
        await tester.pumpAndSettle();
      }
      expect(find.byType(TextFormField), findsNWidgets(5));
      expect(values.length, 5);
      expect(tester.widget<TextButton>(add).onPressed, isNull);
      await tester.ensureVisible(find.byTooltip('Remove video 1'));
      await tester.tap(find.byTooltip('Remove video 1'));
      await tester.pumpAndSettle();
      expect(values.length, 4);
      expect(tester.widget<TextButton>(add).onPressed, isNotNull);
    },
  );

  testWidgets(
    'compact preview keeps removal inside the video on a narrow screen',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await open(
        tester,
        urls: ['https://youtu.be/dQw4w9WgXcQ'],
        onChanged: (_) {},
      );
      final preview = tester.getRect(
        find.byKey(const Key('youtube-preview-0')),
      );
      final remove = tester.getRect(find.byTooltip('Remove video 1'));
      expect(preview.height, lessThanOrEqualTo(128));
      expect(preview.contains(remove.center), isTrue);
      expect(remove.width, greaterThanOrEqualTo(48));
      expect(find.text('1/5'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('a failed external launch shows a useful message', (
    tester,
  ) async {
    const channel = MethodChannel('plugins.flutter.io/url_launcher');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (_) async => false);
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null),
    );
    await open(
      tester,
      urls: ['https://youtu.be/dQw4w9WgXcQ'],
      onChanged: (_) {},
    );
    await tester.tap(find.byKey(const Key('open-youtube-0')));
    await tester.pumpAndSettle();
    expect(
      find.text('Could not open YouTube. Please try again.'),
      findsOneWidget,
    );
  });
}
