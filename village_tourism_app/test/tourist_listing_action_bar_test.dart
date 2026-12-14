import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:setu/data/tourist_catalog_repository.dart';
import 'package:setu/models/tourist_listing.dart';
import 'package:setu/screens/listing_details/tourist_listing_details_screen.dart';
import 'package:setu/screens/listing_details/widgets/tourist_listing_action_bar.dart';
import 'package:setu/theme/app_theme.dart';
import 'package:setu/widgets/listing_photo_placeholder.dart';

import 'helpers/fake_tourist_catalog_repository.dart';

void main() {
  const channel = MethodChannel('plugins.flutter.io/url_launcher');
  final calls = <MethodCall>[];
  var launchResult = true;
  setUp(() {
    calls.clear();
    launchResult = true;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return launchResult;
        });
  });
  tearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null),
  );

  Future<void> pumpBar(
    WidgetTester tester, {
    List<String> numbers = const ['9876543210'],
    bool canEnquire = true,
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
          body: const SizedBox.expand(),
          bottomNavigationBar: TouristListingActionBar(
            listing: TouristListing(
              id: 1,
              module: 'accommodations',
              name: 'Homestay',
              contactNumbers: numbers,
              canEnquire: canEnquire,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final module in [
    'tours',
    'attractions',
    'events',
    'accommodations',
    'offerings',
    'local-businesses',
  ]) {
    testWidgets(
      '$module actions stay fixed without covering the last content',
      (tester) async {
        final listing = TouristListing(
          id: 1,
          module: module,
          name: 'Listing',
          description: List.filled(100, 'Village experience.').join(' '),
          email: 'host@example.test',
          contactNumbers: const ['9876543210'],
          canEnquire: true,
        );
        await tester.pumpWidget(
          Provider<TouristCatalogRepository>.value(
            value: FakeTouristCatalogRepository(listings: [listing]),
            child: MaterialApp(
              theme: AppTheme.light,
              home: TouristListingDetailsScreen(module: module, id: 1),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final enquire = find.byKey(const Key('enquire-button'));
        final call = find.byKey(const Key('call-button'));
        final initialPosition = tester.getTopLeft(enquire);
        expect(tester.getCenter(enquire).dy, tester.getCenter(call).dy);
        expect(find.text('Enquire'), findsOneWidget);
        expect(find.text('9876543210'), findsNothing);
        await tester.drag(
          find.byType(ListingPhotoPlaceholder),
          const Offset(0, -3000),
        );
        await tester.pumpAndSettle();
        expect(tester.getTopLeft(enquire), initialPosition);
        expect(
          tester.getBottomLeft(find.text('Email')).dy,
          lessThan(tester.getTopLeft(find.byType(TouristListingActionBar)).dy),
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('one phone opens the dialer with the saved number', (
    tester,
  ) async {
    await pumpBar(tester, numbers: ['  +919876543210  ', '+919876543210']);
    await tester.tap(find.byKey(const Key('call-button')));
    await tester.pumpAndSettle();
    expect(calls, hasLength(1));
    expect(calls.single.arguments['url'], 'tel:+919876543210');
    expect(find.text('Choose a number to call'), findsNothing);
  });

  testWidgets('multiple phones allow choosing a number or dismissing', (
    tester,
  ) async {
    await pumpBar(tester, numbers: ['9876543210', '9876543211']);
    await tester.tap(find.byKey(const Key('call-button')));
    await tester.pumpAndSettle();
    expect(find.text('Choose a number to call'), findsOneWidget);
    expect(calls, isEmpty);
    Navigator.of(tester.element(find.text('Choose a number to call'))).pop();
    await tester.pumpAndSettle();
    expect(calls, isEmpty);
    await tester.tap(find.byKey(const Key('call-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('9876543211'));
    await tester.pumpAndSettle();
    expect(calls.single.arguments['url'], 'tel:9876543211');
    expect(find.text('Choose a number to call'), findsNothing);
  });

  testWidgets('unavailable actions remain disabled', (tester) async {
    await pumpBar(tester, numbers: ['', ' '], canEnquire: false);
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('enquire-button')))
          .onPressed,
      isNull,
    );
    expect(
      tester
          .widget<OutlinedButton>(find.byKey(const Key('call-button')))
          .onPressed,
      isNull,
    );
    expect(find.byTooltip('No phone number available'), findsOneWidget);
    expect(calls, isEmpty);
  });

  testWidgets('dialer failure shows the existing friendly error', (
    tester,
  ) async {
    launchResult = false;
    await pumpBar(tester);
    await tester.tap(find.byKey(const Key('call-button')));
    await tester.pumpAndSettle();
    expect(
      find.text('Could not open this link. Please try again.'),
      findsOneWidget,
    );
  });

  testWidgets('narrow screens and large text keep both actions side by side', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await pumpBar(tester, numbers: ['9876543210', '9876543211'], textScale: 2);
    final enquire = tester.getRect(find.byKey(const Key('enquire-button')));
    final call = tester.getRect(find.byKey(const Key('call-button')));
    expect(enquire.right, lessThan(call.left));
    expect(enquire.center.dy, call.center.dy);
    expect(enquire.height, greaterThanOrEqualTo(48));
    await tester.tap(find.byKey(const Key('call-button')));
    await tester.pumpAndSettle();
    expect(find.text('9876543211'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('loading and failed details never show stale actions', (
    tester,
  ) async {
    final response = Completer<TouristListing>();
    final repository = FakeTouristCatalogRepository()
      ..detailLoader = (_, _) => response.future;
    await tester.pumpWidget(
      Provider<TouristCatalogRepository>.value(
        value: repository,
        child: MaterialApp(
          theme: AppTheme.light,
          home: const TouristListingDetailsScreen(module: 'tours', id: 1),
        ),
      ),
    );
    expect(find.byType(TouristListingActionBar), findsNothing);
    response.completeError(Exception('Unavailable'));
    await tester.pumpAndSettle();
    expect(find.byType(TouristListingActionBar), findsNothing);
    expect(find.text('Retry'), findsOneWidget);
  });
}
