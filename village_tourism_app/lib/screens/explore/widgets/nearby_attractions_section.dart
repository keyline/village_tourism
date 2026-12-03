import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../data/demo_attractions.dart';
import '../../../models/attraction.dart';
import '../../../models/tourism_state.dart';
import '../../../models/village.dart';
import '../../../navigator/app_routes.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/app_image.dart';

class NearbyAttractionsSection extends StatelessWidget {
  const NearbyAttractionsSection({
    required this.state,
    this.village,
    super.key,
  });

  final TourismState state;
  final Village? village;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final attractions = nearbyAttractions(state: state, village: village);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Nearby Attraction', style: text.titleMedium),
        const SizedBox(height: 4),
        Text(
          village != null
              ? 'Places to explore around ${village!.name}.'
              : 'Discover more in ${state.label}.',
          style: text.bodySmall,
        ),
        const SizedBox(height: 10),
        if (attractions.isEmpty)
          Container(
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 140),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.sage,
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.centerLeft,
            child: Text(
              'More places to discover here soon.',
              style: text.bodySmall,
            ),
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final cardWidth = (constraints.maxWidth * 0.55)
                  .clamp(168.0, 200.0)
                  .toDouble();
              return SingleChildScrollView(
                key: ValueKey((state.id, village?.id)),
                scrollDirection: Axis.horizontal,
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 10,
                    children: [
                      for (final attraction in attractions)
                        SizedBox(
                          width: cardWidth,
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

  final Attraction attraction;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.line),
      ),
      child: InkWell(
        onTap: () {
          FocusManager.instance.primaryFocus?.unfocus();
          context.pushNamed(
            AppRoutes.attractionDetails,
            pathParameters: {AppRoutes.attractionIdParameter: attraction.id},
          );
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(12),
              ),
              child: SizedBox(
                height: 92,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    AppImage(asset: attraction.image),
                    Positioned(
                      left: 8,
                      top: 8,
                      right: 8,
                      child: Align(
                        alignment: Alignment.topLeft,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            attraction.category,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.labelSmall?.copyWith(
                              color: AppColors.forest,
                              fontSize: 9,
                              letterSpacing: 0,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    attraction.name,
                    style: text.titleSmall?.copyWith(fontSize: 12, height: 1.3),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 5),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 2),
                        child: Icon(
                          Icons.place_outlined,
                          size: 12,
                          color: AppColors.muted,
                        ),
                      ),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          '${attraction.place}, ${attraction.state.label}',
                          style: text.bodySmall?.copyWith(
                            fontSize: 10,
                            height: 1.35,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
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
