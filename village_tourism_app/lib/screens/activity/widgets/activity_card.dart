import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../models/tourist_activity.dart';
import '../../../navigator/app_routes.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/app_image.dart';
import 'activity_status_badge.dart';

class ActivityCard extends StatelessWidget {
  const ActivityCard({required this.activity, super.key});
  final TouristActivity activity;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final listing = activity.listing;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: AppColors.forTheme(context, AppColors.line)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.pushNamed(
          AppRoutes.activityDetails,
          pathParameters: {AppRoutes.activityIdParameter: activity.id},
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(activity.kindLabel, style: text.labelMedium),
                  ActivityStatusBadge(status: activity.status),
                  if (activity.isSample) Text('Sample', style: text.bodySmall),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: SizedBox(
                      width: 52,
                      height: 52,
                      child: AppImage(asset: listing.image, thumbnail: true),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(listing.title, style: text.titleSmall),
                        const SizedBox(height: 3),
                        Text(
                          '${listing.village.name}, ${listing.state.label}',
                          style: text.bodySmall,
                        ),
                        Text(
                          DateFormat('d MMM yyyy').format(activity.createdAt),
                          style: text.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'View enquiry →',
                style: text.labelMedium?.copyWith(
                  color: AppColors.forTheme(context, JharkhandColors.primary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
