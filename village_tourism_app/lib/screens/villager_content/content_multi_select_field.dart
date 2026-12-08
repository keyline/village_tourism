import 'package:flutter/material.dart';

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
    final result = await showModalBottomSheet<Set<String>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => StatefulBuilder(
        builder: (context, update) {
          final choices = options.entries
              .where((entry) => entry.value.toLowerCase().contains(search))
              .toList();
          return SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                16,
                16,
                16 + MediaQuery.viewInsetsOf(context).bottom,
              ),
              child: SizedBox(
                height: MediaQuery.sizeOf(context).height * .65,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: ListView(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  label,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium,
                                ),
                              ),
                              TextButton(
                                onPressed: () => update(selection.clear),
                                child: const Text('Clear all'),
                              ),
                            ],
                          ),
                          TextField(
                            key: const Key('content-choice-search'),
                            decoration: const InputDecoration(
                              labelText: 'Search',
                            ),
                            onChanged: (value) => update(
                              () => search = value.toLowerCase().trim(),
                            ),
                          ),
                          const SizedBox(height: 8),
                          for (final option in choices)
                            CheckboxListTile(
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
                            ),
                          if (choices.isEmpty)
                            const Padding(
                              padding: EdgeInsets.all(16),
                              child: Text('No matching options are available.'),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    FilledButton(
                      key: const Key('confirm-content-choices'),
                      onPressed: () => Navigator.pop(context, selection),
                      child: const Text('Done'),
                    ),
                  ],
                ),
              ),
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
