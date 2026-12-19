import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:setu/widgets/artwork_image.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:setu/app.dart';
import 'package:setu/data/demo_locations.dart';
import 'package:setu/models/villager_application.dart';
import 'package:setu/models/villager_registration.dart';
import 'package:setu/navigator/app_routes.dart';
import 'package:setu/providers/tourist_catalog_provider.dart';
import 'package:setu/providers/villager_onboarding_provider.dart';
import 'package:setu/providers/village_directory_provider.dart';
import 'package:setu/screens/explore/widgets/explore_brand_header.dart';
import 'package:setu/screens/villager_content/content_module_cards.dart';
import 'package:setu/theme/heritage_theme.dart';
import 'package:setu/theme/app_theme.dart';

import 'helpers/fake_listing_repository.dart';
import 'helpers/fake_location_repository.dart';
import 'helpers/fake_notification_repository.dart';
import 'helpers/fake_tourist_catalog_repository.dart';
import 'helpers/fake_tourist_repository.dart';
import 'helpers/fake_villager_content_repository.dart';
import 'helpers/fake_villager_repository.dart';
import 'helpers/villager_onboarding_helpers.dart';
import 'helpers/tourist_action_helpers.dart';

void main() {
  testWidgets(
    'registration follows the unsaved state without losing form data',
    (tester) async {
      tester.platformDispatcher.defaultRouteNameTestValue = '/villager/sign-in';
      addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
      SharedPreferences.setMockInitialValues({
        TouristCatalogProvider.locationPreferenceKey: jsonEncode({
          'state': 'odisha',
        }),
      });
      final preferences = await SharedPreferences.getInstance();
      final repository = FakeVillagerRepository(applications: []);
      await tester.pumpWidget(
        TourismApp(
          preferences: preferences,
          locationRepository: FakeLocationRepository(),
          catalogRepository: FakeTouristCatalogRepository(),
          touristRepository: FakeTouristRepository(),
          notificationRepository: FakeNotificationRepository(),
          contentRepository: FakeVillagerContentRepository(),
          listingRepository: FakeListingRepository(),
          villagerRepository: repository,
        ),
      );
      await tester.pumpAndSettle();
      await signInVillager(tester);
      await fillVillagerDetails(tester, name: 'Sita');
      final context = tester.element(find.byType(AppBar));
      final directory = context.read<VillageDirectoryProvider>();
      final owner = context.read<VillagerOnboardingProvider>();
      final catalog = context.read<TouristCatalogProvider>();

      void expectRegion(HeritageRegion region) {
        final headerContext = tester.element(find.byType(AppBar));
        final theme = Theme.of(headerContext);
        expect(HeritageIdentity.of(headerContext), region);
        expect(theme.colorScheme.primary, JharkhandColors.primary);
        expect(theme.scaffoldBackgroundColor, region.backgroundColor);
        expect(
          theme.textTheme.bodyMedium!.fontFamily,
          AppTheme.jharkhandFontFamily,
        );
        final submit = find.byKey(const Key('villager-continue'));
        expect(
          Theme.of(tester.element(submit)).colorScheme.primary,
          JharkhandColors.primary,
        );
        final button = tester.widget<FilledButton>(submit);
        final buttonContext = tester.element(submit);
        expect(
          (button.style ?? const ButtonStyle())
              .merge(Theme.of(buttonContext).filledButtonTheme.style)
              .backgroundColor
              ?.resolve({}),
          JharkhandColors.primary,
        );
        final border =
            theme.inputDecorationTheme.enabledBorder! as OutlineInputBorder;
        expect(border.borderSide.color, JharkhandColors.primary);
        expect(theme.appBarTheme.foregroundColor, JharkhandColors.primary);
        expect(
          find.descendant(
            of: find.byKey(const Key('villager-first-name')),
            matching: find.text('Sita'),
          ),
          findsOneWidget,
        );
        expect(catalog.directory.state?.id, 'odisha');
        expect(owner.draft, isNull);
        expect(owner.verifiedPhone, '9876543210');
        expect(tester.takeException(), isNull);
      }

      expectRegion(HeritageRegion.neutral);
      await selectVillagerVillage(
        tester,
        stateId: 'jharkhand',
        village: 'Amadubi',
      );
      expectRegion(HeritageRegion.jharkhand);
      expect(find.byType(HeritageHeaderArtwork), findsWidgets);
      await tapVisible(tester, find.byKey(const Key('villager-state')));
      await tapVisible(tester, find.text('Odisha').last);
      expectRegion(HeritageRegion.odisha);
      expect(directory.district, isNull);
      expect(directory.village, isNull);
      await tapVisible(tester, find.byKey(const Key('villager-state')));
      await tapVisible(tester, find.text('Select state').last);
      expectRegion(HeritageRegion.neutral);
      await selectVillagerVillage(
        tester,
        stateId: 'jharkhand',
        village: 'Amadubi',
      );
      expectRegion(HeritageRegion.jharkhand);
      await tapVisible(tester, find.byKey(const Key('villager-continue')));
      expect(
        repository.applications['9876543210']!.registration.firstName,
        'Sita',
      );
      expect(owner.draft?.state?.id, 'jharkhand');
      final approvalContext = tester.element(find.byType(AppBar));
      expect(HeritageIdentity.of(approvalContext), HeritageRegion.jharkhand);
      expect(
        Theme.of(approvalContext).colorScheme.primary,
        JharkhandColors.primary,
      );
      expect(tester.takeException(), isNull);
    },
  );

  for (final village in [raghurajpurVillage, amadubiVillage]) {
    testWidgets(
      '${village.state.label} villager pages follow the profile state theme',
      (tester) async {
        tester.platformDispatcher.defaultRouteNameTestValue =
            '/villager/sign-in';
        addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
        final region = HeritageRegion.fromState(village.state.label);
        SharedPreferences.setMockInitialValues({
          TouristCatalogProvider.locationPreferenceKey: jsonEncode({
            'state': region == HeritageRegion.odisha ? 'jharkhand' : 'odisha',
          }),
        });
        final preferences = await SharedPreferences.getInstance();
        await tester.pumpWidget(
          TourismApp(
            preferences: preferences,
            locationRepository: FakeLocationRepository(),
            catalogRepository: FakeTouristCatalogRepository(),
            touristRepository: FakeTouristRepository(),
            contentRepository: FakeVillagerContentRepository(),
            listingRepository: FakeListingRepository(),
            villagerRepository: FakeVillagerRepository(
              applications: [
                VillagerApplication(
                  registration: VillagerRegistration(
                    firstName: 'Bina',
                    phone: '9000000003',
                    village: village,
                  ),
                  submittedAt: DateTime(2026, 12, 1),
                  status: VillagerApprovalStatus.approved,
                ),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();
        await signInVillager(tester, '9000000003');
        final router = GoRouter.of(
          tester.element(find.byType(ExploreBrandHeader)),
        );
        for (final route in [
          AppRoutes.villagerWorkspace,
          AppRoutes.villagerListings,
          AppRoutes.villagerCreateListing,
          AppRoutes.villagerEnquiries,
          AppRoutes.villagerProfile,
        ]) {
          router.goNamed(route);
          await tester.pumpAndSettle();
          final context = tester.element(find.byType(Scaffold).last);
          final theme = Theme.of(context);
          expect(HeritageIdentity.of(context), region);
          expect(theme.colorScheme.primary, region.primaryColor);
          if (region.usesXdDesign) {
            expect(
              theme.colorScheme.primaryContainer,
              JharkhandColors.highlight,
            );
            final appBar = find.byType(AppBar);
            if (appBar.evaluate().isNotEmpty) {
              expect(
                tester.getSize(appBar).height,
                closeTo(
                  MediaQuery.paddingOf(tester.element(appBar)).top +
                      AppTheme.jharkhandHeaderHeight +
                      AppTheme.headerBorderHeight,
                  .01,
                ),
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
              expect(titleText.text.style?.fontSize, 16);
            }
          }
          expect(theme.scaffoldBackgroundColor, region.backgroundColor);
          final panel = region.usesXdDesign
              ? Colors.white
              : Color.alphaBlend(
                  region.primaryColor.withValues(alpha: .025),
                  region.backgroundColor,
                );
          expect(theme.cardTheme.color, panel);
          expect(
            theme.textTheme.titleMedium!.fontFamily,
            region.usesXdDesign
                ? AppTheme.jharkhandFontFamily
                : AppTheme.headingFontFamily,
          );
          expect(theme.inputDecorationTheme.fillColor, Colors.white);
          expect(
            theme.inputDecorationTheme.enabledBorder!.borderSide.color,
            region.primaryColor,
          );
          expect(
            find.byWidgetPredicate(
              (widget) =>
                  widget is ArtworkImage && widget.asset == region.headerAsset,
            ),
            findsWidgets,
          );
          final watermark = find.byWidgetPredicate(
            (widget) =>
                widget is Ink &&
                widget.decoration is BoxDecoration &&
                (widget.decoration as BoxDecoration).image?.repeat ==
                    ImageRepeat.repeat,
          );
          expect(watermark, region.usesXdDesign ? findsWidgets : findsNothing);
          if (route == AppRoutes.villagerListings) {
            final icons = tester
                .widgetList<Icon>(
                  find.descendant(
                    of: find.byType(ContentModuleCards),
                    matching: find.byType(Icon),
                  ),
                )
                .where((icon) => icon.size == 28);
            expect(icons, isNotEmpty);
            expect(
              icons.every((icon) => icon.color == region.primaryColor),
              isTrue,
            );
          }
          expect(tester.takeException(), isNull);
        }
      },
    );
  }
}
