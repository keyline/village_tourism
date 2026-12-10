import 'helpers/fake_tourist_repository.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:setu/models/tourist_profile.dart';
import 'package:setu/providers/tourist_session_provider.dart';

void main() async {
  test('email is required and optional profile fields validate without forcing a phone', () async {
    for (final email in [
      '',
      'no-email',
      'a@',
      'a@@b.com',
      'a@b..com',
      'a b@example.com',
    ]) {
      expect(TouristProfile.validateEmail(email), isNotNull);
    }
    expect(
      TouristProfile.validateEmail('  traveller+trip@example.co.in  '),
      isNull,
    );
    expect(TouristProfile.validateName(''), isNull);
    expect(TouristProfile.validateName('a' * 81), isNotNull);
    expect(TouristProfile.validatePhone(''), isNull);
    expect(TouristProfile.validatePhone('+91 98765 43210'), isNull);
    expect(TouristProfile.validatePhone('+44 (20) 1234-5678'), isNull);
    for (final phone in ['abc', '123', '1234567890123456', '123+456789']) {
      expect(TouristProfile.validatePhone(phone), isNotNull);
    }
  });

  test(
    'request and verification validate input and normalize the email',
    () async {
      final session = testTouristProvider();
      addTearDown(session.dispose);
      expect(session.isSignedIn, isFalse);
      expect(await session.requestCode('invalid'), isNotNull);
      expect(session.pendingEmail, isNull);
      expect(await session.verifyCode('123456'), isNotNull);
      expect(await session.requestCode(' Traveller@Example.com '), isNull);
      expect(session.pendingEmail, 'traveller@example.com');
      expect(await session.verifyCode('123'), isNotNull);
      expect(await session.verifyCode('000000'), contains('Incorrect'));
      expect(session.profile, isNull);
      expect(await session.verifyCode('123456'), isNull);
      expect(session.isSignedIn, isTrue);
      expect(session.profile!.email, 'traveller@example.com');
      expect(session.profile!.displayName, 'Traveller');
      expect(session.profile!.phone, isEmpty);
      expect(session.pendingEmail, isNull);
      expect(await session.verifyCode('123456'), isNotNull);
      expect(await session.resendCode(), isFalse);
      expect(await session.requestCode('other@example.com'), isNotNull);
    },
  );

  test(
    'resend cooldown cannot be reset by returning to the same email',
    () async {
      var now = DateTime(2026, 12, 3, 10);
      final session = testTouristProvider(now: () => now);
      addTearDown(session.dispose);
      await session.requestCode('traveller@example.com');
      expect(session.resendSeconds, 30);
      expect(await session.resendCode(), isFalse);
      now = now.add(const Duration(seconds: 10));
      await session.requestCode('Traveller@Example.com');
      expect(session.resendSeconds, 20);
      now = now.add(const Duration(seconds: 20));
      expect(session.resendSeconds, 0);
      expect(await session.resendCode(), isTrue);
      expect(session.resendSeconds, 30);
    },
  );

  test('expired codes are rejected and a refreshed code can verify', () async {
    var now = DateTime(2026, 12, 3, 10);
    final session = testTouristProvider(now: () => now);
    addTearDown(session.dispose);
    await session.requestCode('traveller@example.com');
    now = now.add(TouristSessionProvider.codeLifetime);
    expect(session.codeExpired, isTrue);
    expect(await session.verifyCode('123456'), contains('expired'));
    expect(session.isSignedIn, isFalse);
    expect(await session.resendCode(), isTrue);
    expect(session.codeExpired, isFalse);
    expect(await session.verifyCode('123456'), isNull);
  });

  test('editing preserves email, validates input and signing out clears the demo session', () async {
    final session = testTouristProvider();
    addTearDown(session.dispose);
    expect(await session.updateProfile(name: 'Arun', phone: ''), isNotNull);
    await session.requestCode('traveller@example.com');
    await session.verifyCode('123456');
    expect(
      await session.updateProfile(name: ' Arun ', phone: ' +91 98765 43210 '),
      isNull,
    );
    expect(session.profile!.name, 'Arun');
    expect(session.profile!.email, 'traveller@example.com');
    expect(
      await session.updateProfile(name: 'Changed', phone: 'invalid'),
      isNotNull,
    );
    expect(session.profile!.name, 'Arun');
    expect(await session.updateProfile(name: '', phone: ''), isNull);
    expect(session.profile!.displayName, 'Traveller');
    session.signOut();
    expect(session.profile, isNull);
    expect(session.pendingEmail, isNull);
    expect(session.isSignedIn, isFalse);
    expect(await session.verifyCode('123456'), isNotNull);
    expect(testTouristProvider().profile, isNull);
  });
}
