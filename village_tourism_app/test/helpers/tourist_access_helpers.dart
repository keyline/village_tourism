import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> enterEmail(
  WidgetTester tester, [
  String email = 'Traveller@Example.com',
]) async {
  await tester.enterText(find.byKey(const Key('tourist-email')), email);
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.text('Continue with email'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Continue with email'));
  await tester.pumpAndSettle();
}

Future<void> verifyEmail(WidgetTester tester) async {
  await tester.enterText(find.byKey(const Key('tourist-otp')), '123456');
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.text('Verify & continue'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Verify & continue'));
  await tester.pumpAndSettle();
}
