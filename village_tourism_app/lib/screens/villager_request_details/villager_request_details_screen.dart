import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../providers/villager_workspace_provider.dart';
import '../../navigator/app_routes.dart';
import '../../widgets/request_listing_summary.dart';
import '../../widgets/workspace_body.dart';
import '../../widgets/workspace_page.dart';
import '../activity_details/widgets/host_reply_card.dart';
import '../listing_details/widgets/listing_event_schedule.dart';
import '../not_found/not_found_screen.dart';
import 'widgets/enquiry_reply_form.dart';

class VillagerRequestDetailsScreen extends StatelessWidget {
  const VillagerRequestDetailsScreen({required this.requestId, super.key});
  final String requestId;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<VillagerWorkspaceProvider>();
    if (!provider.canManage) return const SizedBox.shrink();
    final request = provider.requestById(requestId);
    if (request == null) return const NotFoundScreen();
    final text = Theme.of(context).textTheme;
    return WorkspacePage(
      fallbackRoute: request.isEvent
          ? AppRoutes.villagerRegistrations
          : AppRoutes.villagerEnquiries,
      title: request.kindLabel,
      child: WorkspaceBody(
        children: [
          RequestListingSummary(listing: request.listing),
          const SizedBox(height: 16),
          Text(request.name, style: text.titleMedium),
          const SizedBox(height: 6),
          SelectableText(request.email, style: text.bodyMedium),
          const SizedBox(height: 4),
          SelectableText(
            request.phone.isEmpty ? 'Phone number not provided' : request.phone,
            style: text.bodySmall,
          ),
          const SizedBox(height: 6),
          Text(
            'Received ${DateFormat('d MMM yyyy · h:mm a').format(request.createdAt)}',
            style: text.bodySmall,
          ),
          Text('Reference: ${request.id}', style: text.bodySmall),
          const Divider(height: 28),
          if (request.isEvent) ...[
            Text('Registration confirmed', style: text.titleSmall),
            const SizedBox(height: 12),
            ListingEventSchedule(listing: request.listing),
          ] else ...[
            Text('Enquiry', style: text.titleSmall),
            const SizedBox(height: 8),
            Text(request.message, style: text.bodyMedium),
            const SizedBox(height: 20),
            if (request.hasReply)
              HostReplyCard(activity: request)
            else
              EnquiryReplyForm(requestId: request.id),
          ],
        ],
      ),
    );
  }
}
