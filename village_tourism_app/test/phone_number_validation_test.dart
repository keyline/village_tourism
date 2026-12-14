import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setu/models/villager_content.dart';
import 'package:setu/models/villager_registration.dart';
import 'package:setu/screens/villager_content/content_form_field.dart';
import 'package:setu/service/phone_number.dart';

void main() {
  test(
    'general phone numbers accept one formatted number and country codes',
    () {
      for (final phone in [
        '',
        '1234567',
        '+123456789012345',
        '9876543210',
        '+91 98765 43210',
        '+44 (20) 1234-5678',
        '(020) 1234-5678',
      ]) {
        expect(PhoneNumber.validate(phone), isNull, reason: phone);
      }
      for (final phone in [
        '123456',
        '1234567890123456',
        '------',
        'abc9876543210',
        '9876543210,9123456789',
        '9876543210/9123456789',
        '9876543210;9123456789',
        '9876543210 9123456789',
        '98765+43210',
        '++919876543210',
        '+44 (20 1234-5678',
        '9876543210 ext 2',
      ]) {
        expect(PhoneNumber.validate(phone), isNotNull, reason: phone);
      }
    },
  );

  test('villager identity still requires a 10 digit Indian mobile', () {
    for (final phone in ['9876543210', '+91 98765 43210']) {
      expect(VillagerRegistration.validatePhone(phone), isNull);
    }
    for (final phone in [
      '1234567890',
      '+44 7700 900123',
      '(9876543210',
      '9876543210,9123456789',
      '987654321',
      '98765432101',
    ]) {
      expect(VillagerRegistration.validatePhone(phone), isNotNull);
    }
  });

  Future<bool> validateField(
    WidgetTester tester,
    ContentField field,
    String input,
  ) async {
    final form = GlobalKey<FormState>();
    final controller = TextEditingController(text: input);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Form(
              key: form,
              child: ContentFormField(
                field: field,
                controller: controller,
                value: input,
                onChanged: (_) {},
              ),
            ),
          ),
        ),
      ),
    );
    final valid = form.currentState!.validate();
    await tester.pump();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    controller.dispose();
    return valid;
  }

  const phoneField = ContentField(
    name: 'contact_number',
    label: 'Contact number',
    kind: 'phone',
    required: true,
    maxLength: 30,
  );
  testWidgets('listing phone fields block invalid contacts before submission', (
    tester,
  ) async {
    for (final phone in [
      'abc',
      '123456',
      '1234567890123456',
      '9876543210/9123456789',
      '9876543210,9123456789',
      '',
    ]) {
      expect(
        await validateField(tester, phoneField, phone),
        isFalse,
        reason: phone,
      );
    }
    expect(
      await validateField(tester, phoneField, '+44 (20) 1234-5678'),
      isTrue,
    );
  });
  testWidgets('optional event phone may remain blank', (tester) async {
    expect(
      await validateField(
        tester,
        const ContentField(
          name: 'contact_number',
          label: 'Contact number',
          kind: 'phone',
          maxLength: 25,
        ),
        '',
      ),
      isTrue,
    );
  });
  const contacts = ContentField(
    name: 'contact_numbers',
    label: 'Contact numbers',
    kind: 'contacts',
  );
  testWidgets(
    'stay contacts validate every line, duplicates and the ten number limit',
    (tester) async {
      final newline = String.fromCharCode(10);
      for (final input in [
        ['9876543210', 'bad'].join(newline),
        ['9876543210', '123456'].join(newline),
        '9876543210,9123456789',
        ['9876543210', '9876543210'].join(newline),
        List.generate(
          11,
          (i) => '98765432${i.toString().padLeft(2, '0')}',
        ).join(newline),
      ]) {
        expect(
          await validateField(tester, contacts, input),
          isFalse,
          reason: input,
        );
      }
      expect(
        await validateField(
          tester,
          contacts,
          ['9876543210', '+44 (20) 1234-5678'].join(newline),
        ),
        isTrue,
      );
      expect(await validateField(tester, contacts, ''), isTrue);
    },
  );
}
