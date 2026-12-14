import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:setu/models/villager_content.dart';
import 'package:setu/screens/villager_content/content_form_field.dart';
import 'package:setu/theme/app_theme.dart';

void main() {
  test('description fields read optional word limits from API metadata', () {
    final field = ContentField.fromJson({
      'name': 'short_description',
      'label': 'Short description',
      'kind': 'textarea',
      'required': true,
      'max_length': 500,
      'max_words': 50,
      'options': [],
      'when': {},
    });
    expect(field.maxWords, 50);
    expect(field.maxLength, 500);
    final olderField = ContentField.fromJson({
      'name': 'name',
      'label': 'Name',
      'kind': 'text',
      'required': true,
      'max_length': 150,
      'options': [],
      'when': {},
    });
    expect(olderField.maxWords, isNull);
  });

  for (final scenario in [
    (
      name: 'short_description',
      label: 'Short description',
      limit: 50,
      chars: 500,
    ),
    (name: 'description', label: 'Description', limit: 500, chars: 10000),
  ]) {
    testWidgets(
      '${scenario.name} shows live counts and validates boundaries without truncating',
      (tester) async {
        final controller = TextEditingController();
        addTearDown(controller.dispose);
        final form = GlobalKey<FormState>();
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: Form(
                key: form,
                child: ContentFormField(
                  field: ContentField(
                    name: scenario.name,
                    label: scenario.label,
                    kind: 'textarea',
                    required: true,
                    maxLength: scenario.chars,
                    maxWords: scenario.limit,
                  ),
                  controller: controller,
                  value: '',
                  onChanged: (_) {},
                ),
              ),
            ),
          ),
        );
        expect(find.text('0 / ${scenario.limit} words'), findsOneWidget);
        expect(form.currentState!.validate(), isFalse);
        await tester.pump();
        expect(
          find.text('Enter ${scenario.label.toLowerCase()}.'),
          findsOneWidget,
        );
        final boundary = List.filled(scenario.limit, 'word').join(' ');
        await tester.enterText(find.byType(TextFormField), boundary);
        await tester.pump();
        expect(
          find.text('${scenario.limit} / ${scenario.limit} words'),
          findsOneWidget,
        );
        expect(form.currentState!.validate(), isTrue);
        final overflow = '$boundary extra';
        await tester.enterText(find.byType(TextFormField), overflow);
        await tester.pump();
        expect(controller.text, overflow);
        expect(
          find.text('${scenario.limit + 1} / ${scenario.limit} words'),
          findsOneWidget,
        );
        expect(
          find.text('Use at most ${scenario.limit} words.'),
          findsOneWidget,
        );
        expect(form.currentState!.validate(), isFalse);
        await tester.enterText(find.byType(TextFormField), boundary);
        await tester.pump();
        expect(form.currentState!.validate(), isTrue);
        expect(find.text('Use at most ${scenario.limit} words.'), findsNothing);
        await tester.enterText(
          find.byType(TextFormField),
          List.filled(scenario.chars + 1, 'a').join(),
        );
        await tester.pump();
        expect(find.text('1 / ${scenario.limit} words'), findsOneWidget);
        expect(form.currentState!.validate(), isFalse);
        expect(
          find.text('Use at most ${scenario.chars} characters.'),
          findsOneWidget,
        );
      },
    );
  }

  testWidgets(
    'existing Unicode text counts whitespace consistently and updates when replaced',
    (tester) async {
      final controller = TextEditingController(
        text: '  ???\t?????\nheritage\u00a0craft\u2003local\u0085makers\ufefftoday  ',
      );
      addTearDown(controller.dispose);
      final form = GlobalKey<FormState>();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Form(
              key: form,
              child: ContentFormField(
                field: const ContentField(
                  name: 'description',
                  label: 'Description',
                  kind: 'textarea',
                  maxWords: 6,
                ),
                controller: controller,
                value: controller.text,
                onChanged: (_) {},
              ),
            ),
          ),
        ),
      );
      expect(find.text('7 / 6 words'), findsOneWidget);
      expect(form.currentState!.validate(), isFalse);
      await tester.pump();
      controller.text = "Village-based maker's trail.";
      await tester.pump();
      expect(find.text('3 / 6 words'), findsOneWidget);
      expect(form.currentState!.validate(), isTrue);
    },
  );

  testWidgets('word counts fit narrow screens with large text', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final controller = TextEditingController(
      text: List.filled(51, 'word').join(' '),
    );
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: Scaffold(
          body: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: ContentFormField(
                field: const ContentField(
                  name: 'short_description',
                  label: 'Short description',
                  kind: 'textarea',
                  maxWords: 50,
                  maxLength: 500,
                ),
                controller: controller,
                value: controller.text,
                onChanged: (_) {},
              ),
            ),
          ),
        ),
      ),
    );
    expect(find.text('51 / 50 words'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
