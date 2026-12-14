import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/enquiry_provider.dart';
import '../../providers/notifications_provider.dart';
import '../../providers/tourist_activity_provider.dart';
import '../../providers/tourist_session_provider.dart';
import '../../widgets/demo_request_notice.dart';
import '../../widgets/enquiry_inbox.dart';
import 'widgets/activity_card.dart';
import 'widgets/activity_empty_state.dart';

class ActivityScreen extends StatelessWidget {
  const ActivityScreen({this.requestId, super.key});
  final String? requestId;

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<TouristSessionProvider>().profile;
    final activities = context.watch<TouristActivityProvider>().activities;
    final enquiries = context.watch<EnquiryProvider>();
    return RefreshIndicator(
      onRefresh: () async {
        await Future.wait([
          context.read<NotificationsProvider>().load(refresh: true),
          enquiries.load(refresh: true),
        ]);
      },
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [
              Text(
                'My activity',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 6),
              Text(
                'Your enquiries and host replies.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              if (profile == null)
                const ActivityEmptyState(isGuest: true)
              else ...[
                if (enquiries.items.isNotEmpty ||
                    enquiries.isLoading ||
                    enquiries.error != null)
                  const EnquiryInbox(),
                if (activities.isNotEmpty) ...[
                  const DemoRequestNotice(),
                  const SizedBox(height: 12),
                  for (final activity in activities)
                    ActivityCard(activity: activity),
                ],
                if (enquiries.hasLoaded &&
                    enquiries.items.isEmpty &&
                    activities.isEmpty &&
                    enquiries.error == null)
                  const ActivityEmptyState(),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
