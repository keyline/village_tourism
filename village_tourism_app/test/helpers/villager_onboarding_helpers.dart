import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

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
  await enterRequestField(tester, 'villager-name', name);
  await enterRequestField(
    tester,
    'villager-address',
    'Artisans Lane, near the village school',
  );
}

Future<void> selectVillagerVillage(
  WidgetTester tester, {
  String stateId = 'odisha',
  String village = 'Pipili',
}) async {
  await tapVisible(tester, find.byKey(ValueKey('villager-village-$stateId')));
  await tapVisible(tester, find.text(village).last);
}
