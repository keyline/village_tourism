import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../navigator/app_routes.dart';
import '../../../providers/tourist_catalog_provider.dart';
import '../../../theme/app_theme.dart';
import '../../../theme/listing_icons.dart';
import '../../../widgets/tourist_listing_card.dart';
import '../../../widgets/tourist_listing_preview_sheet.dart';

class NearbyListingsSection extends StatelessWidget {
  const NearbyListingsSection({
    required this.module,
    required this.title,
    required this.onChooseArea,
    super.key,
  });

  final String module;
  final String title;
  final VoidCallback onChooseArea;

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<TouristCatalogProvider>();
    final directory = catalog.directory;
    final section = catalog.nearbyListings(module);
    final area =
        directory.village?.name ??
        directory.districtRecord?.name ??
        directory.state?.label;
    final text = Theme.of(context).textTheme;
    return Column(
      key: Key('nearby-$module'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(title, style: text.titleMedium)),
            if (section.items.isNotEmpty)
              TextButton(
                onPressed: () => context.pushNamed(
                  AppRoutes.search,
                  queryParameters: {'module': module, 'q': ''},
                ),
                child: const Text('View all'),
              ),
          ],
        ),
        Text(
          area == null ? 'Discover more around your next stop.' : 'In $area',
          style: text.bodySmall,
        ),
        const SizedBox(height: 12),
        if (area == null ||
            section.error != null ||
            (!section.isLoading && section.items.isEmpty))
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.sage,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Icon(
                    listingModuleIcon(module),
                    color: AppColors.forest,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        area == null
                            ? 'Where would you like to explore?'
                            : section.error ??
                                  'No $module listed in $area yet.',
                        style: text.titleSmall,
                      ),
                      if (area == null) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Choose a state, district or village to get started.',
                          style: text.bodySmall,
                        ),
                      ],
                      TextButton(
                        onPressed: section.error != null
                            ? () => catalog.loadNearbyListings(
                                module,
                                force: true,
                              )
                            : onChooseArea,
                        child: Text(
                          section.error != null
                              ? 'Retry $module'
                              : 'Choose area',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          )
        else if (section.isLoading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 30),
            child: Center(child: CircularProgressIndicator()),
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final cardWidth = (constraints.maxWidth * .62).clamp(
                180.0,
                260.0,
              );
              return SingleChildScrollView(
                key: Key('nearby-$module-scroll'),
                scrollDirection: Axis.horizontal,
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 10,
                    children: [
                      for (final listing in section.items)
                        SizedBox(
                          width: cardWidth,
                          child: TouristListingCard(
                            key: ValueKey('nearby-${listing.key}'),
                            listing: listing,
                            onTap: () =>
                                showTouristListingPreview(context, listing),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}
