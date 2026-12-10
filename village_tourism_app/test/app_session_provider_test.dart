import 'helpers/fake_tourist_repository.dart';
import 'helpers/fake_villager_repository.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:setu/data/demo_villager_accounts.dart';
import 'package:setu/providers/app_session_provider.dart';
import 'package:setu/providers/tourist_session_provider.dart';
import 'package:setu/providers/villager_onboarding_provider.dart';

void main() async {
  late TouristSessionProvider tourist;
  late VillagerOnboardingProvider villager;
  late AppSessionProvider session;
  setUp(() async {
    tourist = testTouristProvider();
    villager = testVillagerProvider(
      initialApplications: demoVillagerApplications,
    );
    session = AppSessionProvider(tourist, villager);
  });
  tearDown(() async {
    session.dispose();
    tourist.dispose();
    villager.dispose();
  });

  test(
    'requesting OTP keeps guest access until verification succeeds',
    () async {
      await tourist.requestCode('visitor@example.com');
      await villager.requestCode('9000000003');
      expect(session.role, AppRole.guest);
      expect(await villager.verifyCode('000000'), isNotNull);
      expect(session.role, AppRole.guest);
      expect(await tourist.verifyCode('123456'), isNull);
      expect(session.role, AppRole.tourist);
      expect(villager.hasPendingVerification, isFalse);
      expect(await villager.verifyCode('123456'), isNotNull);
    },
  );

  test('villager login clears tourist OTP and blocks tourist activation until sign-out', () async {
    await tourist.requestCode('visitor@example.com');
    await villager.requestCode('9000000003');
    await villager.verifyCode('123456');
    expect(session.role, AppRole.villager);
    expect(tourist.pendingEmail, isNull);
    await tourist.requestCode('visitor@example.com');
    expect(tourist.pendingEmail, isNull);
    expect(await tourist.verifyCode('123456'), isNotNull);
    expect(session.isVillager, isTrue);
    final application = villager.application;
    session.signOut();
    expect(session.role, AppRole.guest);
    expect(villager.hasVerifiedPhone, isFalse);
    await tourist.requestCode('visitor@example.com');
    await tourist.verifyCode('123456');
    expect(session.isTourist, isTrue);
    session.signOut();
    await villager.requestCode('9000000003');
    await villager.verifyCode('123456');
    expect(villager.application, same(application));
  });

  test(
    'tourist login blocks villager OTP and keeps the tourist profile active',
    () async {
      await tourist.requestCode('visitor@example.com');
      await tourist.verifyCode('123456');
      final profile = tourist.profile;
      await villager.requestCode('9000000001');
      expect(villager.hasPendingVerification, isFalse);
      expect(await villager.verifyCode('123456'), isNotNull);
      expect(villager.hasVerifiedPhone, isFalse);
      expect(tourist.profile, same(profile));
      session.signOut();
      expect(tourist.profile, isNull);
      await villager.requestCode('9000000001');
      await villager.verifyCode('123456');
      expect(session.role, AppRole.villager);
    },
  );
}
