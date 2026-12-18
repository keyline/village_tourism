import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../theme/listing_icons.dart';
import '../models/tourist_listing.dart';
import 'artwork_image.dart';

class ListingPhotoFallback extends StatelessWidget {
  const ListingPhotoFallback({
    required this.module,
    this.iconSize = 58,
    super.key,
  });

  final String module;
  final double iconSize;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Theme.of(context).colorScheme.primaryContainer,
    child: Center(
      child: touristListingModules.containsKey(module)
          ? ArtworkImage(
              'assets/images/xd-jharkhand-$module.svg',
              width: iconSize,
              height: iconSize,
            )
          : Icon(
              listingModuleIcon(module),
              size: iconSize,
              color: Theme.of(context).colorScheme.primary,
            ),
    ),
  );
}

class ListingPhotoPlaceholder extends StatelessWidget {
  const ListingPhotoPlaceholder({required this.module, super.key});

  final String module;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 160),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.forTheme(context, AppColors.line)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 58,
            height: 58,
            child: ListingPhotoFallback(module: module),
          ),
          const SizedBox(height: 10),
          Text(
            'No photos available',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
