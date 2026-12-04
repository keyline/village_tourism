import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../providers/villager_workspace_provider.dart';

class WorkspaceLoadStatus extends StatelessWidget {
  const WorkspaceLoadStatus({super.key});
  @override
  Widget build(BuildContext context) {
    final provider = context.watch<VillagerWorkspaceProvider>();
    if (provider.isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: LinearProgressIndicator(minHeight: 2),
      );
    }
    if (provider.error == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              provider.error!,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          TextButton(onPressed: provider.refresh, child: const Text('Retry')),
        ],
      ),
    );
  }
}
