import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../models/listing.dart';
import '../../../theme/app_theme.dart';

class ListingEventSchedule extends StatelessWidget {
  const ListingEventSchedule({required this.listing, super.key});

  final Listing listing;

  @override
  Widget build(BuildContext context) {
    final start = listing.eventDate;
    if (start == null) return const SizedBox.shrink();
    final end = listing.eventEndDate;
    final time = DateFormat('h:mm a').format(start);
    final endTime = end == null
        ? ''
        : DateFormat(
            DateUtils.isSameDay(start, end) ? 'h:mm a' : 'd MMM yyyy, h:mm a',
          ).format(end);
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Event schedule', style: text.titleSmall),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.sage,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.event_outlined,
                size: 20,
                color: AppColors.forest,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      DateFormat('EEEE, d MMM yyyy').format(start),
                      style: text.titleSmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      end == null ? time : '$time – $endTime',
                      style: text.bodyMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      listing.eventVenue.isEmpty
                          ? listing.village.name
                          : listing.eventVenue,
                      style: text.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
