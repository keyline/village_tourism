import 'package:flutter/material.dart';

import '../../models/villager_content.dart';
import '../../service/phone_number.dart';
import '../../widgets/app_dropdown_field.dart';
import 'content_multi_select_field.dart';
import 'content_video_fields.dart';
import 'rich_description_controller.dart';
import 'rich_description_form_field.dart';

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

  int _wordCount(String text) =>
      RegExp(r'[^\s\u0085]+', unicode: true).allMatches(text).length;

  String? _validate(String? input) {
    final text = input?.trim() ?? '';
    if (field.required && text.isEmpty) {
      return 'Enter ${field.label.toLowerCase()}.';
    }
    if (text.isEmpty) return null;
    if (field.maxWords != null && _wordCount(text) > field.maxWords!) {
      return 'Use at most ${field.maxWords} words.';
    }
    if (field.maxLength != null && text.runes.length > field.maxLength!) {
      return 'Use at most ${field.maxLength} characters.';
    }
    if (field.kind == 'phone') return PhoneNumber.validate(text);
    if (field.kind == 'contacts') {
      final numbers = text
          .split(RegExp(r'\r?\n'))
          .map((number) => number.trim())
          .where((number) => number.isNotEmpty)
          .toList();
      if (numbers.length > 10) return 'Add at most 10 contact numbers.';
      if (numbers.any(
        (number) => number.length > 25 || PhoneNumber.validate(number) != null,
      )) {
        return 'Enter one valid phone number per line, with 7-15 digits each.';
      }
      if (numbers.toSet().length != numbers.length) {
        return 'Each contact number must be different.';
      }
    }
    if (field.kind == 'number' && (num.tryParse(text)?.isFinite != true)) {
      return 'Enter a valid number.';
    }
    if (field.kind == 'email' &&
        !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(text)) {
      return 'Enter a valid email address.';
    }
    if (field.kind == 'datetime') {
      final date = DateTime.tryParse(text);
      if (!RegExp(r'^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}$').hasMatch(text) ||
          date == null ||
          _dateTimeText(date) != text) {
        return 'Use YYYY-MM-DDTHH:mm in IST.';
      }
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

  String _dateText(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  String _dateTimeText(DateTime date) =>
      '${_dateText(date)}T${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';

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
    if (field.richText && controller is RichDescriptionController) {
      return RichDescriptionFormField(
        field: field,
        controller: controller as RichDescriptionController,
        onChanged: onChanged,
      );
    }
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
    final characterLimit = field.name == 'short_description'
        ? field.maxLength
        : null;
    return TextFormField(
      controller: controller,
      validator: _validate,
      autovalidateMode:
          field.maxWords != null ||
              characterLimit != null ||
              ['phone', 'contacts'].contains(field.kind)
          ? AutovalidateMode.onUserInteraction
          : AutovalidateMode.disabled,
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
        'date' || 'datetime' => TextInputType.datetime,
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
        'datetime',
        'number',
        'phone',
        'contacts',
      ].contains(field.kind),
      decoration: InputDecoration(
        labelText: field.required ? field.label : '${field.label} (optional)',
        counter: field.maxWords == null && characterLimit == null
            ? null
            : ValueListenableBuilder<TextEditingValue>(
                valueListenable: controller,
                builder: (context, value, child) {
                  final words = field.maxWords;
                  final count = words != null
                      ? _wordCount(value.text)
                      : value.text.trim().runes.length;
                  final limit = words ?? characterLimit!;
                  return Text(
                    '$count / $limit ${words != null ? 'words' : 'characters'}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: count > limit
                          ? Theme.of(context).colorScheme.error
                          : null,
                    ),
                  );
                },
              ),
        helperText: field.maxWords != null && field.maxLength != null
            ? 'Maximum ${field.maxLength} characters.'
            : characterLimit != null
            ? 'Including spaces. Use the long description for more detail.'
            : field.kind == 'contacts'
            ? 'One number per line, up to 10 numbers. Country codes are allowed.'
            : field.kind == 'phone'
            ? 'One number with 7-15 digits. Country codes are allowed.'
            : field.kind == 'datetime'
            ? 'Leave blank to keep registration open. All times IST.'
            : field.kind == 'date'
            ? 'YYYY-MM-DD'
            : null,
        helperMaxLines: 3,
        errorMaxLines: 3,
        suffixIcon: ['date', 'datetime'].contains(field.kind)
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
                    if (field.kind == 'datetime') {
                      final time = await showTimePicker(
                        context: context,
                        initialTime: TimeOfDay.fromDateTime(initial),
                      );
                      if (time == null || !context.mounted) return;
                      controller.text = _dateTimeText(
                        DateTime(
                          date.year,
                          date.month,
                          date.day,
                          time.hour,
                          time.minute,
                        ),
                      );
                    } else {
                      controller.text = _dateText(date);
                    }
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
