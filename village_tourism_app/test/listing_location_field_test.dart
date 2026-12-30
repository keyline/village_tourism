import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setu/models/listing_coordinates.dart';
import 'package:setu/screens/villager_content/listing_map_picker.dart';
import 'package:setu/screens/villager_content/listing_location_field.dart';
import 'package:setu/widgets/app_dropdown_field.dart';

import 'helpers/content_test_helpers.dart';
import 'helpers/tourist_action_helpers.dart';

void main() {
  Future<void> phone(WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
  }

  final map = find.byKey(const Key('listing-location-map'));
  final image = find.descendant(of: map, matching: find.byType(Image));
  FilledButton confirm(WidgetTester tester) => tester.widget<FilledButton>(
    find.byKey(const Key('confirm-listing-location')),
  );

  Future<void> chooseDistrict(WidgetTester tester) async {
    await tapVisible(
      tester,
      find.byWidgetPredicate(
        (widget) =>
            widget is AppDropdownField<String> && widget.label == 'District',
      ),
    );
    await tapVisible(tester, find.text('Koraput').last);
  }

  Future<void> openMap(WidgetTester tester) async {
    final change = find.byKey(const Key('listing-change-location'));
    if (change.evaluate().isNotEmpty) {
      await tapVisible(tester, change);
    }
    await tapVisible(tester, find.byKey(const Key('listing-choose-map')));
  }

  testWidgets(
    'confirmed location uses a compact card and Change retains every location option',
    (tester) async {
      await phone(tester);
      final repository = await openContentWorkspace(tester);
      await openContentEditor(tester, 'tours');
      final expandedHeight = tester
          .getSize(find.byType(ListingLocationField))
          .height;
      await fillContentFields(tester, 'tours');
      await tester.ensureVisible(find.byType(ListingLocationField));
      await tester.pumpAndSettle();
      final compactHeight = tester
          .getSize(find.byType(ListingLocationField))
          .height;
      expect(compactHeight, lessThan(expandedHeight));
      final cardRect = tester.getRect(
        find.byKey(const Key('listing-location-card')),
      );
      final previewRect = tester.getRect(
        find.byKey(const Key('listing-location-preview')),
      );
      expect(previewRect.left - cardRect.left, inInclusiveRange(12, 16));
      expect(cardRect.right - previewRect.right, inInclusiveRange(12, 16));
      expect(
        previewRect.bottom,
        lessThan(tester.getTopLeft(find.text('Location selected')).dy),
      );
      expect(find.text('Location selected'), findsOneWidget);
      expect(find.byKey(const Key('listing-change-location')), findsOneWidget);
      expect(
        find.byKey(const Key('listing-use-current-location')),
        findsNothing,
      );
      expect(find.byKey(const Key('listing-enter-coordinates')), findsNothing);
      final requestCount = repository.mapRequests.length;
      await tapVisible(
        tester,
        find.byKey(const Key('listing-change-location')),
      );
      expect(
        find.byKey(const Key('listing-use-current-location')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('listing-choose-map')), findsOneWidget);
      expect(
        find.byKey(const Key('listing-enter-coordinates')),
        findsOneWidget,
      );
      await tapVisible(
        tester,
        find.byKey(const Key('listing-collapse-location')),
      );
      expect(
        tester.getSize(find.byType(ListingLocationField)).height,
        compactHeight,
      );
      expect(repository.mapRequests.length, requestCount);
      tester.view.physicalSize = const Size(320, 568);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('listing-change-location')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'changing selected coordinates compacts the card again and saves the new point',
    (tester) async {
      await phone(tester);
      final repository = await openContentWorkspace(tester);
      await openContentEditor(tester, 'events');
      await fillContentFields(tester, 'events');
      await tapVisible(
        tester,
        find.byKey(const Key('listing-change-location')),
      );
      await tapVisible(
        tester,
        find.byKey(const Key('listing-enter-coordinates')),
      );
      await tester.enterText(find.byKey(const Key('listing-latitude')), '0');
      await tester.enterText(
        find.byKey(const Key('listing-longitude')),
        '82.9',
      );
      await tapVisible(
        tester,
        find.byKey(const Key('confirm-manual-location')),
      );
      expect(find.byKey(const Key('listing-change-location')), findsOneWidget);
      expect(find.byKey(const Key('listing-enter-coordinates')), findsNothing);
      await tapVisible(tester, find.byKey(const Key('submit-content')));
      expect(repository.submissions.single['latitude'], 0);
      expect(repository.submissions.single['longitude'], 82.9);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('compact location remains editable when its preview fails', (
    tester,
  ) async {
    await phone(tester);
    final repository = await openContentWorkspace(tester);
    repository.mapUnavailable = true;
    await openContentEditor(tester, 'attractions');
    await fillContentFields(tester, 'attractions');
    expect(find.text('Location selected'), findsOneWidget);
    expect(find.byKey(const Key('listing-change-location')), findsOneWidget);
    await tapVisible(tester, find.byKey(const Key('listing-change-location')));
    await tapVisible(
      tester,
      find.byKey(const Key('listing-enter-coordinates')),
    );
    await tapVisible(tester, find.text('Cancel').last);
    await tapVisible(
      tester,
      find.byKey(const Key('listing-collapse-location')),
    );
    await tapVisible(tester, find.byKey(const Key('submit-content')));
    expect(repository.submissions.single['latitude'], 19.1234567);
    expect(repository.submissions.single['longitude'], 82.7654321);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'backend map works without a build key and an area overview is not a selected location',
    (tester) async {
      await phone(tester);
      final repository = await openContentWorkspace(tester);
      repository.mapArea = const ListingMapCenter(
        point: ListingCoordinates(20.5, 84.5),
        zoom: 7,
        message: 'Showing an overview of Odisha. Choose the exact place.',
      );
      await openContentEditor(tester, 'attractions');
      await chooseDistrict(tester);
      await openMap(tester);
      expect(image, findsOneWidget);
      expect(repository.mapRequests.last.zoom, 7);
      expect(
        tester.getSize(find.byType(ListingMapPicker)).height,
        inInclusiveRange(844 * .8, 844 * .9),
      );
      expect(
        find.text('Showing an overview of Odisha. Choose the exact place.'),
        findsOneWidget,
      );
      expect(confirm(tester).onPressed, isNull);
      for (final size in [const Size(320, 568), const Size(844, 390)]) {
        tester.view.physicalSize = size;
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
      await tester.tap(find.byTooltip('Close map'));
      await tester.pumpAndSettle();
      expect(find.byType(ListingMapPicker), findsNothing);
      expect(find.text('Location selected'), findsNothing);
    },
  );

  testWidgets(
    'tapping the backend map saves the exact pin only after confirmation',
    (tester) async {
      await phone(tester);
      final repository = await openContentWorkspace(tester);
      await openContentEditor(tester, 'attractions');
      await fillContentFields(tester, 'attractions');
      await openMap(tester);
      final original = repository.mapRequests.last;
      final size = tester.getSize(map);
      final scale = math.min(size.width / 360, size.height / original.height);
      final expected = original.point.offsetPixels(
        40 / scale,
        -30 / scale,
        original.zoom,
      );
      await tester.tapAt(tester.getCenter(map) + const Offset(40, -30));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      expect(confirm(tester).onPressed, isNotNull);
      await tapVisible(
        tester,
        find.byKey(const Key('confirm-listing-location')),
      );
      expect(find.byType(ListingMapPicker), findsNothing);
      expect(find.byKey(const Key('listing-change-location')), findsOneWidget);
      expect(find.byKey(const Key('listing-choose-map')), findsNothing);
      await tapVisible(tester, find.byKey(const Key('submit-content')));
      expect(
        repository.submissions.single['latitude'],
        closeTo(expected.latitude, 1e-7),
      );
      expect(
        repository.submissions.single['longitude'],
        closeTo(expected.longitude, 1e-7),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'dragging keeps the map visible and refreshes only after release, while cancel preserves the original pin',
    (tester) async {
      await phone(tester);
      final repository = await openContentWorkspace(tester);
      await openContentEditor(tester, 'attractions');
      await fillContentFields(tester, 'attractions');
      await openMap(tester);
      final oldImage = tester.widget<Image>(image).image as MemoryImage;
      final requests = repository.mapRequests.length;
      final centerRequests = repository.mapCenterRequests;
      final pending = Completer<Uint8List>();
      repository.mapImageLoader = () => pending.future;
      final gesture = await tester.startGesture(tester.getCenter(map));
      await gesture.moveBy(const Offset(-45, -20));
      await tester.pump();
      await gesture.moveBy(const Offset(-45, -20));
      await tester.pump();
      expect(repository.mapRequests.length, requests);
      expect(image, findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(confirm(tester).onPressed, isNull);
      await gesture.up();
      await tester.pump();
      expect(repository.mapRequests.length, requests + 1);
      expect(repository.mapCenterRequests, centerRequests);
      expect(image, findsOneWidget);
      expect(
        (tester.widget<Image>(image).image as MemoryImage).bytes,
        same(oldImage.bytes),
      );
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(confirm(tester).onPressed, isNull);
      pending.complete(oldImage.bytes);
      await tester.pumpAndSettle();
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(confirm(tester).onPressed, isNotNull);
      expect(repository.mapRequests.last.point.latitude, isNot(19.1234567));
      await tester.tap(find.byTooltip('Close map'));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.byKey(const Key('submit-content')));
      expect(repository.submissions.single['latitude'], 19.1234567);
      expect(repository.submissions.single['longitude'], 82.7654321);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'map center failure stays in the modal and retries only when requested',
    (tester) async {
      await phone(tester);
      final repository = await openContentWorkspace(tester);
      await openContentEditor(tester, 'attractions');
      await chooseDistrict(tester);
      repository.mapCenterLoader = () async =>
          throw StateError('Selected area unavailable');
      await openMap(tester);
      expect(find.text('Try map again'), findsOneWidget);
      expect(confirm(tester).onPressed, isNull);
      final count = repository.mapCenterRequests;
      await tester.pump(const Duration(seconds: 2));
      expect(repository.mapCenterRequests, count);
      repository.mapCenterLoader = null;
      await tapVisible(tester, find.text('Try map again'));
      expect(image, findsOneWidget);
      expect(confirm(tester).onPressed, isNull);
      await tester.tap(find.byTooltip('Close map'));
      await tester.pumpAndSettle();
      expect(find.text('Location selected'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'failed image refresh keeps the previous map and cannot confirm an unseen point',
    (tester) async {
      await phone(tester);
      final repository = await openContentWorkspace(tester);
      await openContentEditor(tester, 'events');
      await fillContentFields(tester, 'events');
      await openMap(tester);
      final original = repository.mapRequests.last;
      repository.mapUnavailable = true;
      await tester.drag(map, const Offset(80, 0));
      await tester.pumpAndSettle();
      expect(image, findsOneWidget);
      expect(find.text('Try map again'), findsOneWidget);
      expect(confirm(tester).onPressed, isNull);
      repository.mapUnavailable = false;
      await tapVisible(tester, find.text('Try map again'));
      expect(confirm(tester).onPressed, isNotNull);
      expect(
        repository.mapRequests.last.point.latitude,
        original.point.latitude,
      );
      expect(
        repository.mapRequests.last.point.longitude,
        original.point.longitude,
      );
      await tapVisible(
        tester,
        find.byKey(const Key('confirm-listing-location')),
      );
      await tapVisible(tester, find.byKey(const Key('submit-content')));
      expect(repository.submissions.single['latitude'], 19.1234567);
      expect(repository.submissions.single['longitude'], 82.7654321);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'double tap and pinch zoom use backend images without selecting an area overview',
    (tester) async {
      await phone(tester);
      final repository = await openContentWorkspace(tester);
      await openContentEditor(tester, 'attractions');
      await chooseDistrict(tester);
      await openMap(tester);
      final zoom = repository.mapRequests.last.zoom;
      await tester.tapAt(tester.getCenter(map));
      await tester.pump(const Duration(milliseconds: 80));
      await tester.tapAt(tester.getCenter(map));
      await tester.pumpAndSettle();
      expect(repository.mapRequests.last.zoom, zoom + 1);
      expect(confirm(tester).onPressed, isNull);
      final center = tester.getCenter(map);
      final first = await tester.startGesture(
        center - const Offset(40, 0),
        pointer: 1,
      );
      final second = await tester.startGesture(
        center + const Offset(40, 0),
        pointer: 2,
      );
      await first.moveTo(center - const Offset(80, 0));
      await second.moveTo(center + const Offset(80, 0));
      await tester.pump();
      await first.up();
      await second.up();
      await tester.pumpAndSettle();
      expect(repository.mapRequests.last.zoom, zoom + 2);
      expect(confirm(tester).onPressed, isNull);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('closing during a map image request ignores the late response', (
    tester,
  ) async {
    await phone(tester);
    final repository = await openContentWorkspace(tester);
    await openContentEditor(tester, 'events');
    await chooseDistrict(tester);
    final pending = Completer<Uint8List>();
    repository.mapImageLoader = () => pending.future;
    await tester.ensureVisible(find.byKey(const Key('listing-choose-map')));
    await tester.tap(find.byKey(const Key('listing-choose-map')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.byTooltip('Close map'));
    await tester.pumpAndSettle();
    pending.complete(Uint8List(0));
    await tester.pumpAndSettle();
    expect(find.byType(ListingMapPicker), findsNothing);
    expect(find.text('Location selected'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'invalid map image offers retry instead of exposing an image error',
    (tester) async {
      await phone(tester);
      final repository = await openContentWorkspace(tester);
      await openContentEditor(tester, 'events');
      await fillContentFields(tester, 'events');
      repository.mapImageLoader = () async => Uint8List.fromList([1, 2, 3]);
      await openMap(tester);
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Try map again'), findsOneWidget);
      expect(confirm(tester).onPressed, isNull);
      expect(tester.takeException(), isNull);
      repository.mapImageLoader = null;
      await tapVisible(tester, find.text('Try map again'));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 150)),
      );
      await tester.pumpAndSettle();
      expect(confirm(tester).onPressed, isNotNull);
    },
  );

  testWidgets(
    'closing while the initial area is pending ignores the late result',
    (tester) async {
      await phone(tester);
      final repository = await openContentWorkspace(tester);
      await openContentEditor(tester, 'events');
      await tapVisible(
        tester,
        find.byWidgetPredicate(
          (widget) =>
              widget is AppDropdownField<String> && widget.label == 'District',
        ),
      );
      await tapVisible(tester, find.text('Koraput').last);
      final pending = Completer<ListingMapCenter>();
      repository.mapCenterLoader = () => pending.future;
      await tester.ensureVisible(find.byKey(const Key('listing-choose-map')));
      await tester.tap(find.byKey(const Key('listing-choose-map')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.byTooltip('Close map'));
      await tester.pumpAndSettle();
      pending.complete(repository.mapArea);
      await tester.pumpAndSettle();
      expect(find.byType(ListingMapPicker), findsNothing);
      expect(find.text('Location selected'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'invalid manual coordinates keep the dialog open and preserve the draft',
    (tester) async {
      await phone(tester);
      await openContentWorkspace(tester);
      await openContentEditor(tester, 'events');
      await tapVisible(
        tester,
        find.byKey(const Key('listing-enter-coordinates')),
      );
      await tester.enterText(find.byKey(const Key('listing-latitude')), '91');
      await tester.enterText(find.byKey(const Key('listing-longitude')), '181');
      await tapVisible(
        tester,
        find.byKey(const Key('confirm-manual-location')),
      );
      expect(find.text('Enter a latitude from −90 to 90.'), findsOneWidget);
      expect(find.text('Enter a longitude from −180 to 180.'), findsOneWidget);
      await tapVisible(tester, find.text('Cancel').last);
      expect(find.text('Location selected'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
