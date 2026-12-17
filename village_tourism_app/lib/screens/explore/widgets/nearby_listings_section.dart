import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../navigator/app_routes.dart';
import '../../../providers/tourist_catalog_provider.dart';
import '../../../theme/app_theme.dart';
import '../../../theme/heritage_theme.dart';
import '../../../theme/listing_icons.dart';
import '../../../widgets/tourist_listing_card.dart';
import '../../../widgets/tourist_listing_preview_sheet.dart';
import 'jharkhand_empty_card.dart';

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
    final message = area == null
        ? 'Where would you like to explore?'
        : section.error ?? 'No $module listed in $area yet.';
    final action = TextButton(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.forTheme(context, AppColors.brown),
        padding: EdgeInsets.zero,
        alignment: Alignment.centerLeft,
        minimumSize: const Size(48, 40),
        tapTargetSize: MaterialTapTargetSize.padded,
      ),
      onPressed: section.error != null
          ? () => catalog.loadNearbyListings(module, force: true)
          : onChooseArea,
      child: Text(section.error != null ? 'Retry $module' : 'Choose area'),
    );
    return Column(
      key: Key('nearby-$module'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(title, style: text.titleLarge)),
            if (section.items.isNotEmpty)
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.forTheme(
                    context,
                    AppColors.terracotta,
                  ),
                  side: HeritageIdentity.of(context) == HeritageRegion.jharkhand
                      ? const BorderSide(color: JharkhandColors.gold)
                      : null,
                  shape:
                      HeritageIdentity.of(context) == HeritageRegion.jharkhand
                      ? const StadiumBorder()
                      : null,
                ),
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
          style: text.bodySmall?.copyWith(
            color: HeritageIdentity.of(context) == HeritageRegion.jharkhand
                ? JharkhandColors.primary
                : null,
          ),
        ),
        const SizedBox(height: 12),
        if (area == null ||
            section.error != null ||
            (!section.isLoading && section.items.isEmpty))
          if (HeritageIdentity.of(context) == HeritageRegion.jharkhand)
            JharkhandEmptyCard(
              key: Key('nearby-$module-message'),
              imageAsset: 'assets/images/xd-jharkhand-empty-$module.png',
              message: message,
              description: area == null
                  ? 'Choose a state, district or village to get started.'
                  : null,
              action: action,
            )
          else
            Container(
              key: Key('nearby-$module-message'),
              width: double.infinity,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: HeritageIdentity.of(context).highlightColor,
                borderRadius: BorderRadius.circular(6),
              ),
              foregroundDecoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: AppColors.forTheme(context, AppColors.line),
                ),
              ),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      width: 52,
                      child: ColoredBox(
                        color: AppColors.forTheme(
                          context,
                          AppColors.brown,
                        ).withValues(alpha: .65),
                        child: Center(
                          child: Icon(
                            listingModuleIcon(module),
                            color: AppColors.forTheme(context, AppColors.panel),
                            size: 25,
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              message,
                              style: text.titleSmall?.copyWith(
                                color: Colors.black,
                              ),
                            ),
                            if (area == null) ...[
                              const SizedBox(height: 4),
                              Text(
                                'Choose a state, district or village to get started.',
                                style: text.bodySmall?.copyWith(
                                  color: Colors.black,
                                ),
                              ),
                            ],
                            action,
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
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
                            featured: true,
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
