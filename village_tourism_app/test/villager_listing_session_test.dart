import 'helpers/fake_tourist_repository.dart';

import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setu/data/demo_villager_workspace.dart';
import 'package:setu/models/villager_listing.dart';
import 'package:setu/screens/villager_listing_editor/listing_editor_values.dart';
import 'package:setu/providers/tourist_activity_provider.dart';
import 'package:setu/providers/tourist_session_provider.dart';
import 'package:setu/providers/villager_onboarding_provider.dart';
import 'package:setu/providers/villager_workspace_provider.dart';

import 'helpers/fake_villager_repository.dart';
import 'helpers/fake_listing_repository.dart';

void main() {
  late VillagerOnboardingProvider session;
  late TouristSessionProvider tourist;
  late TouristActivityProvider activities;
  late FakeListingRepository repository;
  late VillagerWorkspaceProvider workspace;
  setUp(() {
    session = testVillagerProvider(repository: FakeVillagerRepository());
    tourist = testTouristProvider();
    activities = TouristActivityProvider(tourist);
    repository = FakeListingRepository();
    workspace = VillagerWorkspaceProvider(
      session,
      activities,
      repository: repository,
    );
  });
  tearDown(() {
    workspace.dispose();
    activities.dispose();
    tourist.dispose();
    session.dispose();
  });
  Future<void> signIn() async {
    await session.requestCode('9000000003');
    await session.verifyCode('123456');
    await workspace.refresh();
  }

  test('loading failure stays distinct from empty; retry restores listings and an expired session clears them', () async {
    repository.loader = (_, _) async =>
        throw DioException(requestOptions: RequestOptions());
    await signIn();
    expect(workspace.hasLoaded, isFalse);
    expect(workspace.error, contains('connection'));
    repository.loader = null;
    await workspace.refresh();
    expect(workspace.error, isNull);
    expect(workspace.listings, hasLength(4));
    repository.loader = (_, _) async => throw DioException(
      requestOptions: RequestOptions(),
      response: Response(
        requestOptions: RequestOptions(),
        statusCode: 401,
        data: {'message': 'Please sign in again.'},
      ),
    );
    await workspace.refresh();
    expect(session.hasVerifiedPhone, isFalse);
    expect(workspace.listings, isEmpty);
    expect(workspace.categories, isEmpty);
  });

  test('late listing responses cannot restore private data after logout or overwrite another session', () async {
    final response = Completer<List<VillagerListing>>();
    repository.loader = (_, _) => response.future;
    final login = signIn();
    await Future<void>.delayed(Duration.zero);
    expect(workspace.isLoading, isTrue);
    session.signOut();
    repository.loader = (_, _) async => [];
    await signIn();
    expect(workspace.hasLoaded, isTrue);
    response.complete(demoVillagerListings);
    await login;
    expect(workspace.listings, isEmpty);
  });

  test('save errors keep the previous listing and duplicate taps cannot submit twice', () async {
    await signIn();
    final original = workspace.listingById('pattachitra')!;
    final failed = Completer<VillagerListing>();
    repository.saver = (_) => failed.future;
    final values = original.listing;
    final editor = ListingEditorValues(values, fakeListingCategories);
    addTearDown(editor.dispose);
    final details = editor.toListing(
      session.application!.registration,
      fakeListingCategories,
    );
    final save = workspace.submit(details, id: values.id);
    expect(workspace.isSaving, isTrue);
    expect((await workspace.submit(details, id: values.id)).error, isNotNull);
    failed.completeError(
      DioException(
        requestOptions: RequestOptions(),
        response: Response(
          requestOptions: RequestOptions(),
          statusCode: 409,
          data: {
            'message': 'This listing has changed. Reload it before editing.',
          },
        ),
      ),
    );
    expect((await save).error, contains('Reload'));
    expect(workspace.listingById(values.id), same(original));
    expect(workspace.isSaving, isFalse);
  });
}
