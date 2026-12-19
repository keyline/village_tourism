import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../providers/villager_workspace_provider.dart';

import '../../models/attraction.dart';
import '../../models/listing.dart';
import '../../navigator/app_routes.dart';
import '../../theme/app_theme.dart';
import '../../theme/heritage_theme.dart';
import '../../widgets/app_image.dart';
import '../../widgets/listing_preview_sheet.dart';
import '../../widgets/listing_price.dart';

class AttractionDetailsScreen extends StatelessWidget {
  const AttractionDetailsScreen({required this.attraction, super.key});

  final Attraction attraction;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final experiences = context
        .watch<VillagerWorkspaceProvider>()
        .publicListings
        .where(
          (listing) =>
              listing.state.id == attraction.state.id &&
              attraction.villages.any(
                (village) => village.id == listing.village.id,
              ),
        );

    return HeritageScaffold(
      appBar: AppBar(
        flexibleSpace: const HeritageAppBarBackground(),
        actions: heritageAppBarActions(context),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        surfaceTintColor: Colors.transparent,
        title: Text(
          'Attraction details',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style:
              Theme.of(context).appBarTheme.titleTextStyle ??
              text.titleSmall?.copyWith(
                color: Theme.of(context).colorScheme.primary,
              ),
        ),
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_rounded, size: 21),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.goNamed(AppRoutes.explore);
            }
          },
        ),
      ),
      body: SafeArea(
        top: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 840),
            child: SingleChildScrollView(
              key: ValueKey(attraction.id),
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: AspectRatio(
                      aspectRatio: 1.75,
                      child: AppImage(asset: attraction.image),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.forTheme(
                        context,
                        JharkhandColors.highlight,
                      ),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      attraction.category,
                      style: text.labelSmall?.copyWith(
                        color: AppColors.forTheme(
                          context,
                          JharkhandColors.primary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(attraction.name, style: text.titleLarge),
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: EdgeInsets.only(top: 1),
                        child: Icon(
                          Icons.place_outlined,
                          size: 15,
                          color: AppColors.forTheme(
                            context,
                            JharkhandColors.primary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          '${attraction.place}, ${attraction.state.label}',
                          style: text.bodySmall,
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 32),
                  Text('About this attraction', style: text.titleMedium),
                  const SizedBox(height: 8),
                  Text(attraction.description, style: text.bodyMedium),
                  const SizedBox(height: 20),
                  Text('Highlights', style: text.titleMedium),
                  const SizedBox(height: 10),
                  for (final highlight in attraction.highlights)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: EdgeInsets.only(top: 2),
                            child: Icon(
                              Icons.check_circle_outline_rounded,
                              color: AppColors.forTheme(
                                context,
                                JharkhandColors.primary,
                              ),
                              size: 15,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(highlight, style: text.bodyMedium),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 12),
                  Text('Nearby villages', style: text.titleMedium),
                  const SizedBox(height: 4),
                  Text(
                    'Connect your visit with local life in ${attraction.state.label}.',
                    style: text.bodySmall,
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final village in attraction.villages)
                        Chip(
                          avatar: Icon(
                            Icons.cottage_outlined,
                            size: 16,
                            color: AppColors.forTheme(
                              context,
                              JharkhandColors.primary,
                            ),
                          ),
                          label: Text(village.name),
                          labelStyle: text.labelMedium,
                          backgroundColor: Colors.white,
                          side: BorderSide(
                            color: AppColors.forTheme(context, AppColors.line),
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Text('Local experiences', style: text.titleMedium),
                  const SizedBox(height: 4),
                  Text(
                    'Made, hosted and shared by nearby communities.',
                    style: text.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  for (final listing in experiences)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _ExperienceTile(listing: listing),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ExperienceTile extends StatelessWidget {
  const _ExperienceTile({required this.listing});

  final Listing listing;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: AppColors.forTheme(context, AppColors.line)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(10),
        horizontalTitleGap: 10,
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            width: 56,
            height: 56,
            child: AppImage(asset: listing.image),
          ),
        ),
        title: Text(
          listing.title,
          style: text.titleSmall,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${listing.village.name} · ${listing.type.label}',
                style: text.bodySmall,
              ),
              const SizedBox(height: 4),
              Text(
                '${listingPrice(listing)}${listing.priceUnit.isEmpty ? '' : ' / ${listing.priceUnit}'}',
                style: text.labelLarge?.copyWith(
                  color: AppColors.forTheme(context, JharkhandColors.primary),
                ),
              ),
            ],
          ),
        ),
        trailing: Icon(
          Icons.chevron_right_rounded,
          color: AppColors.forTheme(context, AppColors.muted),
          size: 18,
        ),
        onTap: () => showListingPreview(context, listing),
      ),
    );
  }
}
