import 'package:flutter/material.dart';

import '../../../models/listing.dart';
import '../../../theme/app_theme.dart';

class ListingHostCard extends StatelessWidget {
  const ListingHostCard({required this.listing, super.key});

  final Listing listing;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.forTheme(context, AppColors.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                child: Icon(
                  Icons.person_outline_rounded,
                  size: 20,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(listing.host, style: text.titleSmall),
                    const SizedBox(height: 3),
                    Text(
                      'Local host in ${listing.village.name}',
                      style: text.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (listing.hostDescription.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(listing.hostDescription, style: text.bodySmall),
          ],
        ],
      ),
    );
  }
}
