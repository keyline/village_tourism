import 'package:flutter/material.dart';

import '../../models/villager_content.dart';
import '../../widgets/listing_description.dart';
import 'rich_description_controller.dart';
import 'rich_description_editor_screen.dart';

class RichDescriptionFormField extends StatelessWidget {
  const RichDescriptionFormField({
    required this.field,
    required this.controller,
    required this.onChanged,
    super.key,
  });
  final ContentField field;
  final RichDescriptionController controller;
  final ValueChanged<dynamic> onChanged;

  @override
  Widget build(
    BuildContext context,
  ) => ValueListenableBuilder<TextEditingValue>(
    valueListenable: controller,
    builder: (context, _, child) => FormField<String>(
      initialValue: controller.text,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      validator: (_) {
        final value = controller.description;
        if (field.required && value.wordCount == 0) {
          return 'Enter a long description.';
        }
        if (field.maxWords != null && value.wordCount > field.maxWords!) {
          return 'Use at most ${field.maxWords} words.';
        }
        if (field.maxLength != null && value.html.length > field.maxLength!) {
          return 'Use at most ${field.maxLength} characters, including formatting.';
        }
        return null;
      },
      builder: (state) => InputDecorator(
        decoration: InputDecoration(
          labelText: field.required ? field.label : '${field.label} (optional)',
          errorText: state.errorText,
          errorMaxLines: 3,
          helperText: 'Bold, headings, lists, links and more.',
          helperMaxLines: 2,
          counterText:
              '${controller.description.wordCount} / ${field.maxWords ?? 500} words',
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (controller.description.wordCount > 0)
              ListingDescription(
                text: controller.description.plainText,
                html: controller.text,
                maxHeight: 160,
              ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                key: const Key('edit-long-description'),
                icon: const Icon(Icons.edit_note_outlined),
                label: Text(
                  controller.description.wordCount == 0
                      ? 'Write description'
                      : 'Edit description',
                ),
                onPressed: () async {
                  final value = await Navigator.of(context)
                      .push<RichDescriptionValue>(
                        MaterialPageRoute(
                          builder: (context) => RichDescriptionEditorScreen(
                            initialValue: controller.description,
                            maxWords: field.maxWords ?? 500,
                            maxLength: field.maxLength ?? 10000,
                            required: field.required,
                          ),
                        ),
                      );
                  if (value == null || !context.mounted) return;
                  controller.updateDescription(value);
                  state.didChange(value.html);
                  onChanged(value.html);
                },
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
