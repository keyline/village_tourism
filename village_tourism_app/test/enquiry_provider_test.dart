import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:setu/data/enquiry_repository.dart';
import 'package:setu/models/enquiry.dart';
import 'package:setu/providers/app_session_provider.dart';
import 'package:setu/providers/enquiry_provider.dart';
import 'package:setu/providers/villager_onboarding_provider.dart';

import 'helpers/fake_enquiry_repository.dart';
import 'helpers/fake_tourist_repository.dart';
import 'helpers/fake_villager_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'host replies ignore old inbox data and never restore a signed-out account',
    () async {
      final tourist = testTouristProvider(repository: FakeTouristRepository());
      final villager = VillagerOnboardingProvider(
        repository: FakeVillagerRepository(),
      );
      final session = AppSessionProvider(tourist, villager);
      final repository = FakeEnquiryRepository()..records.add(enquiryFixture());
      final staleInbox = Completer<EnquiryPage>();
      var first = true;
      repository.loader = (_, _, _) async {
        if (first) {
          first = false;
          return staleInbox.future;
        }
        return (
          items: repository.records.toList(),
          page: 1,
          lastPage: 1,
          total: 1,
        );
      };
      final provider = EnquiryProvider(session, repository);
      addTearDown(() {
        provider.dispose();
        session.dispose();
        tourist.dispose();
        villager.dispose();
      });
      await villager.requestCode('9000000003');
      await villager.verifyCode('123456');
      await Future<void>.delayed(Duration.zero);
      final saved = await provider.reply(1, 'You are welcome to visit.');
      staleInbox.complete((
        items: [enquiryFixture()],
        page: 1,
        lastPage: 1,
        total: 1,
      ));
      await Future<void>.delayed(Duration.zero);
      expect(provider.items.single.status, 'replied');
      expect(provider.items.single.reply!.message, 'You are welcome to visit.');

      final lateReply = Completer<Enquiry>();
      repository.replier = () => lateReply.future;
      final sending = provider.reply(1, 'You are welcome to visit.');
      final rejected = expectLater(sending, throwsStateError);
      session.signOut();
      lateReply.complete(saved);
      await rejected;
      expect(provider.items, isEmpty);
      expect(provider.total, 0);
      final sentCount = repository.replyRequests.length;
      await expectLater(provider.reply(1, 'A reply.'), throwsStateError);
      expect(repository.replyRequests, hasLength(sentCount));
    },
  );

  test(
    'saved enquiries reload from the repository after recreating the provider',
    () async {
      final tourists = FakeTouristRepository();
      final tourist = testTouristProvider(repository: tourists);
      final villager = VillagerOnboardingProvider(
        repository: FakeVillagerRepository(),
      );
      final session = AppSessionProvider(tourist, villager);
      final repository = FakeEnquiryRepository(
        identity: (token) => tourists.tokens[token]!,
      );
      var provider = EnquiryProvider(session, repository);
      addTearDown(() {
        provider.dispose();
        session.dispose();
        tourist.dispose();
        villager.dispose();
      });
      await tourist.requestCode('traveller@example.com');
      await tourist.verifyCode('123456');
      await Future<void>.delayed(Duration.zero);
      final saved = await provider.submit(
        module: 'tours',
        contentId: 7,
        name: 'Mira',
        phone: '',
        message: 'Please share details about the trail.',
        requestKey: 'a' * 32,
      );
      expect(provider.items.single.id, saved.id);
      provider.dispose();
      provider = EnquiryProvider(session, repository);
      await Future<void>.delayed(Duration.zero);
      expect(provider.items.single.id, saved.id);
      expect(repository.submittedKeys, hasLength(1));
      expect(provider.total, 1);
    },
  );

  test('sign-out clears private data and a late response cannot enter another account', () async {
    final tourists = FakeTouristRepository();
    final tourist = testTouristProvider(repository: tourists);
    final villager = VillagerOnboardingProvider(
      repository: FakeVillagerRepository(),
    );
    final session = AppSessionProvider(tourist, villager);
    final repository = FakeEnquiryRepository(
      identity: (token) => tourists.tokens[token]!,
    );
    final late = Completer<EnquiryPage>();
    repository.loader = (token, _, _) =>
        tourists.tokens[token] == 'first@example.com'
        ? late.future
        : Future.value((items: <Enquiry>[], page: 1, lastPage: 1, total: 0));
    final provider = EnquiryProvider(session, repository);
    addTearDown(() {
      provider.dispose();
      session.dispose();
      tourist.dispose();
      villager.dispose();
    });
    await tourist.requestCode('first@example.com');
    await tourist.verifyCode('123456');
    await Future<void>.delayed(Duration.zero);
    expect(provider.isLoading, isTrue);
    tourist.signOut();
    expect(provider.items, isEmpty);
    expect(provider.total, 0);
    await tourist.requestCode('second@example.com');
    await tourist.verifyCode('123456');
    await Future<void>.delayed(Duration.zero);
    late.complete((
      items: [enquiryFixture(email: 'first@example.com')],
      page: 1,
      lastPage: 1,
      total: 1,
    ));
    await Future<void>.delayed(Duration.zero);
    expect(provider.items, isEmpty);
    expect(provider.total, 0);
    expect(provider.isLoading, isFalse);
  });

  test(
    'pagination appends records once and a refresh replaces the inbox',
    () async {
      final tourists = FakeTouristRepository();
      final tourist = testTouristProvider(repository: tourists);
      final villager = VillagerOnboardingProvider(
        repository: FakeVillagerRepository(),
      );
      final session = AppSessionProvider(tourist, villager);
      final repository = FakeEnquiryRepository(
        identity: (token) => tourists.tokens[token]!,
      );
      repository.records.addAll(
        List.generate(21, (index) => enquiryFixture(id: index + 1)),
      );
      final provider = EnquiryProvider(session, repository);
      addTearDown(() {
        provider.dispose();
        session.dispose();
        tourist.dispose();
        villager.dispose();
      });
      await tourist.requestCode('traveller@example.com');
      await tourist.verifyCode('123456');
      await Future<void>.delayed(Duration.zero);
      expect(provider.items, hasLength(20));
      expect(provider.hasMore, isTrue);
      await provider.load();
      expect(provider.items, hasLength(21));
      expect(provider.hasMore, isFalse);
      repository.records.removeLast();
      await provider.load(refresh: true);
      expect(provider.items, hasLength(20));
      expect(provider.total, 20);
    },
  );

  test(
    'a late inbox response cannot overwrite a successfully sent enquiry',
    () async {
      final tourists = FakeTouristRepository();
      final tourist = testTouristProvider(repository: tourists);
      final villager = VillagerOnboardingProvider(
        repository: FakeVillagerRepository(),
      );
      final session = AppSessionProvider(tourist, villager);
      final repository = FakeEnquiryRepository(
        identity: (token) => tourists.tokens[token]!,
      );
      repository.records.add(enquiryFixture());
      final late = Completer<EnquiryPage>();
      var firstRequest = true;
      repository.loader = (_, _, _) {
        if (firstRequest) {
          firstRequest = false;
          return late.future;
        }
        return Future.value((
          items: repository.records.reversed.toList(),
          page: 1,
          lastPage: 1,
          total: repository.records.length,
        ));
      };
      final provider = EnquiryProvider(session, repository);
      addTearDown(() {
        provider.dispose();
        session.dispose();
        tourist.dispose();
        villager.dispose();
      });
      await tourist.requestCode('traveller@example.com');
      await tourist.verifyCode('123456');
      await Future<void>.delayed(Duration.zero);
      final saved = await provider.submit(
        module: 'tours',
        contentId: 7,
        name: 'Mira',
        phone: '',
        message: 'Please share details about the trail.',
        requestKey: 'a' * 32,
      );
      late.complete((
        items: [enquiryFixture()],
        page: 1,
        lastPage: 1,
        total: 1,
      ));
      await Future<void>.delayed(Duration.zero);
      expect(provider.items.map((item) => item.id), [saved.id, 1]);
      expect(provider.total, 2);
    },
  );

  test(
    'expired enquiry authentication clears the local account and inbox',
    () async {
      final tourists = FakeTouristRepository();
      final tourist = testTouristProvider(repository: tourists);
      final villager = VillagerOnboardingProvider(
        repository: FakeVillagerRepository(),
      );
      final session = AppSessionProvider(tourist, villager);
      final repository = FakeEnquiryRepository(
        identity: (token) => tourists.tokens[token]!,
      );
      repository.loader = (_, _, _) async =>
          throw repository.failure(401, 'Please sign in again.');
      final provider = EnquiryProvider(session, repository);
      addTearDown(() {
        provider.dispose();
        session.dispose();
        tourist.dispose();
        villager.dispose();
      });
      await tourist.requestCode('traveller@example.com');
      await tourist.verifyCode('123456');
      await Future<void>.delayed(Duration.zero);
      expect(tourist.isSignedIn, isFalse);
      expect(provider.items, isEmpty);
    },
  );
}
