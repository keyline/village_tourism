import 'package:flutter/material.dart';
import 'package:setu/widgets/artwork_image.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:setu/navigator/app_routes.dart';
import 'package:setu/providers/app_session_provider.dart';
import 'package:setu/providers/notifications_provider.dart';
import 'package:setu/providers/villager_onboarding_provider.dart';
import 'package:setu/screens/explore/widgets/explore_brand_header.dart';
import 'package:setu/screens/notifications/notifications_screen.dart';
import 'package:setu/theme/app_theme.dart';
import 'package:setu/theme/heritage_theme.dart';
import 'package:setu/widgets/account_page_layout.dart';
import 'package:setu/widgets/notifications_button.dart';
import 'package:setu/widgets/workspace_page.dart';

import 'helpers/fake_notification_repository.dart';
import 'helpers/fake_tourist_repository.dart';
import 'helpers/fake_villager_repository.dart';

void main() {
  for (final region in HeritageRegion.values) {
    testWidgets('authenticated header bells follow the session in $region', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final tourists = FakeTouristRepository();
      final tourist = testTouristProvider(repository: tourists);
      final villager = testVillagerProvider();
      final session = AppSessionProvider(tourist, villager);
      final repository = FakeNotificationRepository(
        identity: (token) => tourists.tokens[token] ?? token,
      );
      repository.records['tourist:mira@example.com'] = [notificationFixture()];
      final feed = NotificationsProvider(session, repository);
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => const Scaffold(
              body: SafeArea(child: Column(children: [FixedBrandHeader()])),
            ),
          ),
          GoRoute(
            path: '/account',
            builder: (_, _) => const AccountPageLayout(
              title: 'Edit profile',
              heading: 'Profile',
              description: 'Your details',
              icon: Icons.person_outline,
              child: SizedBox.shrink(),
            ),
          ),
          GoRoute(
            path: '/workspace',
            builder: (_, _) => const WorkspacePage(
              title: 'Dhuska and Jharkhand Flavours',
              child: SizedBox.shrink(),
            ),
          ),
          GoRoute(
            path: '/editor',
            builder: (context, _) => HeritageScaffold(
              appBar: AppBar(
                flexibleSpace: const HeritageAppBarBackground(),
                title: const Text(
                  'Dhuska and Jharkhand Flavours',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                actions: heritageAppBarActions(
                  context,
                  actions: [
                    TextButton(onPressed: () {}, child: const Text('Done')),
                  ],
                ),
              ),
            ),
          ),
          GoRoute(
            path: AppRoutes.notificationsPath,
            name: AppRoutes.notifications,
            builder: (_, _) => const NotificationsScreen(),
          ),
        ],
      );
      addTearDown(() {
        router.dispose();
        feed.dispose();
        session.dispose();
        tourist.dispose();
        villager.dispose();
        repository.close();
      });
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: session),
            ChangeNotifierProvider.value(value: feed),
            ChangeNotifierProvider<VillagerOnboardingProvider>.value(
              value: villager,
            ),
          ],
          child: MaterialApp.router(
            theme: AppTheme.lightFor(region.primaryColor),
            routerConfig: router,
            builder: (_, child) =>
                HeritageIdentity(region: region, child: child!),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final bell = find.byType(NotificationsButton).hitTestable();
      for (final path in ['/', '/account', '/workspace', '/editor']) {
        router.go(path);
        await tester.pumpAndSettle();
        expect(bell, findsNothing, reason: 'Guest on $path');
      }
      await tourist.requestCode('mira@example.com');
      await tourist.verifyCode('123456');
      await tester.pumpAndSettle();
      for (final path in ['/', '/account', '/workspace', '/editor']) {
        router.go(path);
        await tester.pumpAndSettle();
        expect(bell, findsOneWidget, reason: 'Tourist on $path');
        expect(find.byTooltip('Notifications, 1 unread'), findsOneWidget);
        if (region.usesXdDesign) {
          expect(
            find.descendant(
              of: bell,
              matching: find.byWidgetPredicate(
                (widget) =>
                    widget is ArtworkImage &&
                    widget.asset == 'assets/images/xd-jharkhand-bell.svg',
              ),
            ),
            findsOneWidget,
          );
          if (path != '/') {
            expect(
              tester.getRect(find.byType(HeritageHeaderArtwork)).right,
              lessThanOrEqualTo(tester.getRect(bell).left),
            );
          }
        }
        if (path == '/editor') {
          expect(
            find.widgetWithText(TextButton, 'Done').hitTestable(),
            findsOneWidget,
          );
        }
        await tester.tap(bell);
        await tester.pumpAndSettle();
        expect(find.byType(NotificationsScreen), findsOneWidget);
        expect(bell, findsNothing);
        router.pop();
        await tester.pumpAndSettle();
        expect(bell, findsOneWidget);
      }
      await feed.markAllRead();
      await tester.pumpAndSettle();
      expect(find.byTooltip('Notifications'), findsOneWidget);
      session.signOut();
      await tester.pumpAndSettle();
      expect(bell, findsNothing);
      await villager.requestCode('9000000001');
      await villager.verifyCode('123456');
      await tester.pumpAndSettle();
      expect(session.isVillager, isTrue);
      for (final path in ['/', '/account', '/workspace', '/editor']) {
        router.go(path);
        await tester.pumpAndSettle();
        expect(bell, findsOneWidget, reason: 'Enterprise on $path');
      }
      router.go(AppRoutes.notificationsPath);
      await tester.pumpAndSettle();
      expect(bell, findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
