import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:setu/widgets/artwork_image.dart';

import 'helpers/artwork_helpers.dart';

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:setu/app.dart';
import 'package:setu/models/tourist_listing.dart';
import 'package:setu/providers/tourist_catalog_provider.dart';
import 'package:setu/providers/app_preferences_provider.dart';
import 'package:setu/providers/tourist_session_provider.dart';
import 'package:setu/screens/explore/widgets/explore_brand_header.dart';
import 'package:setu/screens/explore/widgets/explore_banners.dart';
import 'package:setu/screens/explore/widgets/jharkhand_banner_slide.dart';
import 'package:setu/screens/explore/widgets/nearby_listings_section.dart';
import 'package:setu/screens/main_layout/jharkhand_bottom_navigation.dart';
import 'package:setu/theme/heritage_theme.dart';
import 'package:setu/theme/app_theme.dart';
import 'package:setu/navigator/app_routes.dart';
import 'package:setu/widgets/notifications_button.dart';
import 'package:setu/widgets/experience_search_field.dart';
import 'package:setu/widgets/tourist_listing_card.dart';

import 'helpers/catalog_test_helpers.dart';
import 'helpers/content_test_helpers.dart';
import 'helpers/fake_location_repository.dart';
import 'helpers/fake_notification_repository.dart';
import 'helpers/fake_tourist_catalog_repository.dart';
import 'helpers/fake_tourist_repository.dart';
import 'helpers/fake_villager_content_repository.dart';

void main() {
  testWidgets(
    'regional brand artwork fits beside text and follows XD baseline',
    (tester) async {
      await tester.runAsync(() async {
        await (FontLoader(AppTheme.jharkhandFontFamily)
              ..addFont(
                rootBundle.load('assets/fonts/IBMPlexSerif-Regular.ttf'),
              )
              ..addFont(
                rootBundle.load('assets/fonts/IBMPlexSerif-Medium.ttf'),
              ))
            .load();
      });
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      for (final region in [HeritageRegion.odisha, HeritageRegion.jharkhand]) {
        for (final width in [320.0, 390.0, 430.0]) {
          tester.view.physicalSize = Size(width, 844);
          for (final textScale in [1.0, 1.6]) {
            await tester.pumpWidget(
              MaterialApp(
                theme: AppTheme.lightFor(region.primaryColor),
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(textScaler: TextScaler.linear(textScale)),
                  child: child!,
                ),
                home: HeritageIdentity(
                  region: region,
                  child: const Scaffold(
                    body: Column(children: [FixedBrandHeader()]),
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            final artwork = tester.getRect(find.byType(HeritageHeaderArtwork));
            final border = tester.getRect(find.byType(HeritageHeaderBorder));
            if (region == HeritageRegion.odisha) {
              expect(artwork.bottom, closeTo(border.top, .01));
              if (artwork.width > 0) {
                expect(artwork.width / artwork.height, closeTo(112 / 74, .01));
                final tagline = tester.getRect(
                  find.byWidgetPredicate(
                    (widget) =>
                        widget is RichText &&
                        widget.text.toPlainText() ==
                            'Discover local experiences',
                  ),
                );
                expect(
                  tagline.right + 8,
                  lessThanOrEqualTo(artwork.left + .01),
                );
              }
              if (width >= 390 && textScale == 1) {
                expect(artwork.size, const Size(112, 74));
              }
            } else {
              expect(artwork.size, const Size(82, 68));
              expect(
                artwork.top -
                    tester.getTopLeft(find.byType(FixedBrandHeader)).dy,
                closeTo(6, .01),
              );
            }
            expect(tester.takeException(), isNull);
          }
        }
      }
    },
  );

  testWidgets('long header titles stay clear of artwork and action buttons', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final region in [HeritageRegion.odisha, HeritageRegion.jharkhand]) {
      for (final width in [320.0, 390.0, 640.0]) {
        tester.view.physicalSize = Size(width, 844);
        for (final textScale in [1.0, 2.0]) {
          for (final hasAction in [false, true]) {
            var wentBack = false;
            var finished = false;
            await tester.pumpWidget(
              MaterialApp(
                theme: AppTheme.lightFor(JharkhandColors.primary),
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    padding: const EdgeInsets.only(top: 24),
                    textScaler: TextScaler.linear(textScale),
                  ),
                  child: child!,
                ),
                home: HeritageIdentity(
                  region: region,
                  child: Builder(
                    builder: (context) => Scaffold(
                      appBar: AppBar(
                        flexibleSpace: const HeritageAppBarBackground(),
                        leading: BackButton(onPressed: () => wentBack = true),
                        title: const Text(
                          'Dhuska and Jharkhand Flavours',
                          key: Key('long-header-title'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        actions: heritageAppBarActions(
                          context,
                          actions: [
                            if (hasAction)
                              TextButton(
                                onPressed: () => finished = true,
                                child: const Text('Done'),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            final title = tester.getRect(
              find.byKey(const Key('long-header-title')),
            );
            final artwork = tester.getRect(find.byType(HeritageHeaderArtwork));
            expect(title.right, lessThanOrEqualTo(artwork.left - 8));
            expect(artwork.top, greaterThanOrEqualTo(24));
            if (hasAction) {
              final done = find.widgetWithText(TextButton, 'Done');
              expect(
                tester.getRect(done).left,
                greaterThanOrEqualTo(artwork.right),
              );
              await tester.tap(done);
              expect(finished, isTrue);
            }
            await tester.tap(find.byType(BackButton));
            expect(wentBack, isTrue);
            expect(tester.takeException(), isNull);
          }
        }
      }
    }
  });

  testWidgets(
    'XD View All buttons stay compact and open their module results',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final catalog = TouristCatalogProvider(
        FakeTouristCatalogRepository(),
        FakeLocationRepository(
          states: [contentState],
          villages: contentVillages,
        ),
      );
      addTearDown(catalog.dispose);
      await catalog.start();
      await catalog.selectState('odisha');
      await catalog.loadAttractions();
      await catalog.loadNearbyListings('offerings');
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => HeritageIdentity(
              region: HeritageRegion.jharkhand,
              child: Scaffold(
                body: SingleChildScrollView(
                  child: Column(
                    children: [
                      for (final module in ['attractions', 'offerings'])
                        NearbyListingsSection(
                          module: module,
                          title: module,
                          onChooseArea: () {},
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          GoRoute(
            path: '/search',
            name: AppRoutes.search,
            builder: (context, state) => Scaffold(
              body: Text('results ${state.uri.queryParameters['module']}'),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: catalog,
          child: MaterialApp.router(
            theme: AppTheme.lightFor(JharkhandColors.primary),
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (final module in ['attractions', 'offerings']) {
        final button = find.byKey(Key('nearby-$module-view-all'));
        await tester.ensureVisible(button);
        await tester.pumpAndSettle();
        final section = find.byKey(Key('nearby-$module'));
        final heading = find.descendant(
          of: section,
          matching: find.text(module),
        );
        final location = find.descendant(
          of: section,
          matching: find.text('In Odisha'),
        );
        expect(location, findsOneWidget);
        expect(
          tester.getTopLeft(location).dy,
          closeTo(tester.getBottomLeft(heading).dy, .1),
        );
        final locationStyle = tester.widget<Text>(location).style!;
        expect(locationStyle.fontSize, closeTo(12 * 390 / 430, .1));
        expect(locationStyle.fontWeight, FontWeight.w500);
        expect(locationStyle.height, 15 / 12);
        final surface = find
            .descendant(of: button, matching: find.byType(Material))
            .first;
        expect(
          tester.widget<Material>(surface).color,
          JharkhandColors.background,
        );
        expect(tester.getSize(surface).height, closeTo(25 * 390 / 430, 1));
        expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
        expect(
          find.descendant(
            of: button,
            matching: artworkAsset(
              'assets/images/xd-jharkhand-view-all-arrow.svg',
            ),
          ),
          findsOneWidget,
        );
        await tester.tap(button);
        await tester.pumpAndSettle();
        expect(find.text('results $module'), findsOneWidget);
        router.pop();
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Jharkhand grid cards frame the photo above their details', (
    tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1;
    for (final width in [320.0, 430.0, 1024.0]) {
      tester.view.physicalSize = Size(width, 844);
      final scale = (width / 430).clamp(.65, 1.2);
      final columns = width > 600 ? 4 : 2;
      final cardWidth =
          (width - 40 * scale - (columns - 1) * 15 * scale) / columns;
      for (final listing in catalogFixtures) {
        var opened = false;
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightFor(JharkhandColors.primary),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(width == 320 ? 1.6 : 1)),
              child: child!,
            ),
            home: HeritageIdentity(
              region: HeritageRegion.jharkhand,
              child: Scaffold(
                body: SingleChildScrollView(
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: SizedBox(
                      width: cardWidth,
                      child: TouristListingCard(
                        listing: listing,
                        onTap: () => opened = true,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final card = find.byType(TouristListingCard);
        final material = tester.widget<Material>(
          find.descendant(of: card, matching: find.byType(Material)).first,
        );
        expect(material.color, Colors.transparent);
        final frame = find.descendant(
          of: card,
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is Container &&
                widget.decoration is BoxDecoration &&
                (widget.decoration! as BoxDecoration).border ==
                    Border.all(color: JharkhandColors.gold, width: scale),
          ),
        );
        expect(frame, findsOneWidget);
        final photo = find.descendant(
          of: frame,
          matching: find.byType(AspectRatio),
        );
        expect(tester.widget<AspectRatio>(photo).aspectRatio, 182 / 169);
        final name = find.text(listing.name);
        expect(
          tester.getTopLeft(name).dy,
          greaterThan(tester.getBottomLeft(frame).dy),
        );
        expect(tester.getTopLeft(name).dx, tester.getTopLeft(frame).dx);
        expect(tester.widget<Text>(name).style!.color, JharkhandColors.primary);
        await tester.tap(name);
        expect(opened, isTrue);
        expect(tester.takeException(), isNull);
      }
    }
  });

  for (final textScale in [1.0, 2.0]) {
    testWidgets(
      'featured titles allow two lines while other details stay on one at $textScale',
      (tester) async {
        tester.view.physicalSize = const Size(430, 1800);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = textScale;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        const listings = [
          TouristListing(
            id: 1,
            module: 'attractions',
            name: 'Art',
            district: 'Ranchi',
            state: 'Jharkhand',
            types: ['Heritage'],
          ),
          TouristListing(
            id: 2,
            module: 'offerings',
            name: 'Paitkar Narrative Painting',
            district: 'Amadubi, East Singhbhum',
            state: 'Jharkhand',
            types: ['Art / Narrative Painting'],
          ),
        ];
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightFor(JharkhandColors.primary),
            home: HeritageIdentity(
              region: HeritageRegion.jharkhand,
              child: Scaffold(
                body: SingleChildScrollView(
                  child: Column(
                    children: [
                      for (final listing in listings)
                        SizedBox(
                          width: 240,
                          child: TouristListingCard(
                            key: ValueKey(listing.key),
                            listing: listing,
                            featured: true,
                            onTap: () {},
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );

        expect(
          tester.getSize(find.byKey(const ValueKey('attractions:1'))).height,
          lessThan(
            tester.getSize(find.byKey(const ValueKey('offerings:2'))).height,
          ),
        );
        for (var index = 0; index < listings.length; index++) {
          final title = tester.renderObject<RenderParagraph>(
            find.text(listings[index].name),
          );
          final lines = title.getBoxesForSelection(
            TextSelection(
              baseOffset: 0,
              extentOffset: listings[index].name.length,
            ),
          );
          expect(lines.map((box) => box.top).toSet(), hasLength(index + 1));
        }
        for (final detail in [
          'Amadubi, East Singhbhum, Jharkhand',
          'Art / Narrative Painting',
        ]) {
          final paragraph = tester.renderObject<RenderParagraph>(
            find.text(detail),
          );
          final lines = paragraph.getBoxesForSelection(
            TextSelection(baseOffset: 0, extentOffset: detail.length),
          );
          expect(lines.map((box) => box.top).toSet(), hasLength(1));
        }
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('nearby attraction and offering panels use their XD colors', (
    tester,
  ) async {
    for (final region in [HeritageRegion.jharkhand, HeritageRegion.odisha]) {
      for (final module in ['attractions', 'offerings']) {
        var opened = false;
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightFor(
              region.primaryColor,
              background: region.backgroundColor,
            ),
            home: HeritageIdentity(
              region: region,
              child: Scaffold(
                body: SizedBox(
                  width: 240,
                  child: TouristListingCard(
                    listing: catalogFixtures.singleWhere(
                      (listing) => listing.module == module,
                    ),
                    featured: true,
                    onTap: () => opened = true,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final card = find.byType(TouristListingCard);
        final surface = tester.widget<Material>(
          find.descendant(of: card, matching: find.byType(Material)).first,
        );
        expect(
          surface.color,
          module == 'attractions'
              ? JharkhandColors.primary
              : JharkhandColors.olive,
        );
        await tester.tap(card);
        expect(opened, isTrue);
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets(
    'Jharkhand action buttons use brown fill and preserve disabled states',
    (tester) async {
      for (final region in [HeritageRegion.jharkhand, HeritageRegion.odisha]) {
        final theme = AppTheme.lightFor(
          region.primaryColor,
          background: region.backgroundColor,
        );
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: Scaffold(
              body: Column(
                children: [
                  for (final enabled in [true, false]) ...[
                    FilledButton(
                      key: ValueKey('filled-$enabled'),
                      onPressed: enabled ? () {} : null,
                      child: Text('Filled $enabled'),
                    ),
                    FilledButton.tonal(
                      key: ValueKey('tonal-$enabled'),
                      onPressed: enabled ? () {} : null,
                      child: Text('Tonal $enabled'),
                    ),
                    OutlinedButton(
                      key: ValueKey('outlined-$enabled'),
                      onPressed: enabled ? () {} : null,
                      child: Text('Outlined $enabled'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        for (final enabled in [true, false]) {
          for (final kind in ['filled', 'tonal', 'outlined']) {
            final button = find.byKey(ValueKey('$kind-$enabled'));
            final material = tester.widget<Material>(
              find
                  .descendant(of: button, matching: find.byType(Material))
                  .first,
            );
            if (region.usesXdDesign) {
              if (enabled) {
                expect(material.color, JharkhandColors.primary);
                final label = tester.widget<RichText>(
                  find
                      .descendant(of: button, matching: find.byType(RichText))
                      .first,
                );
                expect(label.text.style?.color, Colors.white);
                expect(
                  (material.shape! as OutlinedBorder).side.color,
                  JharkhandColors.primary,
                );
              } else {
                expect(material.color, isNot(JharkhandColors.primary));
                expect(
                  (material.shape! as OutlinedBorder).side.color,
                  JharkhandColors.primary.withValues(alpha: .38),
                );
              }
            } else if (enabled) {
              expect(material.color, switch (kind) {
                'filled' => theme.colorScheme.primary,
                'tonal' => theme.colorScheme.secondaryContainer,
                _ => Colors.transparent,
              });
            }
          }
        }
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets(
    'XD bottom menu keeps three accessible destinations at every size',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.padding = const FakeViewPadding(bottom: 24);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPadding);
      final semantics = tester.ensureSemantics();
      for (final width in [320.0, 390.0, 640.0]) {
        tester.view.physicalSize = Size(width, 700);
        var selectedIndex = 0;
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightFor(
              JharkhandColors.primary,
              background: JharkhandColors.background,
            ),
            home: HeritageIdentity(
              region: HeritageRegion.jharkhand,
              child: Scaffold(
                bottomNavigationBar: StatefulBuilder(
                  builder: (context, setState) => JharkhandBottomNavigation(
                    selectedIndex: selectedIndex,
                    onDestinationSelected: (index) =>
                        setState(() => selectedIndex = index),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final scale = width.clamp(0, 516) / 430;
        final navigation = find.byType(JharkhandBottomNavigation);
        final bounds = tester.getRect(navigation);
        expect(bounds.height, closeTo(78 * scale + 24, .01));
        final slots = [
          for (var slot = 0; slot < 5; slot++)
            tester.getRect(find.byKey(ValueKey('jharkhand-bottom-slot-$slot'))),
        ];
        final slotWidth = width.clamp(0, 516) / 5;
        for (var slot = 0; slot < slots.length; slot++) {
          expect(slots[slot].width, closeTo(slotWidth, .01));
          expect(slots[slot].top, closeTo(slots.first.top, .01));
          expect(slots[slot].bottom, closeTo(slots.first.bottom, .01));
          expect(
            slots[slot].center.dx,
            closeTo(slots.first.left + (slot + .5) * slotWidth, .01),
          );
        }
        for (final (index, label) in [
          (0, 'Home'),
          (1, 'My Activity'),
          (2, 'Profile'),
        ]) {
          final button = find.byKey(ValueKey('jharkhand-bottom-$index'));
          expect(tester.getSize(button).width, greaterThanOrEqualTo(48));
          expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
          await tester.tap(button);
          await tester.pumpAndSettle();
          expect(selectedIndex, index);
          expect(
            tester.getSemantics(button),
            matchesSemantics(
              label: label,
              isButton: true,
              hasSelectedState: true,
              isSelected: true,
              hasTapAction: true,
            ),
          );
          expect(tester.getRect(navigation), bounds);
        }
        expect(tester.takeException(), isNull);
      }
      semantics.dispose();
    },
  );

  testWidgets('nearby highlights and banner colors follow the state design', (
    tester,
  ) async {
    await tester.pumpWidget(
      TourismApp(
        catalogRepository: FakeTouristCatalogRepository(listings: const []),
        locationRepository: FakeLocationRepository(),
        touristRepository: FakeTouristRepository(),
        contentRepository: FakeVillagerContentRepository(),
      ),
    );
    await tester.pumpAndSettle();
    for (final (state, color) in [
      ('odisha', JharkhandColors.highlight),
      ('jharkhand', JharkhandColors.highlight),
    ]) {
      tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position
          .jumpTo(0);
      await tester.pumpAndSettle();
      await chooseCatalogLocation(tester, 'state', state);
      tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position
          .jumpTo(0);
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const Key('explore-banners')),
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is Container &&
                widget.decoration is BoxDecoration &&
                (widget.decoration as BoxDecoration).color ==
                    JharkhandColors.background,
          ),
        ),
        findsOneWidget,
      );
      for (final module in ['attractions', 'offerings']) {
        final panel = find.byKey(Key('nearby-$module-message'));
        await tester.scrollUntilVisible(
          panel,
          150,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(
          (tester
                      .widget<Container>(
                        HeritageRegion.fromState(state).usesXdDesign
                            ? find
                                  .descendant(
                                    of: panel,
                                    matching: find.byType(Container),
                                  )
                                  .first
                            : panel,
                      )
                      .decoration
                  as BoxDecoration)
              .color,
          HeritageRegion.fromState(state).usesXdDesign ? Colors.white : color,
        );
        expect(
          find.descendant(
            of: panel,
            matching: artworkAsset(
              'assets/images/xd-jharkhand-empty-$module.svg',
            ),
          ),
          HeritageRegion.fromState(state).usesXdDesign
              ? findsOneWidget
              : findsNothing,
        );
      }
      if (HeritageRegion.fromState(state).usesXdDesign) {
        final nearbyHeading = tester.widget<Text>(
          find.text('Nearby attractions'),
        );
        for (final title in ['Local offerings', 'Explore']) {
          final style = tester.widget<Text>(find.text(title)).style!;
          expect(style.fontFamily, nearbyHeading.style!.fontFamily);
          expect(style.fontSize, nearbyHeading.style!.fontSize);
          expect(style.fontWeight, nearbyHeading.style!.fontWeight);
          expect(style.color, nearbyHeading.style!.color);
        }
        for (final (tab, asset) in [
          ('experience', 'tours'),
          ('accommodation', 'accommodations'),
          ('events', 'events'),
        ]) {
          final button = find.byKey(Key('explore-tab-$tab'));
          await tester.scrollUntilVisible(
            button,
            150,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.ensureVisible(button);
          await tester.tap(button);
          await tester.pumpAndSettle();
          final card = find.byKey(const Key('explore-empty-card'));
          expect(
            find.descendant(
              of: card,
              matching: artworkAsset(
                'assets/images/xd-jharkhand-empty-$asset.svg',
              ),
            ),
            findsOneWidget,
          );
          expect(
            find.descendant(
              of: card,
              matching: artworkAsset('assets/images/xd-jharkhand-$asset.svg'),
            ),
            findsNothing,
          );
        }
      }
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('Jharkhand banner follows XD proportions and keeps its action', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    var taps = 0;
    final banner = bannerFixtures.last;
    for (final width in [320.0, 390.0, 640.0]) {
      tester.view.physicalSize = Size(width, 800);
      final scale = width / 430;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightFor(
            JharkhandColors.primary,
            background: JharkhandColors.background,
          ),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.15)),
            child: child!,
          ),
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: width,
                height: 267 * scale,
                child: JharkhandBannerSlide(
                  banner: banner,
                  scale: scale,
                  onTap: () => taps++,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final photo = tester.getRect(
        find.byKey(const Key('jharkhand-banner-photo')),
      );
      expect(photo.width, width);
      expect(photo.height, closeTo(243 * scale, .01));
      expect(find.text(banner.title), findsOneWidget);
      await tester.tap(find.text(banner.buttonText));
      expect(tester.takeException(), isNull);
    }
    expect(taps, 3);
  });

  testWidgets(
    'Jharkhand elephant stays fixed during next, swipe and automatic banner changes',
    (tester) async {
      for (final width in [320.0, 390.0, 640.0]) {
        final catalog = TouristCatalogProvider(
          FakeTouristCatalogRepository(),
          FakeLocationRepository(),
        );
        addTearDown(catalog.dispose);
        await catalog.loadBanners();
        final scale = width / 430;
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightFor(
              JharkhandColors.primary,
              background: JharkhandColors.background,
            ),
            home: HeritageIdentity(
              region: HeritageRegion.jharkhand,
              child: ChangeNotifierProvider.value(
                value: catalog,
                child: Scaffold(
                  body: Center(
                    child: SizedBox(
                      key: ValueKey(width),
                      width: width,
                      child: const ExploreBanners(),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final pages = find.byKey(const Key('explore-banners'));
        final artwork = artworkAsset(
          'assets/images/xd-jharkhand-elephant.webp',
        );
        expect(artwork, findsOneWidget);
        expect(find.descendant(of: pages, matching: artwork), findsNothing);
        final bounds = tester.getRect(artwork);
        final element = tester.element(artwork);
        final stage = tester.getRect(pages);
        expect(bounds.top, closeTo(stage.top + 142 * scale, .01));
        expect(bounds.right, closeTo(stage.right - 16 * scale, .01));
        expect(bounds.width, closeTo(139 * scale, .01));
        expect(bounds.height, closeTo(124 * scale, .01));
        expect(bounds.bottom, lessThanOrEqualTo(stage.bottom));
        final controller = tester.widget<PageView>(pages).controller!;
        void expectFixedArtwork() {
          expect(artwork, findsOneWidget);
          expect(tester.getRect(artwork), bounds);
          expect(tester.element(artwork), same(element));
        }

        await tester.tap(find.byTooltip('Next banner'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 175));
        expect(controller.page, greaterThan(0));
        expect(controller.page, lessThan(1));
        expectFixedArtwork();
        await tester.pumpAndSettle();
        expect(controller.page, 1);
        expectFixedArtwork();
        await tester.drag(pages, Offset(width * .7, 0));
        await tester.pump(const Duration(milliseconds: 100));
        expectFixedArtwork();
        await tester.pumpAndSettle();
        expect(controller.page, 0);
        await tester.pump(const Duration(seconds: 5));
        await tester.pump(const Duration(milliseconds: 175));
        expectFixedArtwork();
        await tester.pumpAndSettle();
        expect(controller.page, 1);
        expectFixedArtwork();
      }
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('regional artwork follows location without changing navigation', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(top: 24);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPadding);
    final repository = FakeTouristCatalogRepository();
    await tester.pumpWidget(
      TourismApp(
        catalogRepository: repository,
        locationRepository: FakeLocationRepository(),
        touristRepository: FakeTouristRepository(),
        notificationRepository: FakeNotificationRepository(),
        contentRepository: FakeVillagerContentRepository(),
      ),
    );
    await tester.pumpAndSettle();
    tester
        .element(find.byType(ExploreBrandHeader))
        .read<AppPreferencesProvider>()
        .setLargerText(true);
    await tester.pumpAndSettle();

    HeritageRegion region() =>
        HeritageIdentity.of(tester.element(find.byType(ExploreBrandHeader)));

    expect(region(), HeritageRegion.neutral);
    for (final state in ['odisha', 'jharkhand', 'odisha', 'jharkhand']) {
      await chooseCatalogLocation(tester, 'state', state);
      expect(region(), HeritageRegion.fromState(state));
      final primary = JharkhandColors.primary;
      final headerContext = tester.element(find.byType(ExploreBrandHeader));
      expect(Theme.of(headerContext).colorScheme.primary, primary);
      final background = state == 'odisha'
          ? const Color(0xFFF0EFE4)
          : JharkhandColors.background;
      final theme = Theme.of(headerContext);
      if (HeritageRegion.fromState(state).usesXdDesign) {
        expect(theme.cardTheme.color, Colors.white);
        expect(
          AppColors.forTheme(headerContext, AppColors.panel),
          Colors.white,
        );
      }
      final watermark = find.byWidgetPredicate(
        (widget) =>
            widget is Ink &&
            widget.decoration is BoxDecoration &&
            (widget.decoration as BoxDecoration).image?.repeat ==
                ImageRepeat.repeat,
      );
      expect(
        watermark,
        HeritageRegion.fromState(state).usesXdDesign
            ? findsWidgets
            : findsNothing,
      );
      final search = tester.widget<TextField>(
        find.descendant(
          of: find.byType(ExperienceSearchField),
          matching: find.byType(TextField),
        ),
      );
      const searchFill = Colors.white;
      final searchBorder = primary;
      expect(search.decoration!.fillColor, searchFill);
      expect(search.decoration!.enabledBorder!.borderSide.color, searchBorder);
      final searchBand = find.byKey(const Key('catalog-search-band'));
      if (HeritageRegion.fromState(state).usesXdDesign) {
        for (final edge in ['top', 'bottom']) {
          expect(
            find.descendant(
              of: edge == 'top' ? find.byType(FixedBrandHeader) : searchBand,
              matching: find.byWidgetPredicate(
                (widget) =>
                    widget is ArtworkImage &&
                    widget.asset ==
                        'assets/images/xd-jharkhand-search-$edge.svg',
              ),
            ),
            findsOneWidget,
          );
        }
        expect(
          find.descendant(
            of: searchBand,
            matching: find.byType(HeritageHeaderBorder),
          ),
          findsNothing,
        );
        expect(tester.getSize(searchBand).width, 320);
        expect(
          tester
                  .getTopLeft(
                    find.byKey(const PageStorageKey('catalog-modules')),
                  )
                  .dy -
              tester.getBottomLeft(searchBand).dy,
          closeTo(12, .01),
        );
      } else {
        expect(searchBand, findsNothing);
        expect(find.byType(HeritageHeaderBorder), findsNothing);
      }
      final filters = tester.widget<IconButton>(
        find.widgetWithIcon(IconButton, Icons.tune_rounded),
      );
      expect(filters.style!.backgroundColor!.resolve({}), searchFill);
      expect(filters.style!.side!.resolve({})!.color, searchBorder);
      expect(theme.scaffoldBackgroundColor, background);
      expect(theme.colorScheme.surface, background);
      expect(theme.appBarTheme.backgroundColor, Colors.white);
      expect(
        theme.textTheme.bodyMedium!.fontFamily,
        AppTheme.jharkhandFontFamily,
      );
      expect(theme.navigationBarTheme.backgroundColor, background);
      expect(theme.bottomSheetTheme.backgroundColor, background);
      expect(theme.dialogTheme.backgroundColor, background);
      final statusBar = find.byKey(const Key('heritage-status-bar'));
      if (HeritageRegion.fromState(state).usesXdDesign) {
        expect(tester.widget<ColoredBox>(statusBar).color, Colors.white);
        expect(tester.getSize(statusBar).height, 24);
      } else {
        expect(statusBar, findsNothing);
      }
      expect(
        tester
            .widget<Material>(
              find
                  .descendant(
                    of: find.byType(FixedBrandHeader),
                    matching: find.byType(Material),
                  )
                  .first,
            )
            .color,
        background,
      );
      expect(NavigationBarTheme.of(headerContext).indicatorColor, primary);
      expect(
        tester
            .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'All'))
            .selectedColor,
        HeritageRegion.fromState(state).usesXdDesign
            ? Colors.transparent
            : primary,
      );
      final logo = find
          .ancestor(
            of: find.byIcon(Icons.spa_outlined),
            matching: find.byType(Container),
          )
          .first;
      expect(
        (tester.widget<Container>(logo).decoration as BoxDecoration).color,
        primary,
      );
      final catalog = tester
          .element(find.byType(ExploreBrandHeader))
          .read<TouristCatalogProvider>();
      expect(catalog.directory.state?.id, state);
      expect(catalog.module, isNull);
      expect(catalog.query, isEmpty);
      if (HeritageRegion.fromState(state).usesXdDesign) {
        final all = find.widgetWithText(ChoiceChip, 'All');
        final allIcon = find.descendant(of: all, matching: find.byType(Image));
        expect(
          tester.getTopLeft(allIcon).dx,
          tester.getTopLeft(find.byType(ExperienceSearchField)).dx,
        );
        expect(
          tester.getCenter(allIcon).dx,
          tester
              .getCenter(find.descendant(of: all, matching: find.text('All')))
              .dx,
        );
        final allDot = find.byKey(const Key('catalog-active-module-all'));
        final toursDot = find.byKey(const Key('catalog-active-module-tours'));
        expect(allDot, findsOneWidget);
        expect(toursDot, findsNothing);
        expect(
          (tester.widget<Container>(allDot).decoration as BoxDecoration).color,
          JharkhandColors.gold,
        );
        final marker = tester.getRect(allDot);
        final icon = tester.getRect(allIcon);
        final markerCenter = find.descendant(
          of: allDot,
          matching: find.byType(Container),
        );
        expect(marker.width / icon.width, closeTo(13 / 76, .001));
        expect(marker.height, closeTo(marker.width, .001));
        expect(marker.center.dx, closeTo(icon.center.dx, .001));
        expect(marker.bottom - icon.bottom, closeTo(3 * 58 / 76, .001));
        expect(
          tester.getSize(markerCenter).width / marker.width,
          closeTo(5 / 13, .001),
        );
        expect(tester.getCenter(markerCenter), marker.center);
        expect(
          (tester.widget<Container>(markerCenter).decoration as BoxDecoration)
              .color,
          JharkhandColors.background,
        );
        final tours = find.widgetWithText(ChoiceChip, 'Tours');
        expect(Theme.of(tester.element(tours)).canvasColor, Colors.transparent);
        expect(
          tester.widget<ChoiceChip>(tours).backgroundColor,
          Colors.transparent,
        );
        expect(
          find.descendant(of: tours, matching: find.byType(ArtworkImage)),
          findsOneWidget,
        );
        await tester.ensureVisible(tours);
        await tester.tap(tours);
        await tester.pumpAndSettle();
        expect(catalog.module, 'tours');
        expect(tester.widget<ChoiceChip>(tours).selected, isTrue);
        expect(allDot, findsNothing);
        expect(toursDot, findsOneWidget);
        expect(
          tester.widget<ChoiceChip>(tours).selectedColor,
          Colors.transparent,
        );
        expect(
          tester.widget<ChoiceChip>(tours).side!.color,
          Colors.transparent,
        );
        await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'All'));
        await tester.tap(find.widgetWithText(ChoiceChip, 'All'));
        await tester.pumpAndSettle();
        expect(catalog.module, isNull);
        expect(allDot, findsOneWidget);
        expect(toursDot, findsNothing);
      }
      final navigation = HeritageRegion.fromState(state).usesXdDesign
          ? find.byType(JharkhandBottomNavigation)
          : find.byType(NavigationBar);
      expect(navigation, findsOneWidget);
      for (final label in ['Home', 'My Activity', 'Profile']) {
        expect(
          find.descendant(of: navigation, matching: find.text(label)),
          findsOneWidget,
        );
      }
      expect(
        artworkAsset(
          state == 'odisha'
              ? 'assets/images/xd-odisha-bottom-navigation.svg'
              : 'assets/images/xd-jharkhand-bottom-navigation.svg',
        ),
        HeritageRegion.fromState(state).usesXdDesign
            ? findsOneWidget
            : findsNothing,
      );
      for (final name in ['bell']) {
        expect(
          find.byWidgetPredicate(
            (widget) =>
                widget is ArtworkImage &&
                widget.asset == 'assets/images/xd-jharkhand-$name.svg',
          ),
          findsNothing,
        );
      }
      expect(find.byType(ChoiceChip), findsNWidgets(7));
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is ArtworkImage && widget.asset == region().borderAsset,
        ),
        HeritageRegion.fromState(state).usesXdDesign
            ? findsNothing
            : findsWidgets,
      );
      expect(tester.takeException(), isNull);
      final router = GoRouter.of(
        tester.element(find.byType(ExploreBrandHeader)),
      );
      final brandHeaderHeight = tester
          .getSize(find.byType(FixedBrandHeader))
          .height;
      for (final path in [
        '/search',
        '/settings',
        '/sign-in',
        '/villages',
        '/discover/attractions/1',
      ]) {
        router.push<void>(path);
        await tester.pumpAndSettle();
        final appBar = find.byType(AppBar);
        expect(appBar, findsOneWidget);
        if (HeritageRegion.fromState(state).usesXdDesign) {
          expect(
            tester.getSize(appBar).height,
            closeTo(24 + brandHeaderHeight, .01),
            reason: path,
          );
          final title = tester.widget<AppBar>(appBar).title!;
          final titleText = tester.widget<RichText>(
            find
                .descendant(
                  of: find.byWidget(title),
                  matching: find.byType(RichText),
                )
                .first,
          );
          expect(titleText.text.style?.fontSize, 16, reason: path);
          expect(
            titleText.text.style?.fontFamily,
            AppTheme.jharkhandFontFamily,
          );
          expect(titleText.text.style?.fontWeight, FontWeight.w500);
          final artwork = find.descendant(
            of: appBar,
            matching: find.byType(HeritageHeaderArtwork),
          );
          expect(tester.getTopLeft(artwork).dy, greaterThanOrEqualTo(24));
        }
        expect(
          find.descendant(
            of: appBar,
            matching: find.byType(HeritageHeaderBorder),
          ),
          HeritageRegion.fromState(state).usesXdDesign
              ? findsOneWidget
              : findsNothing,
        );
        expect(
          watermark,
          HeritageRegion.fromState(state).usesXdDesign
              ? findsWidgets
              : findsNothing,
        );
        expect(Theme.of(tester.element(appBar)).colorScheme.primary, primary);
        expect(
          Theme.of(tester.element(appBar)).scaffoldBackgroundColor,
          background,
        );
        expect(
          find.descendant(
            of: appBar,
            matching: find.byWidgetPredicate(
              (widget) =>
                  widget is ArtworkImage &&
                  widget.asset == HeritageRegion.fromState(state).headerAsset,
            ),
          ),
          findsOneWidget,
        );
        expect(find.byTooltip('Back').hitTestable(), findsOneWidget);
        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();
        expect(region(), HeritageRegion.fromState(state));
        expect(tester.takeException(), isNull);
      }
    }

    expect(find.byTooltip('Notifications'), findsNothing);
    final tourist = tester
        .element(find.byType(ExploreBrandHeader))
        .read<TouristSessionProvider>();
    await tourist.requestCode('mira@example.com');
    await tourist.verifyCode('123456');
    await tester.pumpAndSettle();
    final header = find.byType(ExploreBrandHeader);
    final headerBounds = tester.getRect(header);
    final fixedBorder = find.descendant(
      of: find.byType(FixedBrandHeader),
      matching: find.byType(HeritageHeaderBorder),
    );
    final borderBounds = tester.getRect(fixedBorder);
    expect(borderBounds.width, 320);
    expect(borderBounds.height, closeTo(5.1, .01));
    expect(
      borderBounds.bottom,
      tester.getRect(find.byType(FixedBrandHeader)).bottom,
    );
    for (final tab in ['My Activity', 'Profile', 'Home']) {
      await tester.tap(
        find.descendant(
          of: find.byType(JharkhandBottomNavigation),
          matching: find.text(tab),
        ),
      );
      await tester.pumpAndSettle();
      expect(header, findsOneWidget);
      expect(tester.getRect(header), headerBounds);
      expect(tester.getRect(fixedBorder), borderBounds);
      expect(region(), HeritageRegion.jharkhand);
      expect(find.byType(NotificationsButton).hitTestable(), findsOneWidget);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
      await tester.pumpAndSettle();
      expect(tester.getRect(header), headerBounds);
      expect(tester.getRect(fixedBorder), borderBounds);
      expect(tester.takeException(), isNull);
    }
    await tester.tap(find.byTooltip('Notifications'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Notifications'), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(region(), HeritageRegion.jharkhand);
  });
}
