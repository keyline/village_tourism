import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class ExperienceSearchField extends StatelessWidget {
  const ExperienceSearchField({
    required this.controller,
    required this.hintText,
    required this.onChanged,
    this.onSubmitted,
    this.onOpenResults,
    this.maxLength,
    super.key,
  });

  final TextEditingController controller;
  final String hintText;
  final ValueChanged<String> onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onOpenResults;
  final int? maxLength;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return TextField(
      maxLength: maxLength,
      controller: controller,
      onChanged: onChanged,
      onSubmitted: (value) {
        FocusManager.instance.primaryFocus?.unfocus();
        onSubmitted?.call(value);
      },
      textInputAction: TextInputAction.search,
      style: text.bodyMedium,
      decoration: InputDecoration(
        counterText: maxLength == null ? null : '',
        hintText: hintText,
        prefixIcon: onOpenResults == null
            ? const Icon(Icons.search_rounded, size: 21, color: AppColors.muted)
            : IconButton(
                tooltip: 'Open search results',
                onPressed: onOpenResults,
                icon: const Icon(
                  Icons.search_rounded,
                  size: 21,
                  color: AppColors.muted,
                ),
              ),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Clear search',
                onPressed: () {
                  controller.clear();
                  onChanged('');
                },
                icon: const Icon(Icons.close, size: 18),
              ),
      ),
    );
  }
}
