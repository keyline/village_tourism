import 'package:flutter/material.dart';

import '../../widgets/workspace_page.dart';
import '../villager_workspace/widgets/workspace_load_status.dart';

import 'package:provider/provider.dart';

import '../../models/villager_listing.dart';
import '../../providers/villager_workspace_provider.dart';
import '../../screens/not_found/not_found_screen.dart';
import 'widgets/listing_editor_form.dart';

class VillagerListingEditorScreen extends StatelessWidget {
  const VillagerListingEditorScreen({this.listingId, super.key});
  final String? listingId;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<VillagerWorkspaceProvider>();
    if (!provider.canManage) return const SizedBox.shrink();
    if (!provider.hasLoaded) {
      return const WorkspacePage(
        title: 'My listings',
        child: WorkspaceLoadStatus(),
      );
    }
    final item = provider.listingById(listingId);
    if (listingId != null &&
        (item == null || item.status == ListingApprovalStatus.retired)) {
      return const NotFoundScreen();
    }
    if (provider.categories.isEmpty) {
      return const WorkspacePage(
        title: 'Create listing',
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            'No categories are available yet. Please contact the SETU team.',
          ),
        ),
      );
    }
    return ListingEditorForm(key: ValueKey(listingId), item: item);
  }
}
