import 'helpers/fake_tourist_repository.dart';
import 'helpers/fake_listing_repository.dart';
import 'helpers/fake_villager_repository.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:setu/data/demo_villager_accounts.dart';
import 'package:setu/models/listing_photo.dart';
import 'package:setu/models/villager_listing.dart';
import 'package:setu/providers/tourist_activity_provider.dart';
import 'package:setu/screens/villager_listing_editor/listing_editor_values.dart';
import 'package:setu/providers/listing_photo_provider.dart';
import 'package:setu/providers/villager_onboarding_provider.dart';
import 'package:setu/screens/villager_listing_editor/widgets/listing_photo_picker.dart';
import 'package:setu/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/fake_image_picker.dart';
import 'helpers/fake_image_compressor.dart';

void main() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeImagePicker picker;
  late VillagerOnboardingProvider session;
  late ListingPhotoProvider photos;
  late FlutterImageCompressPlatform originalCompressor;
  late FakeImageCompressor compressor;

  setUp(() async {
    originalCompressor = FlutterImageCompressPlatform.instance;
    compressor = FakeImageCompressor();
    FlutterImageCompressPlatform.instance = compressor;
    picker = FakeImagePicker();
    session = testVillagerProvider(
      initialApplications: demoVillagerApplications,
    );
    await session.requestCode('9000000003');
    await session.verifyCode('123456');
    photos = ListingPhotoProvider(session, picker: picker);
  });
  tearDown(() async {
    FlutterImageCompressPlatform.instance = originalCompressor;
    photos.dispose();
    session.dispose();
  });

  test('gallery resizes, validates and deduplicates selected images; cancellation is empty', () async {
    picker.files = [FakeImagePicker.image(), FakeImagePicker.image()];
    final selected = await photos.pick(ImageSource.gallery, 2);
    expect(selected, hasLength(1));
    expect(ListingPhoto.isValid(selected.single), isTrue);
    expect(picker.requestedLimit, 2);
    expect(picker.requestedWidth, isNull);
    expect(picker.requestedQuality, isNull);
    expect(
      ListingPhoto.bytes(selected.single)!.length,
      lessThanOrEqualTo(200 * 1024),
    );
    expect(
      ListingPhoto.mimeType(ListingPhoto.bytes(selected.single)!),
      'image/jpeg',
    );
    expect(compressor.calls, hasLength(2));
    picker.files = [];
    expect(await photos.pick(ImageSource.gallery, 1), isEmpty);
    picker.files = [FakeImagePicker.image()];
    expect(await photos.pick(ImageSource.camera, 1), hasLength(1));
    expect(picker.requestedSource, ImageSource.camera);
  });

  test('invalid files, oversized files and denied permissions return useful errors', () async {
    picker.files = [
      XFile.fromData(Uint8List.fromList([1, 2, 3])),
    ];
    await expectLater(
      photos.pick(ImageSource.gallery, 4),
      throwsA(isA<PhotoSelectionException>()),
    );
    picker.files = [
      XFile.fromData(Uint8List(ListingPhoto.maximumInputBytes + 1)),
    ];
    await expectLater(
      photos.pick(ImageSource.gallery, 4),
      throwsA(
        isA<PhotoSelectionException>().having(
          (e) => e.message,
          'message',
          contains('40 MB'),
        ),
      ),
    );
    picker.error = PlatformException(code: 'camera_access_denied');
    await expectLater(
      photos.pick(ImageSource.camera, 1),
      throwsA(
        isA<PhotoSelectionException>().having(
          (e) => e.message,
          'message',
          contains('Access was denied'),
        ),
      ),
    );
    expect(ListingPhoto.isValid('data:image/png;base64,invalid'), isFalse);
    expect(ListingPhoto.isValid('file:///private/image.png'), isFalse);
  });

  test('selection never attaches to another account after sign out', () async {
    picker.pending = Completer<List<XFile>>();
    final selected = photos.pick(ImageSource.gallery, 4);
    await Future<void>.delayed(Duration.zero);
    session.signOut();
    await session.requestCode('9000000001');
    await session.verifyCode('123456');
    picker.pending!.complete([FakeImagePicker.image()]);
    expect(await selected, isEmpty);
  });

  test(
    'lost Android photos are restored only to the original approved account',
    () async {
      SharedPreferences.setMockInitialValues({
        'photo_picker_owner': '9000000003',
      });
      final preferences = await SharedPreferences.getInstance();
      final recovered = ListingPhotoProvider(
        session,
        picker: picker,
        preferences: preferences,
      );
      picker.files = [FakeImagePicker.image()];
      await recovered.recover();
      expect(recovered.hasRecovered, isTrue);
      expect(compressor.calls, hasLength(1));
      session.signOut();
      expect(recovered.hasRecovered, isFalse);
      expect(recovered.takeRecovered(), isEmpty);
      await session.requestCode('9000000003');
      await session.verifyCode('123456');
      final restored = recovered.takeRecovered();
      expect(restored, hasLength(1));
      final restoredBytes = ListingPhoto.bytes(restored.single)!;
      expect(
        restoredBytes.length,
        lessThanOrEqualTo(ListingPhoto.maximumBytes),
      );
      expect(ListingPhoto.mimeType(restoredBytes), 'image/jpeg');
      expect(recovered.hasRecovered, isFalse);
      recovered.dispose();
    },
  );

  test('device photos remain editable but cannot be submitted until uploads are connected', () async {
    picker.files = [FakeImagePicker.image()];
    final values = ListingEditorValues(null, fakeListingCategories);
    values.title.text = 'Hand-painted village gift';
    values.description.text =
        'Made by our village artists using traditional colours.';
    values.price.text = '250';
    values.category = fakeListingCategories
        .firstWhere((item) => item.name == 'Product')
        .id
        .toString();
    values.photos = await photos.pick(ImageSource.gallery, 4);
    final tourists = testTouristProvider();
    final activity = TouristActivityProvider(tourists);
    final workspace = testWorkspaceProvider(session, activity);
    await workspace.refresh();
    final details = values.toListing(
      session.application!.registration,
      fakeListingCategories,
    );
    final edit = ListingEditorValues(details, fakeListingCategories);
    expect(edit.photos, values.photos);
    final blocked = await workspace.submit(details);
    expect(blocked.error, contains('sample photos'));
    values.photos = ['assets/images/craft.jpg'];
    final result = await workspace.submit(
      values.toListing(
        session.application!.registration,
        fakeListingCategories,
      ),
    );
    expect(result.error, isNull);
    expect(result.item!.status, ListingApprovalStatus.pending);
    expect(result.item!.listing.photos.single, 'assets/images/craft.jpg');
    expect(
      workspace.publicListings.any(
        (item) => item.id == result.item!.listing.id,
      ),
      isFalse,
    );
    edit.dispose();
    values.dispose();
    workspace.dispose();
    activity.dispose();
    tourists.dispose();
  });

  testWidgets(
    'previews can change cover and remove photos; cancellation keeps existing selections',
    (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      var selected = ['assets/images/craft.jpg', 'assets/images/music.jpg'];
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: photos,
          child: MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: SingleChildScrollView(
                child: StatefulBuilder(
                  builder: (context, setState) => ListingPhotoPicker(
                    photos: selected,
                    onBusyChanged: (_) {},
                    onChanged: (value) => setState(() => selected = value),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Set cover 2'));
      await tester.pumpAndSettle();
      expect(selected.first, 'assets/images/music.jpg');
      await tester.tap(find.byTooltip('Remove photo 2'));
      await tester.pumpAndSettle();
      expect(selected, ['assets/images/music.jpg']);
      await tester.ensureVisible(find.text('Gallery'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gallery'));
      await tester.pumpAndSettle();
      expect(selected, ['assets/images/music.jpg']);
      expect(tester.takeException(), isNull);
    },
  );
}
