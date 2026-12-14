import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/villager_content.dart';
import '../../navigator/app_routes.dart';
import '../../providers/villager_content_provider.dart';
import '../../service/api_error.dart';
import '../../theme/app_theme.dart';
import '../../widgets/workspace_body.dart';
import '../../widgets/listing_description.dart';
import '../../widgets/workspace_page.dart';
import 'content_preview_media.dart';
import 'content_status_badge.dart';

class VillagerContentDetailsScreen extends StatefulWidget {
  const VillagerContentDetailsScreen({
    required this.module,
    required this.recordId,
    super.key,
  });
  final String module;
  final int recordId;
  @override
  State<VillagerContentDetailsScreen> createState() =>
      _VillagerContentDetailsScreenState();
}

class _VillagerContentDetailsScreenState
    extends State<VillagerContentDetailsScreen> {
  late Future<
    ({VillagerContentRecord record, ContentFormDefinition definition})
  >
  _content;

  @override
  void initState() {
    super.initState();
    _content = _load();
  }

  Future<({VillagerContentRecord record, ContentFormDefinition definition})>
  _load() async {
    final provider = context.read<VillagerContentProvider>();
    final results = await Future.wait<Object>([
      provider.record(widget.module, widget.recordId),
      provider.options(widget.module),
    ]);
    return (
      record: results[0] as VillagerContentRecord,
      definition: results[1] as ContentFormDefinition,
    );
  }

  Future<void> _refresh() async {
    setState(() {
      _content = _load();
    });
    await _content.then<void>((_) {}).catchError((Object _) {});
  }

  Future<void> _edit() async {
    await context.pushNamed(
      AppRoutes.villagerEditContent,
      pathParameters: {
        'module': widget.module,
        'contentId': '${widget.recordId}',
      },
    );
    if (mounted) await _refresh();
  }

  String _value(ContentField field, VillagerContentRecord record) {
    final display = record.displayValues[field.name];
    if (display != null) return display;
    final value = record.values[field.name];
    if (value == null) return '';
    String label(dynamic item) =>
        field.options
            .where((option) => option.value == item.toString())
            .firstOrNull
            ?.label ??
        (field.options.isEmpty || field.name == 'types'
            ? item.toString()
            : 'Unavailable option');
    if (value is List) return value.map(label).join(', ');
    if (field.kind == 'date') {
      final date = DateTime.tryParse(value.toString());
      return date == null
          ? value.toString()
          : DateFormat('d MMM yyyy').format(date);
    }
    return label(value);
  }

  @override
  Widget build(BuildContext context) => WorkspacePage(
    title: 'Listing preview',
    onBack: () => context.canPop()
        ? context.pop()
        : context.goNamed(
            AppRoutes.villagerContentSection,
            pathParameters: {'module': widget.module},
          ),
    child: FutureBuilder(
      future: _content,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return WorkspaceBody(
            children: [
              Text(apiErrorMessage(snapshot.error!)),
              TextButton(onPressed: _refresh, child: const Text('Retry')),
            ],
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final record = snapshot.data!.record;
        final definition = snapshot.data!.definition;
        final text = Theme.of(context).textTheme;
        final details = definition.fields.where(
          (field) =>
              ![
                'name',
                'description',
                'short_description',
                'category_id',
                'youtube_video_urls',
              ].contains(field.name) &&
              field.visible(record.values) &&
              _value(field, record).isNotEmpty,
        );
        final videos = List<String>.from(
          record.values['youtube_video_urls'] as List? ?? const [],
        );
        return WorkspaceBody(
          onRefresh: _refresh,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: AppColors.sage,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.lock_outline_rounded,
                    size: 16,
                    color: AppColors.forest,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      record.status == ContentStatus.approved
                          ? 'Owner preview'
                          : 'Private preview. Visible to visitors after approval.',
                      style: text.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            ContentPreviewGallery(
              key: ValueKey('${record.module}-${record.id}-${record.version}'),
              record: record,
            ),
            const SizedBox(height: 16),
            Text(
              definition.singularLabel,
              style: text.labelMedium?.copyWith(color: AppColors.forest),
            ),
            const SizedBox(height: 5),
            Text(record.name, style: text.headlineMedium),
            if (record.locationLabel.isNotEmpty) ...[
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.place_outlined,
                    size: 17,
                    color: AppColors.forest,
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(record.locationLabel, style: text.bodyMedium),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ContentStatusBadge(status: record.status),
                Text(
                  'Updated ${DateFormat('d MMM yyyy, h:mm a').format(record.updatedAt.toLocal())}',
                  style: text.bodySmall,
                ),
              ],
            ),
            if ((record.values['short_description'] as String? ?? '')
                .isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(
                record.values['short_description'] as String,
                style: text.bodyLarge,
              ),
            ],
            if ((record.values['description'] as String? ?? '').isNotEmpty) ...[
              const Divider(height: 28),
              Text(
                'About this ${definition.singularLabel.toLowerCase()}',
                style: text.titleMedium,
              ),
              const SizedBox(height: 8),
              ListingDescription(
                text: record.values['description'] as String,
                html: record.descriptionHtml,
              ),
            ],
            if (details.isNotEmpty) ...[
              const Divider(height: 28),
              Text('Details', style: text.titleMedium),
              const SizedBox(height: 8),
              for (final field in details)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 2,
                        child: Text(field.label, style: text.bodySmall),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 3,
                        child: _detailValue(field, _value(field, record)),
                      ),
                    ],
                  ),
                ),
            ],
            if (videos.isNotEmpty) ...[
              const Divider(height: 28),
              Text('Videos', style: text.titleMedium),
              ContentPreviewVideos(urls: videos),
            ],
            const SizedBox(height: 24),
            FilledButton.icon(
              key: const Key('edit-preview-content'),
              onPressed: _edit,
              icon: Icon(
                record.status == ContentStatus.deactivated
                    ? Icons.refresh_rounded
                    : Icons.edit_outlined,
                size: 18,
              ),
              label: Text(
                record.status == ContentStatus.deactivated
                    ? 'Reactivate for review'
                    : 'Edit listing',
              ),
            ),
          ],
        );
      },
    ),
  );

  Widget _detailValue(ContentField field, String value) {
    Uri? uri;
    if (field.kind == 'url') {
      uri = Uri.tryParse(value.contains('://') ? value : 'https://$value');
    } else if (field.kind == 'phone') {
      uri = Uri(scheme: 'tel', path: value);
    } else if (field.kind == 'email') {
      uri = Uri(scheme: 'mailto', path: value);
    }
    final target = uri;
    return target != null &&
            ['https', 'http', 'tel', 'mailto'].contains(target.scheme)
        ? InkWell(
            onTap: () => openContentLink(context, target),
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.forest,
                decoration: TextDecoration.underline,
              ),
            ),
          )
        : SelectableText(value, style: Theme.of(context).textTheme.bodyMedium);
  }
}
