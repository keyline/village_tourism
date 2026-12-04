import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../models/villager_listing.dart';
import '../../../navigator/app_routes.dart';
import '../../../providers/villager_workspace_provider.dart';

class VillagerListingActions extends StatelessWidget {
  const VillagerListingActions({required this.item, super.key});
  final VillagerListing item;

  void _edit(BuildContext context) => context.pushNamed(
    AppRoutes.villagerEditListing,
    pathParameters: {AppRoutes.listingIdParameter: item.listing.id},
  );

  Future<void> _deactivate(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Deactivate this listing?'),
        content: const Text(
          'The listing will be hidden from travellers. Existing enquiries and registrations stay saved. You can reactivate it later.',
        ),
        actions: [
          TextButton(
            onPressed: () => context.pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => context.pop(true),
            child: const Text('Deactivate listing'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final error = await context.read<VillagerWorkspaceProvider>().deactivate(
      item.listing.id,
    );
    if (!context.mounted) return;
    if (error == null) context.goNamed(AppRoutes.villagerListings);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          error ?? 'Listing deactivated. Existing requests are kept.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.watch<VillagerWorkspaceProvider>().isSaving;
    if (item.status == ListingApprovalStatus.retired) {
      return FilledButton.icon(
        onPressed: busy ? null : () => _edit(context),
        icon: const Icon(Icons.restore_rounded, size: 17),
        label: const Text('Reactivate listing'),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.icon(
          onPressed: busy ? null : () => _edit(context),
          icon: const Icon(Icons.edit_outlined, size: 17),
          label: Text(
            item.status == ListingApprovalStatus.rejected
                ? 'Edit and resubmit'
                : 'Edit listing',
          ),
        ),
        const SizedBox(height: 6),
        TextButton.icon(
          onPressed: busy ? null : () => _deactivate(context),
          icon: const Icon(Icons.pause_circle_outline_rounded, size: 17),
          label: const Text('Deactivate listing'),
        ),
      ],
    );
  }
}
