import 'fake_tourist_catalog_repository.dart';
import 'fake_tourist_repository.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setu/app.dart';
import 'package:setu/models/tourism_state.dart';
import 'package:setu/models/village.dart';
import 'package:setu/widgets/app_dropdown_field.dart';

import 'fake_listing_repository.dart';
import 'fake_location_repository.dart';
import 'fake_villager_repository.dart';
import 'fake_villager_content_repository.dart';
import 'tourist_action_helpers.dart';
import 'villager_onboarding_helpers.dart';

const contentState = TourismState(
  id: 'odisha',
  label: 'Odisha',
  databaseId: 21,
  image: 'assets/images/village.jpg',
);
const contentVillages = [
  Village(
    id: '41',
    name: 'Dasmantpur',
    state: contentState,
    district: 'Koraput',
    stateId: 21,
    districtId: 42,
    image: 'assets/images/village.jpg',
    description: '',
  ),
  Village(
    id: '42',
    name: 'Jeypore',
    state: contentState,
    district: 'Koraput',
    stateId: 21,
    districtId: 42,
    image: 'assets/images/village.jpg',
    description: '',
  ),
];

Future<FakeVillagerContentRepository> openContentWorkspace(
  WidgetTester tester, {
  FakeVillagerContentRepository? repository,
  FakeVillagerRepository? villagerRepository,
  String phone = '9000000003',
}) async {
  tester.platformDispatcher.defaultRouteNameTestValue = '/villager/sign-in';
  addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
  final content = repository ?? FakeVillagerContentRepository();
  await tester.pumpWidget(
    TourismApp(
      catalogRepository: FakeTouristCatalogRepository(),
      touristRepository: FakeTouristRepository(),
      contentRepository: content,
      villagerRepository: villagerRepository ?? FakeVillagerRepository(),
      listingRepository: FakeListingRepository(),
      locationRepository: FakeLocationRepository(
        states: [contentState],
        villages: contentVillages,
      ),
    ),
  );
  await tester.pumpAndSettle();
  await signInVillager(tester, phone);
  return content;
}

Future<void> openContentEditor(WidgetTester tester, String module) async {
  await tapVisible(tester, find.text('Create listing'));
  await tapVisible(
    tester,
    find.text(contentSections.firstWhere((item) => item.id == module).label),
  );
}

Future<void> chooseContent(
  WidgetTester tester,
  String name,
  String label,
) async {
  await tapVisible(tester, find.byKey(Key('content-$name')));
  await tapVisible(tester, find.text(label).last);
}

Future<void> chooseContentMulti(
  WidgetTester tester,
  String name,
  List<String> labels,
) async {
  await tapVisible(tester, find.byKey(Key('content-$name')));
  for (final label in labels) {
    await tapVisible(tester, find.widgetWithText(CheckboxListTile, label));
  }
  await tapVisible(tester, find.byKey(const Key('confirm-content-choices')));
}

Future<void> fillContentLocation(
  WidgetTester tester, {
  bool villages = true,
  bool coordinates = true,
}) async {
  final stateField = find.byWidgetPredicate(
    (widget) => widget is AppDropdownField<String> && widget.label == 'State',
  );
  if (stateField.evaluate().isNotEmpty) {
    await tapVisible(tester, stateField);
    await tapVisible(tester, find.text('Odisha').last);
  }
  await tapVisible(
    tester,
    find.byWidgetPredicate(
      (widget) =>
          widget is AppDropdownField<String> && widget.label == 'District',
    ),
  );
  await tapVisible(tester, find.text('Koraput').last);
  if (villages) {
    await chooseContentMulti(tester, 'villages', ['Dasmantpur', 'Jeypore']);
  }
  if (coordinates) await fillListingCoordinates(tester);
}

Future<void> fillListingCoordinates(WidgetTester tester) async {
  final change = find.byKey(const Key('listing-change-location'));
  if (change.evaluate().isNotEmpty) {
    await tapVisible(tester, change);
  }
  await tapVisible(tester, find.byKey(const Key('listing-enter-coordinates')));
  await tester.enterText(
    find.byKey(const Key('listing-latitude')),
    '19.1234567',
  );
  await tester.enterText(
    find.byKey(const Key('listing-longitude')),
    '82.7654321',
  );
  await tapVisible(tester, find.byKey(const Key('confirm-manual-location')));
}

Future<void> fillContentFields(WidgetTester tester, String module) async {
  await enterRequestField(tester, 'content-name', 'Community experience');
  if (['tours', 'attractions'].contains(module)) {
    await enterRequestField(
      tester,
      'content-short_description',
      'A heritage experience',
    );
  }
  if (module != 'accommodations') {
    await enterRequestField(
      tester,
      'content-description',
      'Meet local makers and discover the heritage of our village.',
    );
  }
  await fillContentLocation(
    tester,
    villages: module != 'accommodations',
    coordinates: !['offerings', 'local-businesses'].contains(module),
  );
  if (['tours', 'attractions', 'events'].contains(module)) {
    await chooseContentMulti(tester, 'types', [
      module == 'tours'
          ? 'Craft'
          : module == 'attractions'
          ? 'Natural Heritage'
          : 'Festival',
    ]);
  }
  if (module == 'tours') {
    await chooseContentMulti(tester, 'community_ids', ['Community artisans']);
  }
  if (module == 'events') {
    await enterRequestField(tester, 'content-from_date', '2027-01-01');
    await enterRequestField(tester, 'content-to_date', '2027-01-03');
  }
  if (module == 'accommodations') {
    await chooseContent(tester, 'accommodation_type_id', 'Homestay');
    await chooseContent(tester, 'taluka_id', 'Jeypore');
    await enterRequestField(
      tester,
      'content-contact_numbers',
      '9876543210\n9123456789',
    );
  }
  if (['offerings', 'local-businesses'].contains(module)) {
    await chooseContentMulti(tester, 'offering_type_ids', [
      'Handmade crafts',
      'Community guiding',
    ]);
  }
  if (module == 'offerings') {
    await enterRequestField(
      tester,
      'content-location_text',
      'Village community centre',
    );
  }
  if (module == 'local-businesses') {
    await chooseContentMulti(tester, 'product_category_ids', ['Handloom']);
    await enterRequestField(tester, 'content-contact_person', 'Sita');
    await enterRequestField(tester, 'content-contact_number', '9876543210');
  }
}
