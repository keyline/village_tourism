import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:setu/models/listing.dart';
import 'package:setu/models/listing_category.dart';
import 'package:setu/providers/villager_workspace_provider.dart';

import 'helpers/fake_listing_repository.dart';
import 'helpers/tourist_action_helpers.dart';
import 'villager_workspace_test.dart' show openWorkspace;

void main() {
  test('category mapping uses recognized types and missing or unknown types grant no choices', () {
    final category = ListingCategory.fromJson({
      'id': 1,
      'name': 'Music',
      'listing_types': ['event', 'service', 'unknown'],
    });
    expect(category.listingTypes, [ListingType.event, ListingType.service]);
    expect(category.supportsType(ListingType.product), isFalse);
    expect(
      ListingCategory.fromJson({'id': 2, 'name': 'Unconfigured'}).listingTypes,
      isEmpty,
    );
  });

  testWidgets(
    'changing type shows only matching categories and clears the previous selection',
    (tester) async {
      await openWorkspace(tester);
      await tapVisible(tester, find.text('Create listing'));
      await tapVisible(
        tester,
        find.byKey(const ValueKey('listing-category-product')),
      );
      expect(find.text('Handicrafts'), findsWidgets);
      expect(find.text('Music & dance'), findsNothing);
      expect(find.text('Homestays'), findsNothing);
      await tapVisible(tester, find.text('Handicrafts').last);
      await tapVisible(tester, find.byKey(const Key('listing-type')));
      await tapVisible(tester, find.text('Services').last);
      expect(find.text('Handicrafts'), findsNothing);
      await tapVisible(
        tester,
        find.byKey(const ValueKey('listing-category-service')),
      );
      expect(find.text('Music & dance'), findsWidgets);
      expect(find.text('Handicrafts'), findsNothing);
      expect(find.text('Homestays'), findsNothing);
      await tapVisible(tester, find.text('Music & dance').last);
      await tapVisible(tester, find.byKey(const Key('listing-type')));
      await tapVisible(tester, find.text('Events').last);
      expect(find.text('Music & dance'), findsNothing);
      await tapVisible(
        tester,
        find.byKey(const ValueKey('listing-category-event')),
      );
      expect(find.text('Music & dance'), findsWidgets);
      expect(find.text('Homestays'), findsNothing);
      await tapVisible(tester, find.text('Music & dance').last);
      await tapVisible(tester, find.byKey(const Key('listing-type')));
      await tapVisible(tester, find.text('Stays').last);
      await tapVisible(
        tester,
        find.byKey(const ValueKey('listing-category-accommodation')),
      );
      expect(find.text('Homestays'), findsWidgets);
      expect(find.text('Music & dance'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'a type without categories shows an explanation and disables submission',
    (tester) async {
      final repository = FakeListingRepository()
        ..categories = const [
          ListingCategory(
            id: 1,
            name: 'Music',
            listingTypes: [ListingType.service],
          ),
        ];
      await openWorkspace(tester, listings: repository);
      await tapVisible(tester, find.text('Create listing'));
      expect(find.text('No categories available'), findsOneWidget);
      expect(
        find.textContaining('No categories are available for products yet.'),
        findsOneWidget,
      );
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('submit-listing')))
            .onPressed,
        isNull,
      );
      await tapVisible(tester, find.byKey(const Key('listing-type')));
      await tapVisible(tester, find.text('Services').last);
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('submit-listing')))
            .onPressed,
        isNotNull,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'an admin mapping change removes a selected category without a dropdown crash',
    (tester) async {
      final repository = FakeListingRepository();
      await openWorkspace(tester, listings: repository);
      await tapVisible(tester, find.text('Create listing'));
      await tapVisible(
        tester,
        find.byKey(const ValueKey('listing-category-product')),
      );
      await tapVisible(tester, find.text('Handicrafts').last);
      repository.categories = [
        for (final category in repository.categories)
          if (category.name != 'Handicrafts') category,
      ];
      final context = tester.element(find.byKey(const Key('listing-type')));
      await context.read<VillagerWorkspaceProvider>().refresh();
      await tester.pumpAndSettle();
      expect(find.text('Handicrafts'), findsNothing);
      await tapVisible(tester, find.byKey(const Key('submit-listing')));
      expect(
        find.text('Select a category for this listing type.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
