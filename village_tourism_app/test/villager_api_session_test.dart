import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setu/models/villager_application.dart';
import 'package:setu/models/villager_auth.dart';
import 'package:setu/providers/app_session_provider.dart';
import 'package:setu/providers/tourist_session_provider.dart';
import 'package:setu/providers/villager_onboarding_provider.dart';

import 'helpers/fake_villager_repository.dart';

void main() {
  late FakeVillagerRepository repository;
  late VillagerOnboardingProvider provider;
  setUp(() {
    repository = FakeVillagerRepository();
    provider = testVillagerProvider(repository: repository);
  });
  tearDown(() => provider.dispose());

  Future<void> signIn() async {
    await provider.requestCode('9000000001');
    expect(await provider.verifyCode('123456'), isNull);
  }

  test('admin approval updates the active role and grants workspace access only after refresh', () async {
    final tourist = TouristSessionProvider();
    final session = AppSessionProvider(tourist, provider);
    addTearDown(session.dispose);
    addTearDown(tourist.dispose);
    await signIn();
    expect(session.isVillager, isTrue);
    expect(provider.isApproved, isFalse);
    final pending = repository.applications['9000000001']!;
    repository.applications['9000000001'] = VillagerApplication(
      registration: pending.registration,
      submittedAt: pending.submittedAt,
      status: VillagerApprovalStatus.approved,
    );
    expect(provider.isApproved, isFalse);
    expect(await provider.refreshStatus(), isNull);
    expect(provider.isApproved, isTrue);
  });

  test('network failure preserves the application, while expired authentication clears it', () async {
    await signIn();
    final original = provider.application;
    repository.sessionLoader = (_) async =>
        throw DioException(requestOptions: RequestOptions());
    expect(await provider.refreshStatus(), contains('connection'));
    expect(provider.application, same(original));
    repository.sessionLoader = (_) async => throw DioException(
      requestOptions: RequestOptions(),
      response: Response(
        requestOptions: RequestOptions(),
        statusCode: 401,
        data: {'message': 'Please sign in again.'},
      ),
    );
    expect(await provider.refreshStatus(), 'Please sign in again.');
    expect(provider.hasVerifiedPhone, isFalse);
    expect(provider.application, isNull);
  });

  test(
    'a late OTP response cannot restore an account after sign out',
    () async {
      final pending = Completer<({String token, VillagerSession session})>();
      repository.verificationLoader = (_, _) => pending.future;
      await provider.requestCode('9000000001');
      final verification = provider.verifyCode('123456');
      expect(provider.isBusy, isTrue);
      provider.signOut();
      pending.complete((
        token: 'old-token',
        session: VillagerSession(
          phone: '9000000001',
          application: repository.applications['9000000001'],
        ),
      ));
      expect(await verification, isNotNull);
      expect(provider.hasVerifiedPhone, isFalse);
      expect(repository.revokedTokens, contains('old-token'));
    },
  );
}
