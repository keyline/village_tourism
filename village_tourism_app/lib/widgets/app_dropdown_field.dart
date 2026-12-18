import 'package:flutter/material.dart';

class AppDropdownField<T> extends StatelessWidget {
  const AppDropdownField({
    required this.label,
    required this.options,
    required this.onChanged,
    this.initialValue,
    this.hint,
    this.validator,
    this.menuMaxLines = 1,
    super.key,
  });

  final String label;
  final Map<T?, String> options;
  final T? initialValue;
  final String? hint;
  final ValueChanged<T?>? onChanged;
  final FormFieldValidator<T>? validator;
  final int menuMaxLines;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(
        focusColor: Theme.of(context).colorScheme.primaryContainer,
      ),
      child: ButtonTheme(
        alignedDropdown: true,
        child: DropdownButtonFormField<T>(
          initialValue: initialValue,
          isExpanded: true,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontSize: 13,
            height: 1.3,
            fontWeight: FontWeight.w500,
          ),
          padding: EdgeInsets.zero,
          elevation: 3,
          dropdownColor: theme.cardTheme.color,
          borderRadius: BorderRadius.circular(6),
          menuMaxHeight: 280,
          itemHeight: menuMaxLines > 1 ? null : kMinInteractiveDimension,
          icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 18),
          iconEnabledColor: Theme.of(context).colorScheme.primary,
          decoration: InputDecoration(
            labelText: label,
            errorMaxLines: 3,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 12,
            ),
            constraints: const BoxConstraints(minHeight: 48),
          ),
          hint: hint == null ? null : Text(hint!),
          validator: validator,
          selectedItemBuilder: (_) => [
            for (final text in options.values)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
          ],
          items: [
            for (final option in options.entries)
              DropdownMenuItem<T>(
                value: option.key,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        option.value,
                        maxLines: menuMaxLines,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (option.key == initialValue) ...[
                      const SizedBox(width: 8),
                      Icon(
                        Icons.check_rounded,
                        size: 17,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ],
                  ],
                ),
              ),
          ],
          onChanged: onChanged,
        ),
      ),
    );
  }
}
