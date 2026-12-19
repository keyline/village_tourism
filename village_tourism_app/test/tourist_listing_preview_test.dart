import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setu/models/tourist_listing.dart';
import 'package:setu/screens/listing_details/tourist_listing_details_screen.dart';
import 'package:setu/theme/app_theme.dart';
import 'package:setu/theme/heritage_theme.dart';
import 'package:setu/screens/listing_details/widgets/listing_details_content.dart';
import 'package:setu/widgets/app_image.dart';
import 'package:setu/widgets/tourist_listing_card.dart';
import 'package:setu/widgets/tourist_listing_preview_sheet.dart';

import 'helpers/catalog_test_helpers.dart';
import 'helpers/fake_tourist_catalog_repository.dart';
import 'helpers/artwork_helpers.dart';

void main() {
  for (final region in [HeritageRegion.odisha, HeritageRegion.jharkhand]) {
    testWidgets(
      '$region previews and galleries use the listing category for missing photos',
      (tester) async {
        for (final module in touristListingModules.keys) {
          for (final brokenPhotos in [false, true]) {
            final listing = TouristListing(
              id: 1,
              module: module,
              name: 'Village event',
              photos: brokenPhotos
                  ? const [
                      TouristListingPhoto(
                        url: 'assets/images/missing-one.png',
                        thumbnailUrl: 'assets/images/missing-one.png',
                      ),
                      TouristListingPhoto(
                        url: 'assets/images/missing-two.png',
                        thumbnailUrl: 'assets/images/missing-two.png',
                      ),
                    ]
                  : const [],
            );
            Future<void> show(Widget child) async {
              await tester.pumpWidget(
                MaterialApp(
                  theme: AppTheme.lightFor(region.primaryColor),
                  home: HeritageIdentity(
                    region: region,
                    child: Scaffold(body: child),
                  ),
                ),
              );
              if (brokenPhotos) {
                await tester.runAsync(() async {
                  for (final photo in listing.photos) {
                    await precacheImage(
                      AssetImage(photo.url),
                      tester.element(find.byType(Scaffold)),
                      onError: (_, _) {},
                    );
                  }
                });
              }
              await tester.pumpAndSettle();
            }

            final icon = artworkAsset('assets/images/xd-jharkhand-$module.svg');
            await show(
              TouristListingPreviewSheet(
                listing: listing,
                onViewDetails: () {},
              ),
            );
            expect(icon, findsOneWidget);
            expect(find.byIcon(Icons.landscape_outlined), findsNothing);
            await show(
              ListingDetailsContent(
                listing: listing,
                onRefresh: () async {},
                ownerStatus: const SizedBox.shrink(),
              ),
            );
            expect(icon, brokenPhotos ? findsNWidgets(3) : findsOneWidget);
            if (brokenPhotos) {
              expect(find.text('1 / 2'), findsOneWidget);
              await tester.tap(find.byTooltip('Show photo 2'));
              await tester.pumpAndSettle();
              expect(find.text('2 / 2'), findsOneWidget);
              expect(icon, findsNWidgets(3));
            } else {
              expect(find.text('No photos available'), findsOneWidget);
            }
            expect(find.byIcon(Icons.landscape_outlined), findsNothing);
            expect(tester.takeException(), isNull);
          }
        }
      },
    );
  }

  for (final listing in catalogFixtures) {
    testWidgets(
      '${listing.module} opens Quick View, closes without navigation, then fetches full details',
      (tester) async {
        var detailReads = 0;
        final repository = FakeTouristCatalogRepository(listings: [listing]);
        repository.detailLoader = (module, id) async {
          detailReads++;
          expect(module, listing.module);
          expect(id, listing.id);
          return listing;
        };
        await pumpCatalog(tester, repository);
        await chooseCatalogModule(tester, listing.moduleLabel);
        await tester.scrollUntilVisible(
          find.byType(TouristListingCard),
          160,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        final originalTop = tester
            .getTopLeft(find.byType(TouristListingCard))
            .dy;
        await tester.tap(find.byType(TouristListingCard));
        await tester.pumpAndSettle();
        final sheet = find.byType(TouristListingPreviewSheet);
        expect(sheet, findsOneWidget);
        expect(
          find.descendant(of: sheet, matching: find.byTooltip('Open in Maps')),
          findsOneWidget,
        );
        expect(detailReads, 0);
        expect(find.byType(TouristListingDetailsScreen), findsNothing);
        expect(
          find.descendant(of: sheet, matching: find.text(listing.name)),
          findsOneWidget,
        );
        expect(find.textContaining('Hosted by'), findsNothing);
        expect(find.textContaining('\u20b9'), findsNothing);
        expect(find.text('No photos available'), findsOneWidget);
        if (listing.module == 'events') {
          expect(find.text(listing.details['When']!), findsOneWidget);
        }
        await tester.tap(find.byTooltip('Close preview'));
        await tester.pumpAndSettle();
        expect(sheet, findsNothing);
        expect(
          tester.getTopLeft(find.byType(TouristListingCard)).dy,
          closeTo(originalTop, 1),
        );
        await tester.tap(find.byType(TouristListingCard));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('View full details'));
        await tester.tap(find.text('View full details'));
        await tester.pumpAndSettle();
        expect(sheet, findsNothing);
        expect(detailReads, 1);
        expect(find.byType(TouristListingDetailsScreen), findsOneWidget);
        expect(find.text('No photos available'), findsOneWidget);
        expect(find.byTooltip('Open in Maps'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(AppBar),
            matching: find.text(listing.name),
          ),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final scenario in [
    (region: HeritageRegion.odisha, size: const Size(320, 568)),
    (region: HeritageRegion.jharkhand, size: const Size(320, 568)),
    (region: HeritageRegion.odisha, size: const Size(640, 360)),
    (region: HeritageRegion.jharkhand, size: const Size(640, 360)),
  ]) {
    testWidgets(
      '${scenario.region} shows the full legacy summary on ${scenario.size} with large text',
      (tester) async {
        tester.view.physicalSize = scenario.size;
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final summary = List.filled(30, 'heritage').join(' ');
        final listing = TouristListing(
          id: 9,
          module: 'tours',
          name: 'Community heritage and craft trail',
          state: 'Odisha',
          district: 'Koraput',
          villages: ['Dasmantpur'],
          types: ['Cultural heritage', 'Village craft'],
          description: 'Explore weaving traditions and meet local makers.',
          shortDescription: summary,
          photos: const [
            TouristListingPhoto(
              url: 'assets/images/village.jpg',
              thumbnailUrl: 'assets/images/village.jpg',
            ),
          ],
        );
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightFor(scenario.region.primaryColor),
            home: HeritageIdentity(
              region: scenario.region,
              child: Scaffold(
                body: Builder(
                  builder: (context) => TextButton(
                    onPressed: () =>
                        showTouristListingPreview(context, listing),
                    child: const Text('Open preview'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open preview'));
        await tester.pumpAndSettle();
        expect(find.byType(AppImage), findsOneWidget);
        expect(find.text('No photos available'), findsNothing);
        final paragraph = tester.renderObject<RenderParagraph>(
          find.text(summary),
        );
        expect(paragraph.didExceedMaxLines, isFalse);
        final action = find.text('View full details');
        await tester.scrollUntilVisible(
          action,
          150,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.pumpAndSettle();
        expect(action.hitTestable(), findsOneWidget);
        final sheet = tester.getRect(find.byType(TouristListingPreviewSheet));
        expect(tester.getRect(action).bottom, lessThanOrEqualTo(sheet.bottom));
        expect(tester.takeException(), isNull);
        await tester.scrollUntilVisible(
          find.byTooltip('Close preview'),
          -150,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Close preview'));
        await tester.pumpAndSettle();
        expect(find.byType(TouristListingPreviewSheet), findsNothing);
      },
    );
  }
}
