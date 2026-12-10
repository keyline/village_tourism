import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setu/models/tourist_profile.dart';
import 'package:setu/service/villager_session_store.dart';

import 'helpers/fake_tourist_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('secure login restores the latest database profile and logout revokes and clears it', () async {
    final repository = FakeTouristRepository();
    final store = VillagerSessionStore(key: 'setu.tourist.access_token');
    final session = testTouristProvider(
      repository: repository,
      sessionStore: store,
    );
    addTearDown(session.dispose);
    await session.requestCode(' Traveller@Example.com ');
    expect(await session.verifyCode('123456'), isNull);
    final token = session.accessToken!;
    expect(await store.readToken(), token);
    expect(
      await session.updateProfile(
        name: 'Mira',
        phone: '+91 98765 43210',
        address: 'Kolkata',
      ),
      isNull,
    );
    final restarted = testTouristProvider(
      repository: repository,
      sessionStore: store,
    );
    addTearDown(restarted.dispose);
    await restarted.restoreSession();
    expect(restarted.isSignedIn, isTrue);
    expect(restarted.profile!.name, 'Mira');
    expect(restarted.profile!.address, 'Kolkata');
    restarted.signOut();
    expect(await store.readToken(), isNull);
    expect(repository.revoked, contains(token));
  });

  test(
    'network failure during restore retains the saved login for retry',
    () async {
      final repository = FakeTouristRepository();
      final store = VillagerSessionStore(key: 'setu.tourist.access_token');
      await store.writeToken('saved-token');
      repository.loader = (_) async =>
          throw DioException(requestOptions: RequestOptions());
      final session = testTouristProvider(
        repository: repository,
        sessionStore: store,
      );
      addTearDown(session.dispose);
      await session.restoreSession();
      expect(session.restoreError, contains('Could not connect'));
      expect(await store.readToken(), 'saved-token');
      repository.loader = (_) async =>
          const TouristProfile(email: 'traveller@example.com', name: 'Mira');
      await session.restoreSession();
      expect(session.restoreError, isNull);
      expect(session.profile!.name, 'Mira');
    },
  );

  test('expired or admin-deactivated tourist is signed out without keeping cached private profile', () async {
    final repository = FakeTouristRepository();
    final store = VillagerSessionStore(key: 'setu.tourist.access_token');
    final session = testTouristProvider(
      repository: repository,
      sessionStore: store,
    );
    addTearDown(session.dispose);
    await session.requestCode('traveller@example.com');
    await session.verifyCode('123456');
    repository.loader = (_) async =>
        throw repository.failure(403, 'Account unavailable.');
    await session.refreshProfile();
    expect(session.profile, isNull);
    expect(await store.readToken(), isNull);
    await store.writeToken('expired-token');
    repository.loader = (_) async =>
        throw repository.failure(401, 'Please sign in again.');
    await session.restoreSession();
    expect(session.isSignedIn, isFalse);
    expect(await store.readToken(), isNull);
  });

  test('signing out while verification is pending discards and revokes the late server token', () async {
    final repository = FakeTouristRepository();
    final store = VillagerSessionStore(key: 'setu.tourist.access_token');
    final result = Completer<({String token, TouristProfile profile})>();
    repository.verifier = (_, _) => result.future;
    final session = testTouristProvider(
      repository: repository,
      sessionStore: store,
    );
    addTearDown(session.dispose);
    await session.requestCode('traveller@example.com');
    final verification = session.verifyCode('123456');
    session.signOut();
    result.complete((
      token: 'late-token',
      profile: const TouristProfile(email: 'traveller@example.com'),
    ));
    expect(await verification, contains('ended'));
    expect(session.profile, isNull);
    expect(await store.readToken(), isNull);
    expect(repository.revoked, contains('late-token'));
  });

  test('late profile save cannot restore the user after logout', () async {
    final repository = FakeTouristRepository();
    final session = testTouristProvider(repository: repository);
    addTearDown(session.dispose);
    await session.requestCode('traveller@example.com');
    await session.verifyCode('123456');
    final result = Completer<TouristProfile>();
    repository.saver = (_, _, _, _, _) => result.future;
    final saving = session.updateProfile(name: 'Mira', phone: '');
    session.signOut();
    result.complete(
      const TouristProfile(email: 'traveller@example.com', name: 'Mira'),
    );
    expect(await saving, contains('ended'));
    expect(session.profile, isNull);
  });
}
