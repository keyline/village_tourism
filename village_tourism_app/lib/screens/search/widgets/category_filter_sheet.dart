import 'package:flutter/material.dart';

import '../../../theme/app_theme.dart';

class CategoryFilterSheet extends StatelessWidget {
  const CategoryFilterSheet({
    required this.categories,
    required this.selectedCategory,
    super.key,
  });

  final List<String> categories;
  final String? selectedCategory;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Choose category',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                IconButton(
                  tooltip: 'Close category picker',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded, size: 20),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final category in ['', ...categories])
                  ChoiceChip(
                    label: Text(category.isEmpty ? 'All categories' : category),
                    selected: category == (selectedCategory ?? ''),
                    selectedColor: Theme.of(context).colorScheme.primary,
                    backgroundColor: Colors.white,
                    checkmarkColor: Colors.white,
                    labelStyle: Theme.of(context).textTheme.labelMedium
                        ?.copyWith(
                          color: category == (selectedCategory ?? '')
                              ? Colors.white
                              : AppColors.forTheme(context, AppColors.ink),
                        ),
                    side: BorderSide(
                      color: category == (selectedCategory ?? '')
                          ? Theme.of(context).colorScheme.primary
                          : AppColors.forTheme(context, AppColors.line),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    onSelected: (_) => Navigator.pop(context, category),
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
