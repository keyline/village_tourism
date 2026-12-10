import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../models/tourist_listing.dart';
import '../../../navigator/app_routes.dart';
import '../../../providers/tourist_catalog_provider.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/app_image.dart';

class NearbyAttractionsSection extends StatelessWidget {
  const NearbyAttractionsSection({required this.onChooseArea, super.key});

  final VoidCallback onChooseArea;

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<TouristCatalogProvider>();
    final directory = catalog.directory;
    final area =
        directory.village?.name ??
        directory.districtRecord?.name ??
        directory.state?.label;
    final text = Theme.of(context).textTheme;
    return Column(
      key: const Key('nearby-attractions'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text('Nearby attractions', style: text.titleMedium),
            ),
            if (catalog.attractions.isNotEmpty)
              TextButton(
                onPressed: () => context.pushNamed(
                  AppRoutes.search,
                  queryParameters: {'module': 'attractions', 'q': ''},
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
            catalog.attractionsError != null ||
            (!catalog.isLoadingAttractions && catalog.attractions.isEmpty))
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
                const Padding(
                  padding: EdgeInsets.only(top: 4),
                  child: Icon(
                    Icons.landscape_outlined,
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
                            : catalog.attractionsError ??
                                  'No attractions listed in $area yet.',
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
                        onPressed: catalog.attractionsError != null
                            ? () => catalog.loadAttractions(force: true)
                            : onChooseArea,
                        child: Text(
                          catalog.attractionsError != null
                              ? 'Retry attractions'
                              : 'Choose area',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          )
        else if (catalog.isLoadingAttractions)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 30),
            child: Center(child: CircularProgressIndicator()),
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final width = catalog.attractions.length == 1
                  ? constraints.maxWidth.clamp(220.0, 420.0)
                  : (constraints.maxWidth * .74).clamp(220.0, 280.0);
              return SingleChildScrollView(
                key: PageStorageKey(('nearby-attraction-cards', area)),
                scrollDirection: Axis.horizontal,
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 12,
                    children: [
                      for (final attraction in catalog.attractions)
                        SizedBox(
                          width: width,
                          child: _AttractionCard(attraction: attraction),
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

class _AttractionCard extends StatelessWidget {
  const _AttractionCard({required this.attraction});
  final TouristListing attraction;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Material(
      clipBehavior: Clip.antiAlias,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.line),
      ),
      child: InkWell(
        key: ValueKey('nearby-${attraction.key}'),
        onTap: () => context.pushNamed(
          AppRoutes.touristListingDetails,
          pathParameters: {
            'module': attraction.module,
            'contentId': '${attraction.id}',
          },
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 128,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (attraction.photos.isNotEmpty)
                    AppImage(asset: attraction.photos.first.url)
                  else
                    const ColoredBox(
                      color: AppColors.sage,
                      child: Icon(
                        Icons.landscape_outlined,
                        size: 40,
                        color: AppColors.forest,
                      ),
                    ),
                  if (attraction.types.isNotEmpty)
                    Positioned(
                      left: 10,
                      bottom: 10,
                      right: 10,
                      child: Align(
                        alignment: Alignment.bottomLeft,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            attraction.types.first,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.labelSmall?.copyWith(
                              color: AppColors.forest,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          attraction.name,
                          style: text.titleSmall,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 5),
                        Text(
                          attraction.location,
                          style: text.bodySmall,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.arrow_outward_rounded,
                    size: 18,
                    color: AppColors.forest,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
