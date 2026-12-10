import 'fake_location_repository.dart';
import 'fake_tourist_catalog_repository.dart';
import 'fake_tourist_repository.dart';
import 'fake_villager_content_repository.dart';
import 'fake_listing_repository.dart';
import 'fake_villager_repository.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:setu/app.dart';
import 'package:setu/providers/tourist_session_provider.dart';

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.pumpAndSettle();
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> enterRequestField(
  WidgetTester tester,
  String key,
  String value,
) async {
  final finder = find.byKey(Key(key));
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.enterText(finder, value);
  await tester.pumpAndSettle();
}

Future<void> openSignedInRequest(WidgetTester tester, String listingId) async {
  await tester.pumpWidget(
    TourismApp(
      catalogRepository: FakeTouristCatalogRepository(),
      locationRepository: FakeLocationRepository(),
      touristRepository: FakeTouristRepository(),
      contentRepository: FakeVillagerContentRepository(),
      villagerRepository: FakeVillagerRepository(),
      listingRepository: FakeListingRepository(),
    ),
  );
  await tester.pumpAndSettle();
  final context = tester.element(find.byType(Scaffold).first);
  final session = context.read<TouristSessionProvider>();
  await session.requestCode('traveller@example.com');
  await session.verifyCode('123456');
  GoRouter.of(context).go('/listings/$listingId/request');
  await tester.pumpAndSettle();
}
