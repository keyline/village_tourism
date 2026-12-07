import 'helpers/fake_villager_repository.dart';

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:setu/data/demo_locations.dart';
import 'package:setu/data/demo_villager_accounts.dart';
import 'package:setu/models/village.dart';
import 'package:setu/models/villager_application.dart';
import 'package:setu/models/villager_registration.dart';
import 'package:setu/providers/villager_onboarding_provider.dart';

VillagerRegistration registration({
  String name = ' Sita ',
  String phone = '+91 98765 43210',
  String address = ' Artisans Lane, near village school, Pipili ',
  Village village = pipiliVillage,
}) => VillagerRegistration(
  firstName: name,
  phone: phone,
  address: address,
  village: village,
  villagerType: 'Others',
  otherType: 'Local artisan',
);

void main() async {
  late DateTime now;
  late VillagerOnboardingProvider provider;
  setUp(() async {
    now = DateTime(2026, 12, 3, 10);
    provider = testVillagerProvider(
      now: () => now,
      availableVillages: () => tourismVillages,
      initialApplications: demoVillagerApplications,
    );
  });
  tearDown(() => provider.dispose());

  Future<void> signIn([String phone = '9876543210']) async {
    expect(await provider.requestCode(phone), isNull);
    expect(await provider.verifyCode('123456'), isNull);
  }

  test(
    'logout during submission cannot restore the old registration',
    () async {
      final repository = FakeVillagerRepository();
      final pending = Completer<VillagerApplication>();
      repository.submissionLoader = (_, _, _) => pending.future;
      final session = testVillagerProvider(
        repository: repository,
        availableVillages: () => tourismVillages,
      );
      addTearDown(session.dispose);
      await session.requestCode('9876543210');
      await session.verifyCode('123456');
      final saving = session.submitRegistration(registration());
      expect(session.isBusy, isTrue);
      session.signOut();
      pending.complete(
        VillagerApplication(registration: registration(), submittedAt: now),
      );
      expect(await saving, contains('session has ended'));
      expect(session.application, isNull);
      expect(session.hasVerifiedPhone, isFalse);
    },
  );

  test(
    'name-only registration does not depend on type or location options',
    () async {
      await signIn();
      expect(
        await provider.submitRegistration(
          const VillagerRegistration(
            firstName: 'Sita',
            phone: '9876543210',
            email: 'invalid',
          ),
        ),
        contains('valid email'),
      );
      expect(
        await provider.submitRegistration(
          const VillagerRegistration(firstName: 'Sita', phone: '9876543210'),
        ),
        isNull,
      );
      expect(provider.application!.registration.village, isNull);
    },
  );

  test('only valid mobile numbers can request verification', () async {
    expect(await provider.verifyCode('123456'), isNotNull);
    for (final phone in [
      '',
      'abc9876543210',
      '1234567890',
      '987654321',
      '98765432101',
    ]) {
      expect(await provider.requestCode(phone), isNotNull);
      expect(provider.hasPendingVerification, isFalse);
    }
    for (final phone in [
      '9876543210',
      '+91 98765 43210',
      '919876543210',
      '(98765) 43210',
    ]) {
      expect(await provider.requestCode(phone), isNull);
      expect(provider.pendingPhone, '9876543210');
    }
  });

  test(
    'verification does not expose or create an application before OTP',
    () async {
      await provider.requestCode('9000000001');
      expect(provider.application, isNull);
      expect(provider.draft, isNull);
      expect(await provider.verifyCode('123'), isNotNull);
      expect(await provider.verifyCode('000000'), contains('Incorrect'));
      expect(provider.hasVerifiedPhone, isFalse);
      expect(await provider.verifyCode('123456'), isNull);
      expect(provider.application!.registration.name, 'Sita');
      expect(provider.application!.status, VillagerApprovalStatus.pending);
      expect(await provider.verifyCode('123456'), isNotNull);
      expect(await provider.requestCode('9000000002'), isNotNull);
      provider.signOut();
      await signIn();
      expect(provider.application, isNull);
      expect(provider.verifiedPhone, '9876543210');
    },
  );

  test(
    'OTP cooldown survives account changes, expires and can be resent',
    () async {
      await provider.requestCode('9876543210');
      expect(provider.resendSeconds, 30);
      expect(await provider.resendCode(), isFalse);
      now = now.add(const Duration(seconds: 10));
      await provider.requestCode('9123456789');
      await provider.requestCode('+91 98765 43210');
      expect(provider.resendSeconds, 20);
      provider.signOut();
      await provider.requestCode('9876543210');
      expect(provider.resendSeconds, 20);
      now = now.add(const Duration(seconds: 290));
      expect(provider.codeExpired, isTrue);
      expect(await provider.verifyCode('123456'), contains('expired'));
      expect(await provider.resendCode(), isTrue);
      expect(provider.resendSeconds, 30);
      expect(provider.codeExpired, isFalse);
    },
  );

  test('registration requires verified ownership, complete details and a known village', () async {
    expect(await provider.submitRegistration(registration()), isNotNull);
    await signIn();
    for (final invalid in [
      registration(name: ' '),
      registration(name: 'a' * 41),
      registration(phone: ''),
      registration(phone: '9123456789'),
      registration(
        village: const Village(
          id: 'missing',
          name: 'Unknown',
          state: odishaState,
          image: '',
          description: '',
        ),
      ),
      registration(
        village: const Village(
          id: 'odisha-pipili',
          name: 'Pipili',
          state: jharkhandState,
          image: '',
          description: '',
        ),
      ),
    ]) {
      expect(await provider.submitRegistration(invalid), isNotNull);
      expect(provider.application, isNull);
    }
    expect(await provider.submitRegistration(registration()), isNull);
    expect(provider.application!.registration.name, 'Sita');
    expect(provider.application!.registration.phone, '9876543210');
    expect(
      provider.application!.registration.address,
      'Artisans Lane, near village school, Pipili',
    );
    expect(provider.application!.status, VillagerApprovalStatus.pending);
    final original = provider.application;
    expect(
      await provider.submitRegistration(registration(name: 'Changed')),
      isNotNull,
    );
    expect(provider.application, same(original));
  });

  test(
    'switching accounts preserves each application and requires fresh OTP',
    () async {
      await signIn('9000000001');
      final pending = provider.application;
      provider.signOut();
      expect(provider.application, isNull);
      expect(provider.draft, isNull);
      expect(provider.verifiedPhone, isNull);
      await provider.requestCode('9000000002');
      expect(provider.application, isNull);
      await provider.verifyCode('123456');
      expect(provider.application!.registration.name, 'Manoj');
      expect(provider.application!.status, VillagerApprovalStatus.rejected);
      provider.signOut();
      await signIn();
      expect(provider.application, isNull);
      await provider.submitRegistration(
        registration(name: 'New account', village: amadubiVillage),
      );
      final newAccount = provider.application;
      provider.signOut();
      await signIn('9000000001');
      expect(provider.application, same(pending));
      provider.signOut();
      await signIn();
      expect(provider.application, same(newAccount));
    },
  );

  test('rejected account resubmission returns to review without altering other accounts', () async {
    await signIn('9000000002');
    expect(
      await provider.submitRegistration(
        registration(
          phone: '9000000002',
          name: 'Manoj',
          address: 'Updated address near Amadubi village school',
          village: amadubiVillage,
        ),
      ),
      isNull,
    );
    expect(provider.application!.status, VillagerApprovalStatus.pending);
    expect(provider.application!.rejectionReason, isEmpty);
    provider.signOut();
    await signIn('9000000001');
    expect(provider.application!.registration.name, 'Sita');
    final restarted = testVillagerProvider();
    addTearDown(restarted.dispose);
    expect(restarted.application, isNull);
    expect(restarted.hasVerifiedPhone, isFalse);
  });
}
