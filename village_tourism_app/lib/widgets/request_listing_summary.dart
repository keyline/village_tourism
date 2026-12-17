import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/listing.dart';
import '../theme/app_theme.dart';
import 'app_image.dart';
import 'listing_price.dart';

class RequestListingSummary extends StatelessWidget {
  const RequestListingSummary({required this.listing, super.key});
  final Listing listing;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        border: Border.all(color: AppColors.forTheme(context, AppColors.line)),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(9),
                child: SizedBox(
                  width: 60,
                  height: 60,
                  child: AppImage(asset: listing.image),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(listing.title, style: text.titleSmall),
                    const SizedBox(height: 3),
                    Text(
                      '${listing.village.name}, ${listing.state.label}',
                      style: text.bodySmall,
                    ),
                    Text(listing.host, style: text.bodySmall),
                  ],
                ),
              ),
            ],
          ),
          if (listing.eventDate != null) ...[
            const SizedBox(height: 8),
            Text(
              DateFormat('d MMM yyyy · h:mm a').format(listing.eventDate!),
              style: text.labelLarge,
            ),
            if (listing.eventVenue.isNotEmpty)
              Text(listing.eventVenue, style: text.bodySmall),
          ],
          const SizedBox(height: 8),
          Text(
            '${listingPrice(listing)}${listing.priceUnit.isEmpty ? '' : ' / ${listing.priceUnit}'}',
            style: text.labelLarge?.copyWith(
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
        ],
      ),
    );
  }
}
