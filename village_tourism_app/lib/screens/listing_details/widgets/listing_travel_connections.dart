import 'package:flutter/material.dart';

import '../../../models/tourist_listing.dart';
import '../../../theme/app_theme.dart';

class ListingTravelConnections extends StatelessWidget {
  const ListingTravelConnections({required this.listing, super.key});

  final TouristListing listing;

  @override
  Widget build(BuildContext context) {
    final connections = listing.travelConnections
        .where((connection) => connection.isNotEmpty)
        .toList();
    if (connections.isEmpty) return const SizedBox.shrink();
    final text = Theme.of(context).textTheme;
    final showVillages = listing.villages.length > 1 || connections.length > 1;
    return Padding(
      key: const Key('listing-travel-connections'),
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text('Getting there', style: text.titleSmall),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.forTheme(context, AppColors.panel),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: AppColors.forTheme(context, AppColors.line),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [
                for (final connection in connections)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 8,
                    children: [
                      if (showVillages)
                        Text(connection.village, style: text.labelLarge),
                      for (final transport in [
                        (
                          icon: Icons.train_outlined,
                          label: connection.railStations.length == 1
                              ? 'Nearest railway station'
                              : 'Nearest railway stations',
                          names: connection.railStations,
                        ),
                        (
                          icon: Icons.flight_outlined,
                          label: connection.airports.length == 1
                              ? 'Nearest airport'
                              : 'Nearest airports',
                          names: connection.airports,
                        ),
                      ])
                        if (transport.names.isNotEmpty)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                transport.icon,
                                size: 20,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      transport.label,
                                      style: text.labelSmall?.copyWith(
                                        color: AppColors.forTheme(
                                          context,
                                          AppColors.muted,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      transport.names.join(', '),
                                      style: text.bodyMedium,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
