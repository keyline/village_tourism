import 'dart:async';
import 'dart:convert';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setu/widgets/app_image.dart';

import 'helpers/photo_test_images.dart';

ImageProvider _publicImage(String url) =>
    kIsWeb ? NetworkImage(url) : CachedNetworkImageProvider(url);

Widget _frame(String asset, {Widget? fallback}) => MaterialApp(
  home: Scaffold(
    body: Center(
      child: SizedBox(
        width: 180,
        height: 120,
        child: AppImage(asset: asset, fit: BoxFit.contain, fallback: fallback),
      ),
    ),
  ),
);

void main() {
  tearDown(() {
    PaintingBinding.instance.imageCache.clear();
    PaintingBinding.instance.imageCache.clearLiveImages();
  });

  testWidgets('public images preserve layout and change with the URL version', (
    tester,
  ) async {
    for (final version in [1, 2]) {
      final url = 'https://images.example/banner.jpg?v=$version';
      final image = await tester.runAsync(
        () => createTestImage(width: version * 20, height: 10),
      );
      PaintingBinding.instance.imageCache.putIfAbsent(
        _publicImage(url),
        () => OneFrameImageStreamCompleter(
          SynchronousFuture(ImageInfo(image: image!)),
        ),
      );

      await tester.pumpWidget(_frame(url));
      await tester.pump();

      final widget = tester.widget<Image>(find.byType(Image));
      expect(widget.image, _publicImage(url));
      expect(widget.fit, BoxFit.contain);
      expect(widget.excludeFromSemantics, isTrue);
      expect(tester.getSize(find.byType(AppImage)), const Size(180, 120));
      expect(
        tester.widget<RawImage>(find.byType(RawImage)).image!.width,
        version * 20,
      );
      expect(tester.takeException(), isNull);
    }
  });

  for (final customFallback in [false, true]) {
    testWidgets(
      'failed public images preserve ${customFallback ? 'custom' : 'default'} fallback and size',
      (tester) async {
        const url = 'https://images.example/missing.jpg';
        final result = Completer<ImageInfo>();
        PaintingBinding.instance.imageCache.putIfAbsent(
          _publicImage(url),
          () => OneFrameImageStreamCompleter(result.future),
        );

        await tester.pumpWidget(
          _frame(
            url,
            fallback: customFallback
                ? const ColoredBox(
                    key: Key('category-fallback'),
                    color: Colors.amber,
                  )
                : null,
          ),
        );
        result.completeError(StateError('Image download failed.'));
        await tester.pumpAndSettle();

        expect(
          customFallback
              ? find.byKey(const Key('category-fallback'))
              : find.byIcon(Icons.landscape_outlined),
          findsOneWidget,
        );
        expect(tester.getSize(find.byType(AppImage)), const Size(180, 120));
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'upload previews and bundled assets keep their existing loaders',
    (tester) async {
      final bytes = await tester.runAsync(
        () => photoTestPng(width: 8, height: 4),
      );
      final preview = 'data:image/png;base64,${base64Encode(bytes!)}';
      for (final asset in [preview, 'assets/images/village.jpg', preview]) {
        await tester.pumpWidget(_frame(asset));
        final widget = tester.widget<Image>(find.byType(Image));
        expect(
          widget.image,
          asset == preview ? isA<MemoryImage>() : isA<AssetImage>(),
        );
        await tester.runAsync(
          () => precacheImage(
            widget.image,
            tester.element(find.byType(AppImage)),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.widget<RawImage>(find.byType(RawImage)).image, isNotNull);
        expect(tester.getSize(find.byType(AppImage)), const Size(180, 120));
        expect(tester.takeException(), isNull);
      }
    },
  );
}
