import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setu/models/villager_content.dart';
import 'package:setu/screens/villager_content/content_editor_values.dart';
import 'package:setu/screens/villager_content/rich_description_controller.dart';
import 'package:setu/screens/villager_content/rich_description_form_field.dart';
import 'package:setu/theme/app_theme.dart';
import 'package:setu/widgets/listing_description.dart';

void main() {
  test(
    'plain existing content is safely escaped before opening the editor',
    () {
      final controller = RichDescriptionController(
        plainText: 'Craft & village\n5 < 10',
      );
      addTearDown(controller.dispose);
      expect(controller.text, '<p>Craft &amp; village<br>5 &lt; 10</p>');
      expect(controller.description.plainText, 'Craft & village\n5 < 10');
      expect(controller.description.wordCount, 6);
    },
  );

  test('editor changes preserve HTML and count visible Unicode words', () {
    final controller = RichDescriptionController();
    addTearDown(controller.dispose);
    var changes = 0;
    controller.addListener(() => changes++);
    const value = RichDescriptionValue(
      html: '<p><strong>???</strong> ?????</p>',
      plainText: '???\u00a0?????\nlocal\u0085craft',
    );
    controller.updateDescription(value);
    expect(controller.description.wordCount, 4);
    expect(controller.text, value.html);
    expect(changes, 1);
    expect(
      RichDescriptionValue.fromMessage({'html': 1, 'plainText': 'text'}),
      isNull,
    );
    expect(
      RichDescriptionValue.fromMessage({
        'html': '<p>text</p>',
        'plainText': 'text',
      })!.wordCount,
      1,
    );
  });

  test(
    'API formatted description survives loading and building an edit payload',
    () {
      final record = VillagerContentRecord.fromJson({
        'id': 1,
        'module': 'events',
        'name': 'Festival',
        'status': 'approved',
        'version': 3,
        'updated_at': '2026-12-11T10:00:00Z',
        'photos': [],
        'values': {
          'description': 'Local craft',
          'short_description': 'A local festival',
        },
        'description_html': '<p>Local <strong>craft</strong></p>',
      });
      final definition = ContentFormDefinition.fromJson({
        'module': 'events',
        'label': 'Events',
        'village_required': false,
        'defaults': {},
        'fields': [
          {
            'name': 'description',
            'label': 'Long description',
            'kind': 'textarea',
            'required': true,
            'max_words': 500,
            'max_length': 10000,
            'rich_text': true,
            'options': [],
            'when': {},
          },
        ],
      });
      final values = ContentEditorValues(definition, record);
      addTearDown(values.dispose);
      final controller =
          values.controllers['description']! as RichDescriptionController;
      expect(controller.text, '<p>Local <strong>craft</strong></p>');
      expect(controller.description.plainText, 'Local craft');
      expect(
        values.current['description'],
        '<p>Local <strong>craft</strong></p>',
      );
    },
  );

  testWidgets(
    'rich field validates visible words and preserves the full pasted value',
    (tester) async {
      final controller = RichDescriptionController();
      addTearDown(controller.dispose);
      final form = GlobalKey<FormState>();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: SingleChildScrollView(
              child: Form(
                key: form,
                child: RichDescriptionFormField(
                  field: const ContentField(
                    name: 'description',
                    label: 'Long description',
                    kind: 'textarea',
                    richText: true,
                    required: true,
                    maxWords: 500,
                    maxLength: 10000,
                  ),
                  controller: controller,
                  onChanged: (_) {},
                ),
              ),
            ),
          ),
        ),
      );
      expect(find.text('Write description'), findsOneWidget);
      expect(form.currentState!.validate(), isFalse);
      await tester.pump();
      expect(find.text('Enter a long description.'), findsOneWidget);
      final boundary = List.filled(500, 'word').join(' ');
      controller.updateDescription(
        RichDescriptionValue(
          html: '<p><strong>$boundary</strong></p>',
          plainText: boundary,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('500 / 500 words'), findsOneWidget);
      expect(form.currentState!.validate(), isTrue);
      final overflow = '$boundary extra';
      controller.updateDescription(
        RichDescriptionValue(html: '<p>$overflow</p>', plainText: overflow),
      );
      await tester.pumpAndSettle();
      expect(form.currentState!.validate(), isFalse);
      await tester.pump();
      expect(find.text('Use at most 500 words.'), findsOneWidget);
      expect(controller.text, '<p>$overflow</p>');
      controller.updateDescription(
        const RichDescriptionValue(
          html: '<p>Corrected <em>text</em></p>',
          plainText: 'Corrected text',
        ),
      );
      await tester.pumpAndSettle();
      expect(form.currentState!.validate(), isTrue);
      expect(find.text('Edit description'), findsOneWidget);
    },
  );

  testWidgets(
    'optional rich description can be blank and rendering blocks embedded media',
    (tester) async {
      final controller = RichDescriptionController();
      addTearDown(controller.dispose);
      final form = GlobalKey<FormState>();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Form(
              key: form,
              child: Column(
                children: [
                  RichDescriptionFormField(
                    field: const ContentField(
                      name: 'description',
                      label: 'Long description',
                      kind: 'textarea',
                      richText: true,
                      maxWords: 500,
                      maxLength: 10000,
                    ),
                    controller: controller,
                    onChanged: (_) {},
                  ),
                  const ListingDescription(
                    text: 'fallback',
                    html: '<h2>Heritage</h2><p>Local <strong>craft</strong>.</p><ul><li>Village walks</li></ul><img src="https://unwanted.invalid/image.png"><iframe src="https://unwanted.invalid"></iframe>',
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(form.currentState!.validate(), isTrue);
      expect(find.text('Heritage', findRichText: true), findsOneWidget);
      expect(find.text('Village walks', findRichText: true), findsOneWidget);
      expect(find.byType(Image), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('formatted preview and counters fit narrow large-text screens', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final controller = RichDescriptionController(
      html: '<p>Local <strong>village craft</strong></p>',
      plainText: 'Local village craft',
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
              child: RichDescriptionFormField(
                field: const ContentField(
                  name: 'description',
                  label: 'Long description',
                  kind: 'textarea',
                  richText: true,
                  maxWords: 500,
                  maxLength: 10000,
                ),
                controller: controller,
                onChanged: (_) {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('3 / 500 words'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
