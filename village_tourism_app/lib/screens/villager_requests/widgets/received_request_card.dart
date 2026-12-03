import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../models/tourist_activity.dart';
import '../../../navigator/app_routes.dart';
import '../../../theme/app_theme.dart';

class ReceivedRequestCard extends StatelessWidget {
  const ReceivedRequestCard({required this.request, super.key});
  final TouristActivity request;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        margin: EdgeInsets.zero,
        elevation: 0,
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: ValueKey('received-${request.id}'),
          onTap: () => context.pushNamed(
            AppRoutes.villagerRequestDetails,
            pathParameters: {AppRoutes.activityIdParameter: request.id},
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: Text(request.name, style: text.titleSmall)),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        request.isEvent
                            ? 'Registered'
                            : request.hasReply
                            ? 'Replied'
                            : 'New enquiry',
                        style: text.labelSmall?.copyWith(
                          color: AppColors.forest,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(request.listing.title, style: text.bodySmall),
                if (!request.isEvent) ...[
                  const SizedBox(height: 6),
                  Text(
                    request.message,
                    style: text.bodyMedium,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: 6),
                Text(
                  DateFormat('d MMM yyyy · h:mm a').format(request.createdAt),
                  style: text.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
