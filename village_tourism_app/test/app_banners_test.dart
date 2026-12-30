import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:setu/data/tourist_catalog_repository.dart';
import 'package:setu/models/tourism_state.dart';
import 'package:setu/models/app_banner.dart';
import 'package:setu/models/village.dart';
import 'package:setu/providers/tourist_catalog_provider.dart';
import 'package:setu/widgets/app_image.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/catalog_test_helpers.dart';
import 'helpers/content_test_helpers.dart' show contentState, contentVillages;
import 'helpers/fake_location_repository.dart';
import 'helpers/fake_tourist_catalog_repository.dart';
import 'tourist_catalog_provider_test.dart' show catalogProvider;

Map<String, dynamic> publishedBanner() => {
  'id': 7,
  'version': 3,
  'eyebrow': 'LOCAL STORIES',
  'title': 'An admin headline',
  'tagline': 'An admin tagline',
  'button_text': 'Explore events',
  'destination': 'events',
  'image_url': '/village_tourism/api/v1/app-settings/banners/7/image?v=3',
};

const bannerJharkhand = TourismState(
  id: 'jharkhand',
  label: 'Jharkhand',
  databaseId: 20,
  image: '',
);

const jharkhandBanner = AppBanner(
  id: 30,
  version: 1,
  title: 'Jharkhand village trails',
  buttonText: 'Discover tours',
  destination: 'tours',
  imageUrl: 'assets/images/village.jpg',
);

void main() {
  testWidgets(
    'carousel rotates every five seconds and loops without fetching again',
    (tester) async {
      final repository = FakeTouristCatalogRepository();
      await pumpCatalog(tester, repository);
      final requests = repository.calls.length;
      expect(find.bySemanticsLabel('Banner 1 of 2'), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
      expect(find.bySemanticsLabel('Banner 1 of 2'), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Banner 2 of 2'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Banner 1 of 2'), findsOneWidget);
      expect(repository.calls.length, requests);
      expect(repository.bannerCalls, 1);
    },
  );

  testWidgets('manual navigation keeps rotating without a pause button', (
    tester,
  ) async {
    await pumpCatalog(tester, FakeTouristCatalogRepository());
    expect(find.byIcon(Icons.pause_rounded), findsNothing);
    expect(find.byTooltip('Resume banner rotation'), findsNothing);
    await tester.tap(find.byTooltip('Next banner'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Banner 2 of 2'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Banner 1 of 2'), findsOneWidget);
  });

  testWidgets('touching pauses rotation and swiping starts a fresh interval', (
    tester,
  ) async {
    await pumpCatalog(tester, FakeTouristCatalogRepository());
    final banner = find.byKey(const Key('explore-banners'));
    final gesture = await tester.startGesture(tester.getCenter(banner));
    await tester.pump(const Duration(seconds: 10));
    expect(find.bySemanticsLabel('Banner 1 of 2'), findsOneWidget);
    await gesture.cancel();
    await tester.drag(banner, const Offset(-600, 0));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Banner 2 of 2'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    expect(find.bySemanticsLabel('Banner 2 of 2'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Banner 1 of 2'), findsOneWidget);
  });

  testWidgets('rotation stops while the app is in the background', (
    tester,
  ) async {
    await pumpCatalog(tester, FakeTouristCatalogRepository());
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    addTearDown(
      () => tester.binding.handleAppLifecycleStateChanged(
        AppLifecycleState.resumed,
      ),
    );
    await tester.pump(const Duration(seconds: 15));
    expect(find.bySemanticsLabel('Banner 1 of 2'), findsOneWidget);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Banner 2 of 2'), findsOneWidget);
  });

  testWidgets('rotation stops on another screen and resumes when returning', (
    tester,
  ) async {
    await pumpCatalog(tester, FakeTouristCatalogRepository());
    final controller = tester
        .widget<PageView>(find.byKey(const Key('explore-banners')))
        .controller!;
    await tester.tap(find.byKey(const Key('explore-banner-0')));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 15));
    expect(controller.page, 0);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Banner 2 of 2'), findsOneWidget);
  });

  testWidgets('inactive tabs do not rotate their retained banner', (
    tester,
  ) async {
    await pumpCatalog(tester, FakeTouristCatalogRepository());
    final controller = tester
        .widget<PageView>(find.byKey(const Key('explore-banners')))
        .controller!;
    await tester.tap(find.text('Profile').last);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 15));
    expect(controller.page, 0);
    await tester.tap(find.text('Home').last);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Banner 2 of 2'), findsOneWidget);
  });

  for (final features in [
    const FakeAccessibilityFeatures(disableAnimations: true),
    const FakeAccessibilityFeatures(accessibleNavigation: true),
  ]) {
    testWidgets(
      'automatic rotation respects accessibility preference $features',
      (tester) async {
        tester.platformDispatcher.accessibilityFeaturesTestValue = features;
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );
        await pumpCatalog(tester, FakeTouristCatalogRepository());
        await tester.pump(const Duration(seconds: 20));
        expect(find.bySemanticsLabel('Banner 1 of 2'), findsOneWidget);
        expect(find.byTooltip('Pause banner rotation'), findsNothing);
        await tester.tap(find.byTooltip('Next banner'));
        await tester.pumpAndSettle();
        expect(find.bySemanticsLabel('Banner 2 of 2'), findsOneWidget);
      },
    );
  }

  testWidgets(
    'admin changes safely replace an actively rotating carousel with one banner',
    (tester) async {
      final repository = FakeTouristCatalogRepository();
      await pumpCatalog(tester, repository);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Banner 2 of 2'), findsOneWidget);
      final catalog = tester
          .element(find.byKey(const Key('explore-banners')))
          .read<TouristCatalogProvider>();
      repository.banners = [bannerFixtures.first];
      await catalog.refreshDiscovery();
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 15));
      expect(find.bySemanticsLabel('Banner 1 of 1'), findsOneWidget);
      expect(find.byTooltip('Next banner'), findsNothing);
      expect(find.byTooltip('Pause banner rotation'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 15));
      expect(tester.takeException(), isNull);
    },
  );

  test('public banners preserve server order and resolve images on the API host', () async {
    final client = Dio(
      BaseOptions(baseUrl: 'http://10.0.2.2/village_tourism/api/v1/'),
    );
    final repository = TouristCatalogRepository(client: client);
    addTearDown(repository.close);
    Map<String, dynamic> body = {
      'data': [
        publishedBanner(),
        {...publishedBanner(), 'id': 2},
      ],
    };
    client.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          expect(request.path, 'app-settings/banners');
          expect(request.headers.containsKey('Authorization'), isFalse);
          expect(request.queryParameters, isEmpty);
          handler.resolve(
            Response(requestOptions: request, statusCode: 200, data: body),
          );
        },
      ),
    );
    final banners = await repository.fetchBanners();
    expect(banners.map((banner) => banner.id), [7, 2]);
    expect(
      banners.first.imageUrl,
      'http://10.0.2.2/village_tourism/api/v1/app-settings/banners/7/image?v=3',
    );
    expect(banners.first.title, 'An admin headline');
    body = {'data': []};
    expect(await repository.fetchBanners(), isEmpty);
    body = {'unexpected': []};
    await expectLater(repository.fetchBanners(), throwsFormatException);
  });

  test('invalid destinations, missing content and external image URLs are rejected', () {
    final base = Uri.parse('https://example.test/api/v1/');
    for (final change in [
      {'destination': 'https://evil.test'},
      {'destination': 'users'},
      {'image_url': 'https://evil.test/image'},
      {'image_url': '//evil.test/image'},
      {'image_url': 'javascript:alert(1)'},
      {'image_url': ''},
      {'title': ''},
      {'version': 0},
      {'id': -1},
    ]) {
      expect(
        () => AppBanner.fromJson({...publishedBanner(), ...change}, base),
        throwsFormatException,
      );
    }
  });

  test('banner requests include the selected database state and keep server ordering', () async {
    final client = Dio(BaseOptions(baseUrl: 'https://example.test/api/v1/'));
    final repository = TouristCatalogRepository(client: client);
    addTearDown(repository.close);
    client.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          expect(request.queryParameters, {'state_id': 21});
          handler.resolve(
            Response(
              requestOptions: request,
              statusCode: 200,
              data: {
                'data': [
                  publishedBanner(),
                  {...publishedBanner(), 'id': 2},
                ],
              },
            ),
          );
        },
      ),
    );
    expect(
      (await repository.fetchBanners(stateId: 21)).map((banner) => banner.id),
      [7, 2],
    );
  });

  for (final failOldRequest in [false, true]) {
    test(
      'switching state ignores an older banner ${failOldRequest ? 'failure' : 'response'}',
      () async {
        final repository = FakeTouristCatalogRepository();
        final provider = TouristCatalogProvider(
          repository,
          FakeLocationRepository(
            states: [contentState, bannerJharkhand],
            villages: [],
          ),
        );
        addTearDown(provider.dispose);
        await provider.start();
        await provider.loadBanners();
        final old = Completer<List<AppBanner>>();
        final current = Completer<List<AppBanner>>();
        repository.bannerLoader = () =>
            repository.bannerStateIds.last == 21 ? old.future : current.future;
        final odisha = provider.selectState('odisha');
        expect(provider.banners, isEmpty);
        final jharkhand = provider.selectState('jharkhand');
        expect(repository.bannerStateIds, [null, 21, 20]);
        if (failOldRequest) {
          old.completeError(Exception('Old request failed'));
        } else {
          old.complete(bannerFixtures);
        }
        await odisha;
        expect(provider.banners, isEmpty);
        expect(provider.bannersError, isNull);
        expect(provider.isLoadingBanners, isTrue);
        current.complete([jharkhandBanner]);
        await jharkhand;
        expect(provider.banners.single.id, 30);
        expect(provider.isLoadingBanners, isFalse);
      },
    );
  }

  test(
    'banners load before villages finish while listings wait for saved filters',
    () async {
      SharedPreferences.setMockInitialValues({
        TouristCatalogProvider.locationPreferenceKey:
            '{"state":"odisha","district":"42","village":"41"}',
      });
      final preferences = await SharedPreferences.getInstance();
      final repository = FakeTouristCatalogRepository();
      final villages = Completer<List<Village>>();
      final locations = FakeLocationRepository(
        states: [contentState],
        villages: contentVillages,
      )..villagesLoader = (_) => villages.future;
      final provider = TouristCatalogProvider(
        repository,
        locations,
        preferences: preferences,
      );
      addTearDown(provider.dispose);
      final starting = provider.start();
      await provider.loadBanners();
      await Future<void>.delayed(Duration.zero);
      expect(provider.isRestoringLocation, isTrue);
      expect(repository.bannerStateIds, [21]);
      expect(provider.banners, isNotEmpty);
      expect(repository.calls, isEmpty);
      villages.complete(contentVillages);
      await starting;
      expect(provider.isRestoringLocation, isFalse);
      expect(repository.bannerCalls, 1);
      expect(repository.calls, isNotEmpty);
      expect(
        repository.calls.every(
          (call) =>
              call['state_id'] == 21 &&
              call['district_id'] == '42' &&
              call['village_id'] == '41',
        ),
        isTrue,
      );
    },
  );

  test('restored location scopes the first banner request', () async {
    SharedPreferences.setMockInitialValues({
      TouristCatalogProvider.locationPreferenceKey: '{"state":"jharkhand"}',
    });
    final preferences = await SharedPreferences.getInstance();
    final repository = FakeTouristCatalogRepository();
    final locations = FakeLocationRepository(
      states: [contentState, bannerJharkhand],
      villages: [],
    );
    final states = Completer<List<TourismState>>();
    locations.statesLoader = () => states.future;
    final provider = TouristCatalogProvider(
      repository,
      locations,
      preferences: preferences,
    );
    addTearDown(provider.dispose);
    final starting = provider.start();
    await provider.loadBanners();
    expect(repository.bannerCalls, 0);
    states.complete([contentState, bannerJharkhand]);
    await starting;
    expect(repository.bannerStateIds, [20]);
  });

  test('a failed state switch clears old banners and can be retried for the new state', () async {
    final repository = FakeTouristCatalogRepository();
    final provider = TouristCatalogProvider(
      repository,
      FakeLocationRepository(
        states: [contentState, bannerJharkhand],
        villages: [],
      ),
    );
    addTearDown(provider.dispose);
    await provider.start();
    await provider.selectState('odisha');
    await provider.loadBanners();
    expect(provider.banners, hasLength(2));
    repository.bannerLoader = () async => throw Exception('Offline');
    await provider.selectState('jharkhand');
    expect(provider.banners, isEmpty);
    expect(provider.bannersError, isNotNull);
    repository.bannerLoader = null;
    repository.banners = [jharkhandBanner];
    await provider.loadBanners(force: true);
    expect(provider.banners.single.id, 30);
    expect(repository.bannerStateIds, [21, 20, 20]);
    repository.banners = [bannerFixtures.first];
    await provider.selectState('');
    expect(repository.bannerStateIds.last, isNull);
    expect(provider.banners.single.id, 1);
  });

  testWidgets(
    'state switching resets the rotating carousel and keeps banner actions in the selected state',
    (tester) async {
      final repository = FakeTouristCatalogRepository();
      repository.bannerLoader = () async => repository.bannerStateIds.last == 20
          ? [jharkhandBanner]
          : bannerFixtures;
      await pumpCatalog(
        tester,
        repository,
        locationRepository: FakeLocationRepository(
          states: [contentState, bannerJharkhand],
          villages: contentVillages,
        ),
      );
      final provider = tester
          .element(find.byKey(const Key('explore-banners')))
          .read<TouristCatalogProvider>();
      await provider.selectState('odisha');
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Next banner'));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Banner 2 of 2'), findsOneWidget);
      await provider.selectState('jharkhand');
      await tester.pumpAndSettle();
      expect(find.text('Jharkhand village trails'), findsOneWidget);
      expect(find.bySemanticsLabel('Banner 1 of 1'), findsOneWidget);
      expect(find.byTooltip('Next banner'), findsNothing);
      await tester.pump(const Duration(seconds: 10));
      expect(find.bySemanticsLabel('Banner 1 of 1'), findsOneWidget);
      final action = find.descendant(
        of: find.byKey(const Key('explore-banner-0')),
        matching: find.text('Discover tours'),
      );
      await tester.ensureVisible(action);
      await tester.pumpAndSettle();
      await tester.tap(action);
      await tester.pumpAndSettle();
      expect(provider.module, 'tours');
      expect(provider.filters['state_id'], 20);
      expect(tester.takeException(), isNull);
    },
  );

  test('banners load once per state and manual refresh replaces changed or hidden content', () async {
    final repository = FakeTouristCatalogRepository();
    final provider = catalogProvider(repository);
    addTearDown(provider.dispose);
    await provider.start();
    await provider.loadBanners();
    await provider.loadBanners();
    await provider.setQuery('craft');
    await provider.setModule('tours');
    await provider.selectState('odisha');
    expect(repository.bannerCalls, 2);
    repository.banners = [bannerFixtures.last];
    await provider.refreshDiscovery();
    expect(provider.banners.single.id, 2);
    repository.banners = [];
    await provider.refreshDiscovery();
    expect(provider.banners, isEmpty);
    expect(repository.bannerCalls, 4);
  });

  test('concurrent banner requests are coalesced and completion after disposal is safe', () async {
    final repository = FakeTouristCatalogRepository();
    final pending = Completer<List<AppBanner>>();
    repository.bannerLoader = () => pending.future;
    final provider = catalogProvider(repository);
    final first = provider.loadBanners();
    final second = provider.loadBanners(force: true);
    expect(provider.isLoadingBanners, isTrue);
    expect(repository.bannerCalls, 1);
    provider.dispose();
    pending.complete(bannerFixtures);
    await Future.wait([first, second]);
    expect(provider.banners, isEmpty);
  });

  test(
    'banner errors support retry and do not clear previously displayed content',
    () async {
      final repository = FakeTouristCatalogRepository();
      repository.bannerLoader = () async => throw Exception('Offline');
      final provider = catalogProvider(repository);
      addTearDown(provider.dispose);
      await provider.loadBanners();
      expect(provider.bannersError, isNotNull);
      expect(provider.isLoadingBanners, isFalse);
      repository.bannerLoader = null;
      await provider.loadBanners(force: true);
      expect(provider.banners, hasLength(2));
      expect(provider.bannersError, isNull);
      repository.bannerLoader = () async => throw Exception('Offline');
      await provider.loadBanners(force: true);
      expect(provider.banners, hasLength(2));
      expect(provider.error, isNull);
    },
  );

  testWidgets(
    'published text and photo replace the defaults and all hidden removes the carousel',
    (tester) async {
      final repository = FakeTouristCatalogRepository();
      repository.banners = [
        const AppBanner(
          id: 9,
          version: 2,
          title: 'Updated by the admin',
          tagline: 'Discover village stories',
          buttonText: 'View events',
          destination: 'events',
          imageUrl: 'assets/images/craft.jpg',
        ),
      ];
      await pumpCatalog(tester, repository);
      expect(find.text('Updated by the admin'), findsOneWidget);
      expect(find.text('Small villages.\nBig discoveries.'), findsNothing);
      expect(find.byTooltip('Next banner'), findsNothing);
      expect(
        tester
            .widget<AppImage>(
              find.descendant(
                of: find.byKey(const Key('explore-banners')),
                matching: find.byType(AppImage),
              ),
            )
            .asset,
        'assets/images/craft.jpg',
      );
      final provider = tester
          .element(find.byKey(const Key('explore-banners')))
          .read<TouristCatalogProvider>();
      repository.banners = [];
      await provider.refreshDiscovery();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('explore-banners')), findsNothing);
      expect(find.text('Nearby attractions'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'unavailable banner service can be retried without blocking listings',
    (tester) async {
      final repository = FakeTouristCatalogRepository();
      repository.bannerLoader = () async => throw Exception('Offline');
      await pumpCatalog(tester, repository);
      expect(find.text('Retry banners'), findsOneWidget);
      await revealCatalogTabs(tester);
      expect(catalogTabLabel('Experiences'), findsOneWidget);
      tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position
          .jumpTo(0);
      await tester.pumpAndSettle();
      repository.bannerLoader = null;
      await tester.tap(find.text('Retry banners'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('explore-banners')), findsOneWidget);
      expect(find.text('Retry banners'), findsNothing);
      expect(repository.bannerCalls, 2);
    },
  );
}
