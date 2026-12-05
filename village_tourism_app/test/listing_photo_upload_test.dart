import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:setu/app.dart';
import 'package:setu/data/demo_villager_accounts.dart';
import 'package:setu/data/villager_listing_repository.dart';
import 'package:setu/models/listing_photo.dart';
import 'package:setu/models/villager_listing.dart';
import 'package:setu/providers/villager_workspace_provider.dart';
import 'package:setu/screens/villager_listing_details/villager_listing_details_screen.dart';
import 'package:setu/widgets/app_image.dart';

import 'helpers/fake_image_picker.dart';
import 'helpers/fake_listing_repository.dart';
import 'helpers/fake_villager_repository.dart';
import 'helpers/tourist_action_helpers.dart';
import 'helpers/villager_onboarding_helpers.dart';

class _PhotoRepository extends FakeListingRepository {
  final photo = Completer<Uint8List>();
  int calls = 0;

  @override
  Future<Uint8List> fetchPhoto(String token, String reference) {
    calls++;
    return photo.future;
  }
}

void main() {
  testWidgets(
    'Gallery and Camera photos submit after a failed upload without losing the selection',
    (tester) async {
      final picker = FakeImagePicker()..files = [FakeImagePicker.image()];
      final repository = FakeListingRepository();
      tester.platformDispatcher.defaultRouteNameTestValue = '/villager/sign-in';
      addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
      await tester.pumpWidget(
        TourismApp(
          imagePicker: picker,
          villagerRepository: FakeVillagerRepository(),
          listingRepository: repository,
        ),
      );
      await tester.pumpAndSettle();
      await signInVillager(tester, '9000000003');
      await tapVisible(tester, find.text('Create listing'));
      await enterRequestField(
        tester,
        'listing-title',
        'A handmade village gift',
      );
      await enterRequestField(
        tester,
        'listing-description',
        'Created by our village artists using traditional colours.',
      );
      await enterRequestField(tester, 'listing-price', '250');
      await tapVisible(
        tester,
        find.byKey(const ValueKey('listing-category-product')),
      );
      await tapVisible(tester, find.text('Handicrafts').last);
      await tapVisible(tester, find.text('Camera'));
      expect(find.text('Photos (1/4)'), findsOneWidget);
      await tapVisible(tester, find.byTooltip('Remove photo 1'));
      expect(find.text('Photos (0/4)'), findsOneWidget);
      await tapVisible(tester, find.text('Gallery'));
      expect(find.text('Photos (1/4)'), findsOneWidget);
      expect(find.text('Photo uploads are not available yet.'), findsNothing);
      repository.saver = (_) async => throw DioException(
        requestOptions: RequestOptions(path: 'villager/listings'),
        response: Response(
          requestOptions: RequestOptions(path: 'villager/listings'),
          statusCode: 503,
          data: {'message': 'Could not save your photos. Please try again.'},
        ),
      );
      await tapVisible(tester, find.byKey(const Key('submit-listing')));
      expect(
        find.text('Could not save your photos. Please try again.'),
        findsOneWidget,
      );
      expect(find.text('Photos (1/4)'), findsOneWidget);
      repository.saver = null;
      await tapVisible(tester, find.byKey(const Key('submit-listing')));
      expect(find.byType(VillagerListingDetailsScreen), findsOneWidget);
      expect(find.text('Pending review'), findsOneWidget);
      final workspace = tester
          .element(find.byType(VillagerListingDetailsScreen))
          .read<VillagerWorkspaceProvider>();
      expect(workspace.listings.first.status, ListingApprovalStatus.pending);
      expect(
        ListingPhoto.bytes(workspace.listings.first.listing.image),
        isNotNull,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'a private photo finishing after logout does not display in the signed out session',
    (tester) async {
      final session = testVillagerProvider(
        initialApplications: demoVillagerApplications,
      );
      await session.requestCode('9000000003');
      await session.verifyCode('123456');
      final repository = _PhotoRepository();
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: session),
            Provider<VillagerListingRepository>.value(value: repository),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 100,
                height: 100,
                child: AppImage(
                  asset:
                      'listing-photos/01234567-1234-1234-1234-123456789abc.png',
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(repository.calls, 1);
      session.signOut();
      await tester.pumpAndSettle();
      repository.photo.complete(await FakeImagePicker.image().readAsBytes());
      await tester.pumpAndSettle();
      expect(find.byType(Image), findsNothing);
      expect(find.byIcon(Icons.landscape_outlined), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      session.dispose();
      repository.close();
    },
  );
}
