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
  name: name,
  phone: phone,
  address: address,
  village: village,
);

void main() {
  late DateTime now;
  late VillagerOnboardingProvider provider;
  setUp(() {
    now = DateTime(2026, 12, 3, 10);
    provider = VillagerOnboardingProvider(
      now: () => now,
      initialApplications: demoVillagerApplications,
    );
  });
  tearDown(() => provider.dispose());

  void signIn([String phone = '9876543210']) {
    expect(provider.requestCode(phone), isNull);
    expect(provider.verifyCode('123456'), isNull);
  }

  test('only valid mobile numbers can request verification', () {
    expect(provider.verifyCode('123456'), isNotNull);
    for (final phone in [
      '',
      'abc9876543210',
      '1234567890',
      '987654321',
      '98765432101',
    ]) {
      expect(provider.requestCode(phone), isNotNull);
      expect(provider.hasPendingVerification, isFalse);
    }
    for (final phone in [
      '9876543210',
      '+91 98765 43210',
      '919876543210',
      '(98765) 43210',
    ]) {
      expect(provider.requestCode(phone), isNull);
      expect(provider.pendingPhone, '9876543210');
    }
  });

  test('verification does not expose or create an application before OTP', () {
    provider.requestCode('9000000001');
    expect(provider.application, isNull);
    expect(provider.draft, isNull);
    expect(provider.verifyCode('123'), isNotNull);
    expect(provider.verifyCode('000000'), contains('Incorrect'));
    expect(provider.hasVerifiedPhone, isFalse);
    expect(provider.verifyCode('123456'), isNull);
    expect(provider.application!.registration.name, 'Sita');
    expect(provider.application!.status, VillagerApprovalStatus.pending);
    expect(provider.verifyCode('123456'), isNotNull);
    expect(provider.requestCode('9000000002'), isNotNull);
    provider.signOut();
    signIn();
    expect(provider.application, isNull);
    expect(provider.verifiedPhone, '9876543210');
  });

  test('OTP cooldown survives account changes, expires and can be resent', () {
    provider.requestCode('9876543210');
    expect(provider.resendSeconds, 30);
    expect(provider.resendCode(), isFalse);
    now = now.add(const Duration(seconds: 10));
    provider.requestCode('9123456789');
    provider.requestCode('+91 98765 43210');
    expect(provider.resendSeconds, 20);
    provider.signOut();
    provider.requestCode('9876543210');
    expect(provider.resendSeconds, 20);
    now = now.add(const Duration(seconds: 290));
    expect(provider.codeExpired, isTrue);
    expect(provider.verifyCode('123456'), contains('expired'));
    expect(provider.resendCode(), isTrue);
    expect(provider.resendSeconds, 30);
    expect(provider.codeExpired, isFalse);
  });

  test('registration requires verified ownership, complete details and a known village', () {
    expect(provider.submitRegistration(registration()), isNotNull);
    signIn();
    for (final invalid in [
      registration(name: ' '),
      registration(address: 'short'),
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
      expect(provider.submitRegistration(invalid), isNotNull);
      expect(provider.application, isNull);
    }
    expect(provider.submitRegistration(registration()), isNull);
    expect(provider.application!.registration.name, 'Sita');
    expect(provider.application!.registration.phone, '9876543210');
    expect(
      provider.application!.registration.address,
      'Artisans Lane, near village school, Pipili',
    );
    expect(provider.application!.status, VillagerApprovalStatus.pending);
    final original = provider.application;
    expect(
      provider.submitRegistration(registration(name: 'Changed')),
      isNotNull,
    );
    expect(provider.application, same(original));
  });

  test(
    'switching accounts preserves each application and requires fresh OTP',
    () {
      signIn('9000000001');
      final pending = provider.application;
      provider.signOut();
      expect(provider.application, isNull);
      expect(provider.draft, isNull);
      expect(provider.verifiedPhone, isNull);
      provider.requestCode('9000000002');
      expect(provider.application, isNull);
      provider.verifyCode('123456');
      expect(provider.application!.registration.name, 'Manoj');
      expect(provider.application!.status, VillagerApprovalStatus.rejected);
      provider.signOut();
      signIn();
      expect(provider.application, isNull);
      provider.submitRegistration(
        registration(name: 'New account', village: amadubiVillage),
      );
      final newAccount = provider.application;
      provider.signOut();
      signIn('9000000001');
      expect(provider.application, same(pending));
      provider.signOut();
      signIn();
      expect(provider.application, same(newAccount));
    },
  );

  test('rejected account resubmission returns to review without altering other accounts', () {
    signIn('9000000002');
    expect(
      provider.submitRegistration(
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
    signIn('9000000001');
    expect(provider.application!.registration.name, 'Sita');
    final restarted = VillagerOnboardingProvider();
    addTearDown(restarted.dispose);
    expect(restarted.application, isNull);
    expect(restarted.hasVerifiedPhone, isFalse);
  });
}
