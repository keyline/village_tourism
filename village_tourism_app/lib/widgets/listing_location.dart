import 'package:flutter/material.dart';

import '../models/listing_map_location.dart';
import '../models/tourist_listing.dart';
import '../theme/app_theme.dart';
import '../screens/villager_content/content_preview_media.dart';
import 'app_selection_sheet.dart';

class ListingLocation extends StatelessWidget {
  const ListingLocation({required this.listing, super.key});
  final TouristListing listing;

  Future<void> _openMap(BuildContext context, {bool villages = false}) async {
    final locations = villages
        ? listing.villageLocations
        : listing.locationsForMap;
    final place = locations.length == 1
        ? locations.first
        : await showAppSelectionSheet<ListingMapLocation>(
            context: context,
            builder: (sheetContext) => AppSelectionSheet(
              title: 'Choose a location',
              sliver: SliverList.list(
                children: [
                  for (final location in locations)
                    ListTile(
                      leading: const Icon(Icons.location_on_outlined, size: 18),
                      title: Text(location.label),
                      trailing: const Icon(Icons.open_in_new, size: 18),
                      onTap: () => Navigator.pop(sheetContext, location),
                    ),
                ],
              ),
            ),
          );
    if (place != null && context.mounted) {
      await openContentLink(context, place.mapsUri);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isJharkhand =
        Theme.of(context).colorScheme.primary == JharkhandColors.primary;
    final locations = listing.villageLocations;
    final area = [
      listing.district,
      listing.state,
    ].where((value) => value.isNotEmpty).toSet().join(', ');
    return Row(
      children: [
        if (locations.length > 1)
          Expanded(
            child: Semantics(
              button: true,
              label: 'View all ${locations.length} villages',
              child: InkWell(
                onTap: () => _openMap(context, villages: true),
                borderRadius: BorderRadius.circular(8),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                locations.first.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                            Flexible(
                              child: Text(
                                ' \u00b7 +${locations.length - 1} ${locations.length == 2 ? 'village' : 'villages'}',
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .primary,
                                      fontWeight: FontWeight.w600,
                                    ),
                              ),
                            ),
                            Icon(
                              Icons.keyboard_arrow_down,
                              size: 16,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ],
                        ),
                        if (area.isNotEmpty)
                          Text(
                            area,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          )
        else if (listing.location.isNotEmpty)
          Expanded(
            child: Text(
              listing.location,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        if (locations.isNotEmpty)
          Padding(
            padding: EdgeInsets.only(left: listing.location.isEmpty ? 0 : 8),
            child: Tooltip(
              message: 'Open in Maps',
              child: FilledButton(
                onPressed: () => _openMap(context),
                style: FilledButton.styleFrom(
                  backgroundColor: isJharkhand ? null : AppColors.terracotta,
                  foregroundColor: isJharkhand ? null : Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  minimumSize: const Size(48, 32),
                  shape: const StadiumBorder(),
                  tapTargetSize: MaterialTapTargetSize.padded,
                  textStyle: Theme.of(context).textTheme.labelMedium,
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 4,
                  children: [
                    Icon(Icons.location_on_outlined, size: 16),
                    Flexible(child: Text('Maps')),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
