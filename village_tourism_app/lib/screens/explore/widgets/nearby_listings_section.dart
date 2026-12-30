import 'package:flutter/material.dart';

import '../../../widgets/artwork_image.dart';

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
    final isJharkhand = HeritageIdentity.of(context).usesXdDesign;
    final scale = (MediaQuery.sizeOf(context).width / 430).clamp(.65, 1.2);
    final heading = Text(
      title,
      style: isJharkhand
          ? text.titleLarge?.copyWith(height: 32 / 24)
          : text.titleLarge,
    );
    final location = Text(
      area == null
          ? 'Discover more around your next stop.'
          : catalog.nearMe && !section.isRegionalFallback
          ? 'Within ${TouristCatalogProvider.nearbyRadiusKm} km · In ${directory.state?.label ?? area}'
          : 'In $area',
      style: isJharkhand
          ? text.bodySmall?.copyWith(
              color: JharkhandColors.primary,
              fontSize: 12 * scale,
              fontWeight: FontWeight.w500,
              height: 15 / 12,
              letterSpacing: 0,
            )
          : text.bodySmall,
    );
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
          crossAxisAlignment: isJharkhand
              ? CrossAxisAlignment.start
              : CrossAxisAlignment.center,
          children: [
            Expanded(
              child: isJharkhand
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [heading, location],
                    )
                  : heading,
            ),
            if (section.items.isNotEmpty)
              TextButton(
                key: Key('nearby-$module-view-all'),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.forTheme(
                    context,
                    AppColors.terracotta,
                  ),
                  backgroundColor: isJharkhand
                      ? HeritageIdentity.of(context).backgroundColor
                      : null,
                  side: isJharkhand
                      ? BorderSide(color: JharkhandColors.gold, width: scale)
                      : null,
                  shape: isJharkhand ? const StadiumBorder() : null,
                  minimumSize: isJharkhand
                      ? Size(79 * scale, 25 * scale)
                      : null,
                  padding: isJharkhand
                      ? EdgeInsets.fromLTRB(
                          9 * scale,
                          5 * scale,
                          8 * scale,
                          5 * scale,
                        )
                      : null,
                  textStyle: isJharkhand
                      ? TextStyle(
                          fontFamily: AppTheme.jharkhandFontFamily,
                          fontSize: 12 * scale,
                          height: 15 / 12,
                          fontWeight: FontWeight.w500,
                        )
                      : null,
                ),
                onPressed: () => context.pushNamed(
                  AppRoutes.search,
                  queryParameters: {
                    'module': module,
                    'q': '',
                    if (catalog.nearMe && !section.isRegionalFallback)
                      'near_me': '1',
                  },
                ),
                child: isJharkhand
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('View All'),
                          SizedBox(width: 4 * scale),
                          ArtworkImage(
                            'assets/images/xd-jharkhand-view-all-arrow.svg',
                            width: 11.885 * scale,
                            height: 6.394 * scale,
                            excludeFromSemantics: true,
                          ),
                        ],
                      )
                    : const Text('View all'),
              ),
          ],
        ),
        if (!isJharkhand) location,
        if (section.isRegionalFallback && catalog.nearMe)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'No nearby matches · Showing ${area ?? 'the selected area'}',
              style: text.bodySmall,
            ),
          ),
        SizedBox(height: isJharkhand ? 12 * scale : 12),
        if (area == null ||
            section.error != null ||
            (!section.isLoading && section.items.isEmpty))
          if (HeritageIdentity.of(context).usesXdDesign)
            JharkhandEmptyCard(
              key: Key('nearby-$module-message'),
              imageAsset: 'assets/images/xd-jharkhand-empty-$module.svg',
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
