import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setu/models/tourist_listing.dart';
import 'package:setu/theme/app_theme.dart';
import 'package:setu/theme/heritage_theme.dart';
import 'package:setu/widgets/app_image.dart';
import 'package:setu/widgets/tourist_listing_card.dart';

import 'helpers/artwork_helpers.dart';

void main() {
  for (final region in [HeritageRegion.odisha, HeritageRegion.jharkhand]) {
    testWidgets(
      '$region cards use category artwork for absent or failed photos',
      (tester) async {
        tester.view.physicalSize = const Size(430, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        for (final module in touristListingModules.keys) {
          for (final featured in [false, true]) {
            Size? thumbnailSize;
            for (final hasBrokenPhoto in [false, true]) {
              await tester.pumpWidget(
                MaterialApp(
                  theme: AppTheme.lightFor(region.primaryColor),
                  home: HeritageIdentity(
                    region: region,
                    child: Scaffold(
                      body: Center(
                        child: SizedBox(
                          width: 190,
                          child: TouristListingCard(
                            listing: TouristListing(
                              id: 1,
                              module: module,
                              name: 'Village experience',
                              photos: hasBrokenPhoto
                                  ? const [
                                      TouristListingPhoto(
                                        url: 'assets/images/missing-photo.png',
                                        thumbnailUrl:
                                            'assets/images/missing-photo.png',
                                      ),
                                    ]
                                  : const [],
                            ),
                            featured: featured,
                            onTap: () {},
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
              if (hasBrokenPhoto) {
                await tester.runAsync(
                  () => precacheImage(
                    tester
                        .widget<Image>(
                          find.descendant(
                            of: find.byType(AppImage),
                            matching: find.byType(Image),
                          ),
                        )
                        .image,
                    tester.element(find.byType(AppImage)),
                    onError: (_, _) {},
                  ),
                );
              }
              await tester.pumpAndSettle();
              expect(
                artworkAsset('assets/images/xd-jharkhand-$module.svg'),
                findsOneWidget,
              );
              expect(find.byIcon(Icons.landscape_outlined), findsNothing);
              expect(find.text('Village experience'), findsOneWidget);
              final size = tester.getSize(find.byType(AspectRatio));
              thumbnailSize ??= size;
              expect(size, thumbnailSize);
              expect(tester.takeException(), isNull);
            }
          }
        }
      },
    );
  }

  testWidgets('a listing photo replaces its category fallback when available', (
    tester,
  ) async {
    for (final asset in [
      'assets/images/missing-photo.png',
      'assets/images/village.jpg',
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          home: HeritageIdentity(
            region: HeritageRegion.odisha,
            child: Scaffold(
              body: SizedBox(
                width: 190,
                child: TouristListingCard(
                  listing: TouristListing(
                    id: 1,
                    module: 'attractions',
                    name: 'Waterfall',
                    photos: [
                      TouristListingPhoto(url: asset, thumbnailUrl: asset),
                    ],
                  ),
                  onTap: () {},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.runAsync(
        () => precacheImage(
          tester
              .widget<Image>(
                find.descendant(
                  of: find.byType(AppImage),
                  matching: find.byType(Image),
                ),
              )
              .image,
          tester.element(find.byType(AppImage)),
          onError: (_, _) {},
        ),
      );
      await tester.pumpAndSettle();
      expect(
        artworkAsset('assets/images/xd-jharkhand-attractions.svg'),
        asset.contains('missing') ? findsOneWidget : findsNothing,
      );
      expect(tester.takeException(), isNull);
    }
  });
}
