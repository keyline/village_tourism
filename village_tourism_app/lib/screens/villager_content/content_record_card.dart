import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/villager_content.dart';
import '../../theme/app_theme.dart';
import '../../theme/listing_icons.dart';
import 'content_photo_fields.dart';
import 'content_status_badge.dart';

class ContentRecordCard extends StatelessWidget {
  const ContentRecordCard({
    required this.record,
    required this.onView,
    required this.onEdit,
    required this.onDeactivate,
    this.busy = false,
    super.key,
  });
  final VillagerContentRecord record;
  final VoidCallback onView;
  final VoidCallback onEdit;
  final VoidCallback onDeactivate;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final inactive = record.status == ContentStatus.deactivated;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        border: Border.all(color: AppColors.forTheme(context, AppColors.line)),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 4, 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 66,
                  height: 66,
                  child: record.photos.isNotEmpty
                      ? ContentPhotoPreview(
                          key: ValueKey(
                            '${record.module}-${record.id}-${record.photos.first.id}',
                          ),
                          module: record.module,
                          recordId: record.id,
                          photoId: record.photos.first.id,
                        )
                      : DecoratedBox(
                          decoration: BoxDecoration(
                            color: Theme.of(context)
                                .colorScheme
                                .primaryContainer,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            listingModuleIcon(record.module),
                            color: Theme.of(context).colorScheme.primary,
                            size: 28,
                          ),
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: InkWell(
                    onTap: onView,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          record.name,
                          style: text.titleSmall,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (record.locationLabel.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            record.locationLabel,
                            style: text.bodySmall,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                        const SizedBox(height: 7),
                        ContentStatusBadge(status: record.status),
                      ],
                    ),
                  ),
                ),
                if (!inactive)
                  PopupMenuButton<String>(
                    tooltip: 'More options for ${record.name}',
                    enabled: !busy,
                    padding: EdgeInsets.zero,
                    icon: const Icon(Icons.more_vert_rounded, size: 20),
                    onSelected: (_) => onDeactivate(),
                    itemBuilder: (_) => [
                      const PopupMenuItem(
                        value: 'deactivate',
                        child: Text('Deactivate'),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              'Updated ${DateFormat('d MMM yyyy').format(record.updatedAt.toLocal())}',
              style: text.bodySmall,
            ),
          ),
          const Divider(height: 20, indent: 12, endIndent: 12),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
            child: Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                FilledButton.tonalIcon(
                  key: Key('view-content-${record.id}'),
                  onPressed: onView,
                  icon: const Icon(Icons.visibility_outlined, size: 17),
                  label: const Text('View'),
                ),
                TextButton.icon(
                  key: Key('edit-content-${record.id}'),
                  onPressed: busy ? null : onEdit,
                  icon: Icon(
                    inactive ? Icons.refresh_rounded : Icons.edit_outlined,
                    size: 17,
                  ),
                  label: Text(inactive ? 'Reactivate for review' : 'Edit'),
                ),
                if (busy)
                  const Padding(
                    padding: EdgeInsets.all(12),
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
