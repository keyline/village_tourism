import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../navigator/app_routes.dart';
import '../../providers/tourist_activity_provider.dart';
import '../../widgets/account_page_layout.dart';
import '../../widgets/demo_request_notice.dart';
import '../../widgets/request_listing_summary.dart';
import '../activity_details/widgets/activity_record_details.dart';
import '../not_found/not_found_screen.dart';

class RequestConfirmationScreen extends StatelessWidget {
  const RequestConfirmationScreen({required this.activityId, super.key});
  final String activityId;

  void _viewActivity(BuildContext context) => context.goNamed(
    AppRoutes.activity,
    queryParameters: {AppRoutes.activityIdParameter: activityId},
  );

  @override
  Widget build(BuildContext context) {
    final activity = context.watch<TouristActivityProvider>().activityById(
      activityId,
    );
    if (activity == null) return const NotFoundScreen();
    return AccountPageLayout(
      title: 'Request confirmation',
      heading: activity.isEvent ? 'Registration saved' : 'Enquiry saved',
      description: 'Your demo request is ready. Find it any time in My Activity during this app session.',
      icon: Icons.check_circle_outline_rounded,
      onBack: () => _viewActivity(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const DemoRequestNotice(),
          const SizedBox(height: 12),
          RequestListingSummary(listing: activity.listing),
          const SizedBox(height: 16),
          ActivityRecordDetails(activity: activity),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () => _viewActivity(context),
            child: const Text('View My Activity'),
          ),
          const SizedBox(height: 6),
          TextButton(
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: () => context.goNamed(AppRoutes.explore),
            child: const Text('Keep exploring'),
          ),
        ],
      ),
    );
  }
}
