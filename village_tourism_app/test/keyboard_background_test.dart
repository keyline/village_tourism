import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setu/theme/app_theme.dart';
import 'package:setu/theme/heritage_theme.dart';

Future<List<int>> backgroundPixels(
  WidgetTester tester,
  GlobalKey boundaryKey,
  Rect viewport,
) async {
  final boundary =
      boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final image = (await tester.runAsync(() => boundary.toImage(pixelRatio: 1)))!;
  final bytes = (await tester.runAsync(
    () => image.toByteData(format: ui.ImageByteFormat.rawRgba),
  ))!;
  final pixels = <int>[];
  for (var y = viewport.top.ceil() + 2; y < viewport.bottom.floor() - 2; y++) {
    for (var x = 3; x < 8; x++) {
      pixels.add(bytes.getUint32((y * image.width + x) * 4));
    }
  }
  image.dispose();
  return pixels;
}

void main() {
  for (final region in [HeritageRegion.jharkhand, HeritageRegion.odisha]) {
    for (final layout in ['account', 'workspace', 'shell']) {
      testWidgets('$region $layout keeps artwork fixed while forms resize', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        tester.view.padding = const FakeViewPadding(top: 24, bottom: 20);
        tester.view.viewPadding = const FakeViewPadding(top: 24, bottom: 20);
        addTearDown(tester.view.reset);
        final boundaryKey = GlobalKey();
        final hasFooter = layout != 'account';
        final form = SingleChildScrollView(
          key: const Key('form-viewport'),
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              for (var index = 0; index < 10; index++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 20),
                  child: TextField(key: Key('field-$index')),
                ),
              FilledButton(onPressed: () {}, child: const Text('Submit')),
            ],
          ),
        );
        Widget page({required bool sharedBackground, Key? scaffoldKey}) =>
            MaterialApp(
              theme: AppTheme.lightFor(
                region.primaryColor,
                background: region.backgroundColor,
              ),
              home: RepaintBoundary(
                key: boundaryKey,
                child: HeritageIdentity(
                  region: region,
                  child: sharedBackground
                      ? HeritageScaffold(
                          key: scaffoldKey,
                          appBar: layout == 'shell'
                              ? null
                              : AppBar(title: const Text('Form')),
                          bottomNavigationBar: hasFooter
                              ? const SafeArea(
                                  top: false,
                                  child: SizedBox(height: 60),
                                )
                              : null,
                          body: form,
                        )
                      : Scaffold(
                          appBar: layout == 'shell'
                              ? null
                              : AppBar(title: const Text('Form')),
                          bottomNavigationBar: hasFooter
                              ? const SafeArea(
                                  top: false,
                                  child: SizedBox(height: 60),
                                )
                              : null,
                          body: HeritagePaper(child: form),
                        ),
                ),
              ),
            );
        await tester.pumpWidget(page(sharedBackground: false));
        final context = tester.element(find.byKey(const Key('form-viewport')));
        await tester.runAsync(
          () => precacheImage(
            ExactAssetImage(
              'assets/images/xd-${region.name}-watermark.png',
              scale: 3,
            ),
            context,
          ),
        );
        await tester.pumpAndSettle();
        final originalViewport = tester.getRect(
          find.byKey(const Key('form-viewport')),
        );
        final sampledViewport = Rect.fromLTRB(
          0,
          originalViewport.top.clamp(40, 480),
          10,
          480,
        );
        final originalPixels = await backgroundPixels(
          tester,
          boundaryKey,
          sampledViewport,
        );
        expect(originalPixels.toSet().length, greaterThan(1));
        await tester.pumpWidget(page(sharedBackground: true));
        await tester.pumpAndSettle();
        expect(
          tester.getRect(find.byKey(const Key('form-viewport'))),
          originalViewport,
        );
        expect(
          await backgroundPixels(tester, boundaryKey, sampledViewport),
          originalPixels,
          reason: 'Keyboard-closed design changed',
        );
        await tester.showKeyboard(find.byKey(const Key('field-0')));

        for (final keyboardHeight in [120.0, 280.0, 340.0, 0.0]) {
          tester.view.viewInsets = FakeViewPadding(bottom: keyboardHeight);
          tester.view.padding = FakeViewPadding(
            top: 24,
            bottom: keyboardHeight == 0 ? 20 : 0,
          );
          await tester.pumpAndSettle();
          expect(
            await backgroundPixels(tester, boundaryKey, sampledViewport),
            originalPixels,
            reason: 'Background moved with keyboard height $keyboardHeight',
          );
          final viewport = tester.getRect(
            find.byKey(const Key('form-viewport')),
          );
          expect(viewport.bottom, lessThanOrEqualTo(844 - keyboardHeight));
          if (keyboardHeight == 0) expect(viewport, originalViewport);
        }
        tester.view.viewInsets = const FakeViewPadding(bottom: 300);
        tester.view.padding = const FakeViewPadding(top: 24);
        if (!hasFooter) {
          await tester.pumpWidget(
            page(sharedBackground: true, scaffoldKey: UniqueKey()),
          );
          await tester.pumpAndSettle();
          expect(
            await backgroundPixels(tester, boundaryKey, sampledViewport),
            originalPixels,
            reason: 'A new form opened while the keyboard was already visible',
          );
        }
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byKey(const Key('field-9')));
        await tester.enterText(find.byKey(const Key('field-9')), 'Saved input');
        await tester.ensureVisible(find.text('Submit'));
        await tester.pumpAndSettle();
        expect(find.text('Saved input'), findsOneWidget);
        expect(tester.getBottomRight(find.text('Submit')).dy, lessThan(544));
        ScaffoldMessenger.of(
          tester.element(find.byKey(const Key('form-viewport'))),
        ).showSnackBar(const SnackBar(content: Text('Form feedback')));
        await tester.pumpAndSettle();
        expect(
          tester.getBottomRight(find.byType(SnackBar)).dy,
          lessThanOrEqualTo(544),
        );
        ScaffoldMessenger.of(
          tester.element(find.byKey(const Key('form-viewport'))),
        ).hideCurrentSnackBar();
        tester.view.physicalSize = const Size(640, 360);
        tester.view.viewInsets = const FakeViewPadding(bottom: 120);
        await tester.pumpAndSettle();
        final landscapeViewport = tester.getRect(
          find.byKey(const Key('form-viewport')),
        );
        final landscapeSample = Rect.fromLTRB(
          0,
          landscapeViewport.top.clamp(40, 220),
          10,
          220,
        );
        final landscapePixels = await backgroundPixels(
          tester,
          boundaryKey,
          landscapeSample,
        );
        tester.view.viewInsets = const FakeViewPadding();
        tester.view.padding = const FakeViewPadding(top: 24, bottom: 20);
        await tester.pumpAndSettle();
        expect(
          await backgroundPixels(tester, boundaryKey, landscapeSample),
          landscapePixels,
          reason: 'Artwork shifted after rotating with the keyboard open',
        );
        expect(tester.takeException(), isNull);
      });
    }
  }
}
