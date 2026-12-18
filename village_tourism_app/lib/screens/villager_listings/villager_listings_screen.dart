import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../providers/notifications_provider.dart';

import '../../models/villager_listing.dart';
import '../../navigator/app_routes.dart';
import '../../providers/villager_content_provider.dart';
import '../../providers/villager_onboarding_provider.dart';
import '../../providers/villager_workspace_provider.dart';
import '../../widgets/workspace_body.dart';
import '../villager_workspace/widgets/workspace_load_status.dart';
import '../villager_content/content_module_cards.dart';
import '../villager_workspace/widgets/workspace_listing_card.dart';

class VillagerListingsScreen extends StatefulWidget {
  const VillagerListingsScreen({this.initialStatus, super.key});
  final ListingApprovalStatus? initialStatus;
  @override
  State<VillagerListingsScreen> createState() => _VillagerListingsScreenState();
}

class _VillagerListingsScreenState extends State<VillagerListingsScreen> {
  late ListingApprovalStatus? _status = widget.initialStatus;
  @override
  Widget build(BuildContext context) {
    final provider = context.watch<VillagerWorkspaceProvider>();
    final name =
        context
            .watch<VillagerOnboardingProvider>()
            .application
            ?.registration
            .name
            .trim() ??
        '';
    final items = provider.listings.where(
      (item) => _status == null || item.status == _status,
    );
    return WorkspaceBody(
      onRefresh: () async {
        await Future.wait([
          context.read<NotificationsProvider>().load(refresh: true),
          provider.refresh(),
          context.read<VillagerContentProvider>().loadModules(),
        ]);
      },
      children: [
        const WorkspaceLoadStatus(),
        Text(
          name.isEmpty ? 'Welcome back' : 'Welcome back, $name',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: () => context.pushNamed(AppRoutes.villagerContentChooser),
          icon: const Icon(Icons.add_rounded, size: 18),
          label: const Text('Create listing'),
        ),
        const SizedBox(height: 16),
        if (widget.initialStatus case final status?) ...[
          Row(
            children: [
              Expanded(
                child: Text(
                  '${status.label} listings',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              TextButton(
                onPressed: () => context.goNamed(AppRoutes.villagerListings),
                child: const Text('View all'),
              ),
            ],
          ),
          const SizedBox(height: 8),
        ],
        ContentModuleCards(
          onSelected: (module) => context.pushNamed(
            AppRoutes.villagerContentSection,
            pathParameters: {'module': module.id},
            queryParameters: {
              if (widget.initialStatus case final status?)
                'status': status.name,
            },
          ),
        ),
        if (provider.listings.isNotEmpty) ...[
          Text(
            'Earlier listings',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 10),
          Text(
            'Every new listing and edit is reviewed before travellers can see it.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              ChoiceChip(
                label: const Text('All'),
                selected: _status == null,
                onSelected: (_) => setState(() => _status = null),
              ),
              for (final status in ListingApprovalStatus.values)
                ChoiceChip(
                  label: Text(status.label),
                  selected: _status == status,
                  onSelected: (_) => setState(() => _status = status),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (provider.hasLoaded && items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(
                switch (_status) {
                  null => 'No listings yet.',
                  ListingApprovalStatus.pending =>
                    'No listings awaiting review.',
                  ListingApprovalStatus.approved => 'No approved listings.',
                  ListingApprovalStatus.rejected => 'No listings need changes.',
                  ListingApprovalStatus.retired => 'No inactive listings.',
                },
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          for (final item in items) WorkspaceListingCard(item: item),
        ],
      ],
    );
  }
}
