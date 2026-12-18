import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../providers/notifications_provider.dart';

import '../../models/villager_listing.dart';
import '../../providers/villager_content_provider.dart';
import '../../providers/enquiry_provider.dart';
import '../../navigator/app_routes.dart';
import '../../providers/villager_onboarding_provider.dart';
import '../../providers/villager_workspace_provider.dart';
import '../../widgets/account_option_card.dart';
import '../../widgets/workspace_body.dart';
import '../villager_workspace/widgets/workspace_load_status.dart';
import 'widgets/workspace_listing_card.dart';
import 'widgets/workspace_stats.dart';

class VillagerDashboardScreen extends StatelessWidget {
  const VillagerDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<VillagerWorkspaceProvider>();
    final registration = context
        .watch<VillagerOnboardingProvider>()
        .application
        ?.registration;
    if (!provider.canManage || registration == null) {
      return const SizedBox.shrink();
    }
    final text = Theme.of(context).textTheme;
    final content = context.watch<VillagerContentProvider>();
    final enquiries = context.watch<EnquiryProvider>();
    return WorkspaceBody(
      onRefresh: () async {
        await Future.wait([
          context.read<NotificationsProvider>().load(refresh: true),
          provider.refresh(),
          content.loadModules(),
          enquiries.load(refresh: true),
        ]);
      },
      children: [
        const WorkspaceLoadStatus(),
        Text('Hello, ${registration.name}', style: text.titleLarge),
        const SizedBox(height: 4),
        Text(
          '${registration.locationLabel} · Profile approved',
          style: text.bodySmall,
        ),
        const SizedBox(height: 12),
        Text(
          'Manage your listings and track their review status.',
          style: text.bodySmall,
        ),
        const SizedBox(height: 12),
        WorkspaceStats(
          onSelected: (label) => label == 'New enquiries'
              ? context.goNamed(AppRoutes.villagerEnquiries)
              : context.goNamed(
                  AppRoutes.villagerListings,
                  queryParameters: {
                    'status': label == 'Approved listings'
                        ? 'approved'
                        : 'pending',
                  },
                ),
          values: {
            'Approved listings':
                content.count('approved') +
                provider.listings
                    .where(
                      (item) => item.status == ListingApprovalStatus.approved,
                    )
                    .length,
            'Awaiting review':
                content.count('pending') +
                provider.listings
                    .where(
                      (item) => item.status == ListingApprovalStatus.pending,
                    )
                    .length,
            'New enquiries':
                enquiries.total +
                provider.received.where((item) => !item.hasReply).length,
          },
        ),
        const SizedBox(height: 14),
        FilledButton.icon(
          onPressed: () => context.pushNamed(AppRoutes.villagerContentChooser),
          icon: const Icon(Icons.add_rounded, size: 18),
          label: const Text('Create listing'),
        ),
        const SizedBox(height: 10),
        AccountOptionCard(
          title: 'Received enquiries',
          description: 'Read requests and send a reply to the traveller.',
          icon: Icons.mail_outline_rounded,
          onTap: () => context.goNamed(AppRoutes.villagerEnquiries),
        ),
        const SizedBox(height: 20),
        if (provider.listings.isNotEmpty) ...[
          Text('Earlier listings', style: text.titleMedium),
          const SizedBox(height: 8),
          for (final item in provider.listings.take(3))
            WorkspaceListingCard(item: item),
        ],
        TextButton(
          onPressed: () => context.goNamed(AppRoutes.villagerListings),
          child: const Text('View all listings'),
        ),
      ],
    );
  }
}
