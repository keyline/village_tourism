import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../navigator/app_routes.dart';
import '../../providers/tourist_activity_provider.dart';
import '../../widgets/account_page_layout.dart';
import '../../widgets/demo_request_notice.dart';
import '../../widgets/request_listing_summary.dart';
import '../not_found/not_found_screen.dart';
import 'widgets/activity_record_details.dart';

class ActivityDetailsScreen extends StatelessWidget {
  const ActivityDetailsScreen({required this.activityId, super.key});
  final String activityId;

  @override
  Widget build(BuildContext context) {
    final activity = context.watch<TouristActivityProvider>().activityById(
      activityId,
    );
    if (activity == null) return const NotFoundScreen();
    return AccountPageLayout(
      title: activity.kindLabel,
      heading: activity.isEvent ? 'Your event registration' : 'Your enquiry',
      description: 'Review your request and its current status.',
      icon: activity.isEvent
          ? Icons.event_available_outlined
          : Icons.mail_outline_rounded,
      onBack: () => context.canPop()
          ? context.pop()
          : context.goNamed(AppRoutes.activity),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const DemoRequestNotice(),
          const SizedBox(height: 12),
          RequestListingSummary(listing: activity.listing),
          const SizedBox(height: 16),
          ActivityRecordDetails(activity: activity),
          const SizedBox(height: 16),
          OutlinedButton(
            style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: () => context.pushNamed(
              AppRoutes.listingDetails,
              pathParameters: {
                AppRoutes.listingIdParameter: activity.listing.id,
              },
            ),
            child: const Text('View listing'),
          ),
        ],
      ),
    );
  }
}
