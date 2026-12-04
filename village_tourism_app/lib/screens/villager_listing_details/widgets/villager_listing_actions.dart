import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../models/villager_listing.dart';
import '../../../navigator/app_routes.dart';
import '../../../providers/villager_workspace_provider.dart';

class VillagerListingActions extends StatelessWidget {
  const VillagerListingActions({required this.item, super.key});
  final VillagerListing item;

  Future<void> _retire(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Retire this listing?'),
        content: const Text(
          'Travellers will no longer see it. Existing enquiries and registrations will remain in your workspace.',
        ),
        actions: [
          TextButton(
            onPressed: () => context.pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => context.pop(true),
            child: const Text('Retire listing'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final error = await context.read<VillagerWorkspaceProvider>().retire(
      item.listing.id,
    );
    if (!context.mounted) return;
    if (error == null) context.goNamed(AppRoutes.villagerListings);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(error ?? 'Listing retired. Existing requests are kept.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (item.status == ListingApprovalStatus.retired) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.icon(
          onPressed: () => context.pushNamed(
            AppRoutes.villagerEditListing,
            pathParameters: {AppRoutes.listingIdParameter: item.listing.id},
          ),
          icon: const Icon(Icons.edit_outlined, size: 17),
          label: Text(
            item.status == ListingApprovalStatus.rejected
                ? 'Edit and resubmit'
                : 'Edit listing',
          ),
        ),
        const SizedBox(height: 6),
        TextButton.icon(
          onPressed: context.watch<VillagerWorkspaceProvider>().isSaving
              ? null
              : () => _retire(context),
          icon: const Icon(Icons.archive_outlined, size: 17),
          label: const Text('Retire listing'),
        ),
      ],
    );
  }
}
