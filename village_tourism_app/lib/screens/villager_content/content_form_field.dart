import 'package:flutter/material.dart';

import '../../models/villager_content.dart';
import '../../widgets/app_dropdown_field.dart';
import 'content_multi_select_field.dart';
import 'content_video_fields.dart';

class ContentFormField extends StatelessWidget {
  const ContentFormField({
    required this.field,
    required this.controller,
    required this.value,
    required this.onChanged,
    this.districtId,
    this.stateId,
    super.key,
  });
  final ContentField field;
  final TextEditingController controller;
  final dynamic value;
  final ValueChanged<dynamic> onChanged;
  final int? districtId;
  final int? stateId;

  String? _validate(String? input) {
    final text = input?.trim() ?? '';
    if (field.required && text.isEmpty) {
      return 'Enter ${field.label.toLowerCase()}.';
    }
    if (text.isEmpty) return null;
    if (field.maxLength != null && text.length > field.maxLength!) {
      return 'Use at most ${field.maxLength} characters.';
    }
    if (field.kind == 'number' && (num.tryParse(text)?.isFinite != true)) {
      return 'Enter a valid number.';
    }
    if (field.kind == 'email' &&
        !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(text)) {
      return 'Enter a valid email address.';
    }
    if (field.kind == 'date') {
      final date = DateTime.tryParse(text);
      if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(text) ||
          date == null ||
          '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}' !=
              text) {
        return 'Use a valid date in YYYY-MM-DD format.';
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final options = {
      for (final item in field.options.where(
        (item) =>
            item.districtId == null ||
            (item.districtId == districtId && item.stateId == stateId),
      ))
        item.value: item.label,
    };
    if (field.kind == 'videos') {
      return ContentVideoFields(
        urls: List<String>.from(value as List? ?? const []),
        limit: field.maxLength ?? 5,
        onChanged: onChanged,
      );
    }
    if (field.kind == 'multi') {
      return ContentMultiSelectField(
        label: field.label,
        options: options,
        required: field.required,
        selected: (value as List? ?? const [])
            .map((item) => item.toString())
            .toSet(),
        onChanged: (values) => onChanged(values.toList()),
      );
    }
    if (field.kind == 'select') {
      final selection = value?.toString();
      return AppDropdownField<String>(
        key: ValueKey('${field.name}-$selection-$districtId'),
        label: field.required ? field.label : '${field.label} (optional)',
        initialValue: options.containsKey(selection) ? selection : '',
        options: {'': 'Select ${field.label.toLowerCase()}', ...options},
        validator: (value) => field.required && (value == null || value.isEmpty)
            ? 'Choose ${field.label.toLowerCase()}.'
            : null,
        onChanged: options.isEmpty ? null : onChanged,
      );
    }
    final multiline = ['textarea', 'contacts'].contains(field.kind);
    return TextFormField(
      controller: controller,
      validator: _validate,
      minLines: multiline ? 3 : 1,
      maxLines: multiline ? 6 : 1,
      keyboardType: switch (field.kind) {
        'number' => const TextInputType.numberWithOptions(
          decimal: true,
          signed: true,
        ),
        'email' => TextInputType.emailAddress,
        'phone' => TextInputType.phone,
        'url' => TextInputType.url,
        'date' => TextInputType.datetime,
        _ => multiline ? TextInputType.multiline : TextInputType.text,
      },
      textCapitalization: ['text', 'textarea'].contains(field.kind)
          ? TextCapitalization.sentences
          : TextCapitalization.none,
      textInputAction: multiline
          ? TextInputAction.newline
          : TextInputAction.next,
      autocorrect: ![
        'url',
        'email',
        'date',
        'number',
        'phone',
      ].contains(field.kind),
      decoration: InputDecoration(
        labelText: field.required ? field.label : '${field.label} (optional)',
        helperText: field.kind == 'date' ? 'YYYY-MM-DD' : null,
        errorMaxLines: 3,
        suffixIcon: field.kind == 'date'
            ? IconButton(
                tooltip: 'Choose date',
                icon: const Icon(Icons.calendar_month_outlined, size: 19),
                onPressed: () async {
                  final now = DateTime.now();
                  final initial = DateTime.tryParse(controller.text) ?? now;
                  final date = await showDatePicker(
                    context: context,
                    initialDate: initial.year >= 1900 && initial.year <= 2100
                        ? initial
                        : now,
                    firstDate: DateTime(1900),
                    lastDate: DateTime(2100, 12, 31),
                  );
                  if (date != null && context.mounted) {
                    controller.text =
                        '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
                    onChanged(controller.text);
                  }
                },
              )
            : null,
      ),
      onChanged: onChanged,
    );
  }
}
