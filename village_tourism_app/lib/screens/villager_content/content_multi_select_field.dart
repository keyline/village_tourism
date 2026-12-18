import 'package:flutter/material.dart';

import '../../widgets/app_selection_sheet.dart';

class ContentMultiSelectField extends StatelessWidget {
  const ContentMultiSelectField({
    required this.label,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.required = false,
    super.key,
  });
  final String label;
  final Map<String, String> options;
  final Set<String> selected;
  final ValueChanged<Set<String>>? onChanged;
  final bool required;

  Future<void> _choose(
    BuildContext context,
    FormFieldState<Set<String>> field,
  ) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final selection = Set<String>.of(selected);
    var search = '';
    final result = await showAppSelectionSheet<Set<String>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) {
          final choices = options.entries
              .where((entry) => entry.value.toLowerCase().contains(search))
              .toList();
          return AppSelectionSheet(
            title: label,
            actions: [
              TextButton(
                onPressed: () => update(selection.clear),
                child: const Text('Clear all'),
              ),
            ],
            searchField: TextField(
              key: const Key('content-choice-search'),
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(fontSize: 13, height: 1.3),
              decoration: const InputDecoration(
                hintText: 'Search',
                prefixIcon: Icon(Icons.search_rounded, size: 18),
              ),
              onChanged: (value) =>
                  update(() => search = value.toLowerCase().trim()),
            ),
            sliver: choices.isEmpty
                ? const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('No matching options are available.'),
                    ),
                  )
                : SliverList.builder(
                    itemCount: choices.length,
                    itemBuilder: (context, index) {
                      final option = choices[index];
                      return CheckboxListTile(
                        value: selection.contains(option.key),
                        title: Text(option.value),
                        controlAffinity: ListTileControlAffinity.leading,
                        onChanged: (checked) => update(() {
                          if (checked == true) {
                            selection.add(option.key);
                          } else {
                            selection.remove(option.key);
                          }
                        }),
                      );
                    },
                  ),
            footer: FilledButton(
              key: const Key('confirm-content-choices'),
              onPressed: () => Navigator.pop(context, selection),
              child: const Text('Done'),
            ),
          );
        },
      ),
    );
    if (result == null || !context.mounted) return;
    field.didChange(result);
    onChanged!(result);
  }

  @override
  Widget build(BuildContext context) => FormField<Set<String>>(
    initialValue: selected,
    validator: (_) => required && selected.isEmpty
        ? 'Choose at least one option.'
        : selected.any((value) => !options.containsKey(value))
        ? 'Choose from the available options.'
        : null,
    builder: (field) => InkWell(
      onTap: onChanged == null ? null : () => _choose(context, field),
      borderRadius: BorderRadius.circular(14),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: required ? label : '$label (optional)',
          enabled: onChanged != null,
          errorText: field.errorText,
          errorMaxLines: 3,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 12,
          ),
          constraints: const BoxConstraints(minHeight: 48),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                selected.isEmpty
                    ? 'Select options'
                    : selected
                          .map((id) => options[id] ?? 'Unavailable option')
                          .join(', '),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(fontSize: 13, height: 1.3),
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.keyboard_arrow_down_rounded, size: 18),
          ],
        ),
      ),
    ),
  );
}
