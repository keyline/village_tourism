import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../models/tourist_listing.dart';
import '../navigator/app_routes.dart';

void openListingCategory(
  BuildContext context,
  TouristListing listing,
  String category,
) {
  FocusManager.instance.primaryFocus?.unfocus();
  context.pushNamed(
    AppRoutes.search,
    queryParameters: {'module': listing.module, 'category': category, 'q': ''},
  );
}

class ListingCategoryTags extends StatelessWidget {
  const ListingCategoryTags({
    required this.listing,
    this.onSelected,
    this.interactive = true,
    super.key,
  });

  final TouristListing listing;
  final ValueChanged<String>? onSelected;
  final bool interactive;

  @override
  Widget build(BuildContext context) {
    final categories = listing.types
        .where((type) => type.trim().isNotEmpty)
        .toSet();
    if (categories.isEmpty) return const SizedBox.shrink();
    final text = Theme.of(context).textTheme;
    final tags = [
      for (final category in categories)
        if (!interactive)
          Chip(
            label: Text(category, maxLines: 1, overflow: TextOverflow.ellipsis),
            labelStyle: text.labelMedium,
            visualDensity: VisualDensity.compact,
            padding: const EdgeInsets.symmetric(horizontal: 6),
          )
        else
          ActionChip(
            tooltip: 'Browse ${listing.moduleLabel}: $category',
            label: Text(category, maxLines: 1, overflow: TextOverflow.ellipsis),
            labelStyle: text.labelMedium,
            visualDensity: VisualDensity.compact,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            onPressed: () {
              if (onSelected != null) {
                onSelected!(category);
              } else {
                openListingCategory(context, listing, category);
              }
            },
          ),
    ];
    return Wrap(spacing: 6, runSpacing: 4, children: tags);
  }
}
