import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setu/widgets/artwork_image.dart';

void main() {
  testWidgets('every bundled SVG decodes with the Flutter renderer', (
    tester,
  ) async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    for (final asset in manifest.listAssets().where(
      (asset) => asset.endsWith('.svg'),
    )) {
      final picture = await tester.runAsync(
        () => vg.loadPicture(SvgAssetLoader(asset), null),
      );
      expect(picture!.size.isEmpty, isFalse, reason: asset);
      picture.picture.dispose();
    }
  });

  for (final (name, size) in [
    ('tours', const Size(58, 58)),
    ('attractions', const Size(58, 58)),
    ('events', const Size(58, 58)),
    ('home', const Size(22, 22)),
    ('activity', const Size(22, 22)),
    ('profile', const Size(22, 22)),
    ('bell', const Size(22, 22)),
    ('nav-birds-left', const Size(64, 34)),
    ('view-all-arrow', const Size(12, 6.4)),
    ('empty-events', const Size(42, 44)),
    ('bottom-navigation', const Size(430, 78)),
    ('odisha-header', const Size(112, 74)),
    ('odisha-wheel', const Size(166.8, 148.8)),
  ]) {
    testWidgets('$name artwork preserves the original appearance', (
      tester,
    ) async {
      const boundaryKey = Key('artwork-comparison');
      final isOdisha = name.startsWith('odisha-');
      final base = 'assets/images/xd-${isOdisha ? name : 'jharkhand-$name'}';
      final reference = File(
        isOdisha
            ? 'test/fixtures/artwork/xd-$name.svg'
            : 'test/fixtures/artwork/xd-jharkhand-$name.png',
      );
      final loader = isOdisha
          ? SvgStringLoader(reference.readAsStringSync())
          : SvgAssetLoader('$base.svg');
      final fit = name == 'bottom-navigation' ? BoxFit.fill : BoxFit.contain;
      await tester.pumpWidget(const MaterialApp(home: SizedBox()));
      final context = tester.element(find.byType(SizedBox).first);
      await tester.runAsync(() async {
        await svg.cache.putIfAbsent(
          loader.cacheKey(context),
          () => loader.loadBytes(context),
        );
        await precacheImage(
          isOdisha ? AssetImage('$base.png') : FileImage(reference),
          context,
        );
      });

      Future<Uint8List> capture(String extension, double pixelRatio) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Align(
              alignment: Alignment.topLeft,
              child: RepaintBoundary(
                key: boundaryKey,
                child: SizedBox.fromSize(
                  size: size,
                  child: ColoredBox(
                    color: Colors.white,
                    child: extension == 'png'
                        ? isOdisha
                              ? ArtworkImage(
                                  '$base.png',
                                  width: size.width,
                                  height: size.height,
                                  fit: fit,
                                )
                              : Image.file(
                                  reference,
                                  width: size.width,
                                  height: size.height,
                                  fit: fit,
                                  excludeFromSemantics: true,
                                )
                        : isOdisha
                        ? SvgPicture(
                            loader,
                            width: size.width,
                            height: size.height,
                            fit: fit,
                            excludeFromSemantics: true,
                          )
                        : ArtworkImage(
                            '$base.svg',
                            width: size.width,
                            height: size.height,
                            fit: fit,
                          ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.getSize(find.byKey(boundaryKey)), size);
        final boundary = tester.renderObject<RenderRepaintBoundary>(
          find.byKey(boundaryKey),
        );
        final bytes = await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: pixelRatio);
          final data = await image.toByteData(
            format: ui.ImageByteFormat.rawRgba,
          );
          image.dispose();
          return data!.buffer.asUint8List();
        });
        return bytes!;
      }

      for (final pixelRatio in isOdisha ? [1.0, 3.0, 4.0] : [3.0]) {
        final before = await capture('png', pixelRatio);
        final after = await capture('svg', pixelRatio);
        expect(after.length, before.length);
        var difference = 0;
        for (var index = 0; index < before.length; index++) {
          difference += (before[index] - after[index]).abs();
        }
        // Vector edge antialiasing differs from resampling a high-resolution PNG.
        expect(
          difference / before.length,
          lessThan(4),
          reason: '$name at $pixelRatio',
        );
      }
      expect(tester.takeException(), isNull);
    });
  }
}
