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

Widget _frame(
  String asset, {
  Widget? fallback,
  bool thumbnail = false,
  BoxFit fit = BoxFit.contain,
  double pixelRatio = 1,
  Size size = const Size(180, 120),
}) => MaterialApp(
  home: Scaffold(
    body: Center(
      child: MediaQuery(
        data: MediaQueryData(devicePixelRatio: pixelRatio),
        child: SizedBox(
          width: size.width,
          height: size.height,
          child: AppImage(
            asset: asset,
            fit: fit,
            fallback: fallback,
            thumbnail: thumbnail,
          ),
        ),
      ),
    ),
  ),
);

void main() {
  tearDown(() {
    PaintingBinding.instance.imageCache.clear();
    PaintingBinding.instance.imageCache.clearLiveImages();
  });

  for (final (width, height, fit, expected) in [
    (1600, 900, BoxFit.cover, const Size(427, 240)),
    (600, 1200, BoxFit.cover, const Size(360, 720)),
    (2400, 400, BoxFit.cover, const Size(1440, 240)),
    (1600, 900, BoxFit.contain, const Size(360, 203)),
    (80, 40, BoxFit.cover, const Size(80, 40)),
  ]) {
    testWidgets(
      'thumbnail decoding preserves $width x $height proportions with $fit',
      (tester) async {
        final bytes = await tester.runAsync(
          () => photoTestPng(width: width, height: height),
        );
        final asset = 'data:image/png;base64,${base64Encode(bytes!)}';
        await tester.pumpWidget(
          _frame(asset, thumbnail: true, fit: fit, pixelRatio: 2),
        );
        final provider = tester.widget<Image>(find.byType(Image)).image;
        await tester.runAsync(
          () => precacheImage(provider, tester.element(find.byType(AppImage))),
        );
        await tester.pumpAndSettle();
        final decoded = tester.widget<RawImage>(find.byType(RawImage)).image!;
        expect(
          Size(decoded.width.toDouble(), decoded.height.toDouble()),
          expected,
        );
        expect(tester.getSize(find.byType(AppImage)), const Size(180, 120));
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('thumbnail cache cannot reduce detail image resolution', (
    tester,
  ) async {
    final bytes = await tester.runAsync(
      () => photoTestPng(width: 1600, height: 900),
    );
    final asset = 'data:image/png;base64,${base64Encode(bytes!)}';
    final widths = <int>[];
    for (final thumbnail in [true, false, true]) {
      await tester.pumpWidget(
        _frame(asset, thumbnail: thumbnail, pixelRatio: 2),
      );
      final provider = tester.widget<Image>(find.byType(Image)).image;
      await tester.runAsync(
        () => precacheImage(provider, tester.element(find.byType(AppImage))),
      );
      await tester.pumpAndSettle();
      widths.add(tester.widget<RawImage>(find.byType(RawImage)).image!.width);
    }
    expect(widths, [360, 1600, 360]);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'thumbnail decoding follows changes to layout and pixel density',
    (tester) async {
      final bytes = await tester.runAsync(
        () => photoTestPng(width: 1600, height: 900),
      );
      final asset = 'data:image/png;base64,${base64Encode(bytes!)}';
      final widths = <int>[];
      for (final (size, pixelRatio) in [
        (const Size(180, 120), 1.0),
        (const Size(180, 120), 3.0),
        (const Size(300, 200), 3.0),
      ]) {
        await tester.pumpWidget(
          _frame(asset, thumbnail: true, size: size, pixelRatio: pixelRatio),
        );
        final provider = tester.widget<Image>(find.byType(Image)).image;
        await tester.runAsync(
          () => precacheImage(provider, tester.element(find.byType(AppImage))),
        );
        await tester.pumpAndSettle();
        widths.add(tester.widget<RawImage>(find.byType(RawImage)).image!.width);
      }
      expect(widths, [180, 540, 900]);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'a thumbnail without a tight display size keeps its original resolution',
    (tester) async {
      final bytes = await tester.runAsync(
        () => photoTestPng(width: 1600, height: 900),
      );
      final asset = 'data:image/png;base64,${base64Encode(bytes!)}';
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(child: AppImage(asset: asset, thumbnail: true)),
          ),
        ),
      );
      final provider = tester.widget<Image>(find.byType(Image)).image;
      await tester.runAsync(
        () => precacheImage(provider, tester.element(find.byType(AppImage))),
      );
      await tester.pumpAndSettle();
      expect(tester.widget<RawImage>(find.byType(RawImage)).image!.width, 1600);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('a corrupt thumbnail keeps the supplied fallback and layout', (
    tester,
  ) async {
    final asset =
        'data:image/png;base64,${base64Encode([137, 80, 78, 71, 13, 10, 26, 10, 0, 0, 0, 0])}';
    await tester.pumpWidget(
      _frame(asset, thumbnail: true, fallback: const Text('Category artwork')),
    );
    final provider = tester.widget<Image>(find.byType(Image)).image;
    await tester.runAsync(
      () => precacheImage(
        provider,
        tester.element(find.byType(AppImage)),
        onError: (_, _) {},
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Category artwork'), findsOneWidget);
    expect(tester.getSize(find.byType(AppImage)), const Size(180, 120));
    expect(tester.takeException(), isNull);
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
