import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:setu/navigator/app_routes.dart';

import 'tourist_action_helpers.dart';

Future<void> requestVillagerCode(
  WidgetTester tester, [
  String phone = '+91 98765 43210',
]) async {
  await enterRequestField(tester, 'villager-login-phone', phone);
  await tapVisible(tester, find.text('Continue with mobile'));
}

Future<void> submitVillagerCode(
  WidgetTester tester, [
  String code = '123456',
]) async {
  await enterRequestField(tester, 'villager-otp', code);
  await tapVisible(tester, find.text('Verify & continue'));
}

Future<void> signInVillager(
  WidgetTester tester, [
  String phone = '+91 98765 43210',
]) async {
  await requestVillagerCode(tester, phone);
  await submitVillagerCode(tester);
}

Future<void> fillVillagerDetails(
  WidgetTester tester, {
  String name = 'Sita',
}) async {
  await enterRequestField(tester, 'villager-first-name', name);
}

Future<void> selectVillagerVillage(
  WidgetTester tester, {
  String stateId = 'odisha',
  String village = 'Pipili',
}) async {
  await tapVisible(tester, find.byKey(const Key('villager-state')));
  await tapVisible(
    tester,
    find.text(stateId == 'odisha' ? 'Odisha' : 'Jharkhand').last,
  );
  await tapVisible(tester, find.byKey(const Key('villager-district')));
  await tapVisible(
    tester,
    find.text(stateId == 'odisha' ? 'Puri' : 'East Singhbhum').last,
  );
  await tapVisible(tester, find.byKey(const Key('villager-village')));
  await tapVisible(tester, find.text(village).last);
}

Future<void> openLegacyListingEditor(WidgetTester tester) async {
  final context = tester.element(find.text('Create listing').first);
  GoRouter.of(context).pushNamed(AppRoutes.villagerCreateListing);
  await tester.pumpAndSettle();
}
