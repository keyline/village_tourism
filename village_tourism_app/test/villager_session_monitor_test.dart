import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:setu/models/villager_auth.dart';
import 'package:setu/providers/villager_onboarding_provider.dart';
import 'package:setu/widgets/villager_session_monitor.dart';

import 'helpers/fake_villager_repository.dart';

void main() {
  testWidgets(
    'an approved workspace session is checked while active and pauses in the background',
    (tester) async {
      final repository = FakeVillagerRepository();
      final provider = testVillagerProvider(repository: repository);
      addTearDown(provider.dispose);
      await provider.requestCode('9000000003');
      await provider.verifyCode('123456');
      var checks = 0;
      repository.sessionLoader = (phone) async {
        checks++;
        return VillagerSession(
          phone: phone,
          application: repository.applications[phone],
        );
      };
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpWidget(
        ChangeNotifierProvider<VillagerOnboardingProvider>.value(
          value: provider,
          child: const VillagerSessionMonitor(child: SizedBox()),
        ),
      );
      await tester.pump(const Duration(seconds: 30));
      expect(checks, 1);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump(const Duration(seconds: 30));
      expect(checks, 1);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(checks, 2);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 30));
      expect(checks, 2);
    },
  );

  testWidgets('a revoked session clears villager access at the next check', (
    tester,
  ) async {
    final repository = FakeVillagerRepository();
    final provider = testVillagerProvider(repository: repository);
    addTearDown(provider.dispose);
    await provider.requestCode('9000000003');
    await provider.verifyCode('123456');
    repository.sessionLoader = (_) async => throw DioException(
      requestOptions: RequestOptions(),
      response: Response(requestOptions: RequestOptions(), statusCode: 401),
    );
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpWidget(
      ChangeNotifierProvider<VillagerOnboardingProvider>.value(
        value: provider,
        child: const VillagerSessionMonitor(child: SizedBox()),
      ),
    );
    await tester.pump(const Duration(seconds: 30));
    expect(provider.hasVerifiedPhone, isFalse);
    expect(provider.isApproved, isFalse);
    await tester.pumpWidget(const SizedBox());
  });
}
