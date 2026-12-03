import 'package:flutter_test/flutter_test.dart';
import 'package:setu/data/demo_villager_accounts.dart';
import 'package:setu/providers/app_session_provider.dart';
import 'package:setu/providers/tourist_session_provider.dart';
import 'package:setu/providers/villager_onboarding_provider.dart';

void main() {
  late TouristSessionProvider tourist;
  late VillagerOnboardingProvider villager;
  late AppSessionProvider session;
  setUp(() {
    tourist = TouristSessionProvider();
    villager = VillagerOnboardingProvider(
      initialApplications: demoVillagerApplications,
    );
    session = AppSessionProvider(tourist, villager);
  });
  tearDown(() {
    session.dispose();
    tourist.dispose();
    villager.dispose();
  });

  test('requesting OTP keeps guest access until verification succeeds', () {
    tourist.requestCode('visitor@example.com');
    villager.requestCode('9000000003');
    expect(session.role, AppRole.guest);
    expect(villager.verifyCode('000000'), isNotNull);
    expect(session.role, AppRole.guest);
    expect(tourist.verifyCode('123456'), isNull);
    expect(session.role, AppRole.tourist);
    expect(villager.hasPendingVerification, isFalse);
    expect(villager.verifyCode('123456'), isNotNull);
  });

  test('villager login clears tourist OTP and blocks tourist activation until sign-out', () {
    tourist.requestCode('visitor@example.com');
    villager.requestCode('9000000003');
    villager.verifyCode('123456');
    expect(session.role, AppRole.villager);
    expect(tourist.pendingEmail, isNull);
    tourist.requestCode('visitor@example.com');
    expect(tourist.pendingEmail, isNull);
    expect(tourist.verifyCode('123456'), isNotNull);
    expect(session.isVillager, isTrue);
    final application = villager.application;
    session.signOut();
    expect(session.role, AppRole.guest);
    expect(villager.hasVerifiedPhone, isFalse);
    tourist.requestCode('visitor@example.com');
    tourist.verifyCode('123456');
    expect(session.isTourist, isTrue);
    session.signOut();
    villager.requestCode('9000000003');
    villager.verifyCode('123456');
    expect(villager.application, same(application));
  });

  test(
    'tourist login blocks villager OTP and keeps the tourist profile active',
    () {
      tourist.requestCode('visitor@example.com');
      tourist.verifyCode('123456');
      final profile = tourist.profile;
      villager.requestCode('9000000001');
      expect(villager.hasPendingVerification, isFalse);
      expect(villager.verifyCode('123456'), isNotNull);
      expect(villager.hasVerifiedPhone, isFalse);
      expect(tourist.profile, same(profile));
      session.signOut();
      expect(tourist.profile, isNull);
      villager.requestCode('9000000001');
      villager.verifyCode('123456');
      expect(session.role, AppRole.villager);
    },
  );
}
