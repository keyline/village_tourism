import 'package:flutter/material.dart';

import '../../../models/listing.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/listing_price.dart';

class ListingSummary extends StatelessWidget {
  const ListingSummary({required this.listing, super.key});

  final Listing listing;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.sage,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Text(
              listing.category,
              style: text.labelSmall?.copyWith(color: AppColors.forest),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(listing.title, style: text.titleLarge),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 1),
              child: Icon(
                Icons.place_outlined,
                size: 15,
                color: AppColors.forest,
              ),
            ),
            const SizedBox(width: 5),
            Expanded(
              child: Text(
                '${listing.village.name}, ${listing.state.label}',
                style: text.bodySmall,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          '${listing.distanceKm.toStringAsFixed(1)} km away',
          style: text.bodySmall,
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              listingPrice(listing),
              style: text.titleMedium?.copyWith(color: AppColors.forest),
            ),
            if (listing.priceUnit.isNotEmpty)
              Text('/ ${listing.priceUnit}', style: text.bodySmall),
          ],
        ),
      ],
    );
  }
}
