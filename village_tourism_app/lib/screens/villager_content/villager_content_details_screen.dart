import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/villager_content.dart';
import '../../models/tourist_listing.dart';
import '../listing_details/widgets/listing_details_content.dart';
import '../../navigator/app_routes.dart';
import '../../providers/villager_content_provider.dart';
import '../../service/api_error.dart';
import '../../theme/app_theme.dart';
import '../../widgets/workspace_body.dart';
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

  TouristListing _preview(
    VillagerContentRecord record,
    ContentFormDefinition definition,
  ) {
    if (record.preview != null) return record.preview!;
    String value(String name) {
      final field = definition.fields
          .where((field) => field.name == name)
          .firstOrNull;
      return field == null
          ? record.displayValues[name] ?? record.values[name]?.toString() ?? ''
          : _value(field, record);
    }

    List<String> labels(String name) =>
        value(name).split(', ').where((item) => item.isNotEmpty).toList();
    final types = switch (record.module) {
      'accommodations' => labels('accommodation_type_id'),
      'offerings' || 'local-businesses' => labels('offering_type_ids'),
      _ => List<String>.from(record.values['types'] as List? ?? const []),
    };
    final details = <String, String>{};
    if (record.module == 'tours' && value('community_ids').isNotEmpty) {
      details['Communities'] = value('community_ids');
    }
    if (record.module == 'accommodations') {
      details['Taluka/Block'] = value('taluka_id');
    }
    if (record.module == 'offerings') {
      details['Location details'] = value('location_text');
    }
    if (record.module == 'local-businesses') {
      details['Product categories'] = value('product_category_ids');
      details['Contact person'] = value('contact_person');
    }
    if (record.module == 'events') {
      final suffix = record.values['time_mode'] == 'months' ? 'month' : 'date';
      details['When'] = [
        value('from_$suffix'),
        value('to_$suffix'),
      ].where((item) => item.isNotEmpty).toSet().join(' \u2013 ');
    }
    details.removeWhere((_, value) => value.isEmpty);
    return TouristListing(
      id: record.id,
      module: record.module,
      name: record.name,
      state: value('state_id'),
      district: value('district_id'),
      stateId: int.tryParse('${record.values['state_id']}'),
      districtId: int.tryParse('${record.values['district_id']}'),
      villages: labels('village_ids'),
      types: types,
      communities: record.module == 'tours'
          ? labels('community_ids')
          : const [],
      description: record.values['description'] as String? ?? '',
      descriptionHtml: record.descriptionHtml,
      details: details,
      videos: List<String>.from(
        record.values['youtube_video_urls'] as List? ?? const [],
      ),
      email: record.values['email'] as String?,
      website: (record.values['website'] ?? record.values['link']) as String?,
    );
  }

  Widget _ownerStatus(VillagerContentRecord record) => Wrap(
    spacing: 8,
    runSpacing: 4,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      ContentStatusBadge(status: record.status),
      if (record.status != ContentStatus.approved)
        Text('Private preview', style: Theme.of(context).textTheme.bodySmall),
      Text(
        'Updated ${DateFormat('d MMM yyyy, h:mm a').format(record.updatedAt.toLocal())}',
        style: Theme.of(context).textTheme.bodySmall,
      ),
    ],
  );

  Widget _editAction(VillagerContentRecord record) => DecoratedBox(
    decoration: BoxDecoration(
      color: Theme.of(context).scaffoldBackgroundColor,
      border: Border(
        top: BorderSide(color: AppColors.forTheme(context, AppColors.line)),
      ),
    ),
    child: SafeArea(
      top: false,
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 840),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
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
            ),
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _content,
    builder: (context, snapshot) => WorkspacePage(
      title: snapshot.data?.record.name ?? 'Listing preview',
      onBack: () => context.canPop()
          ? context.pop()
          : context.goNamed(
              AppRoutes.villagerContentSection,
              pathParameters: {'module': widget.module},
            ),
      bottomNavigationBar:
          snapshot.connectionState == ConnectionState.done &&
              snapshot.hasData &&
              !snapshot.hasError
          ? _editAction(snapshot.data!.record)
          : null,
      child: snapshot.hasError
          ? WorkspaceBody(
              children: [
                Text(apiErrorMessage(snapshot.error!)),
                TextButton(onPressed: _refresh, child: const Text('Retry')),
              ],
            )
          : !snapshot.hasData ||
                snapshot.connectionState != ConnectionState.done
          ? const Center(child: CircularProgressIndicator())
          : ListingDetailsContent(
              listing: _preview(
                snapshot.data!.record,
                snapshot.data!.definition,
              ),
              onRefresh: _refresh,
              gallery: ContentPreviewGallery(
                key: ValueKey((
                  snapshot.data!.record.module,
                  snapshot.data!.record.id,
                  snapshot.data!.record.version,
                )),
                record: snapshot.data!.record,
              ),
              ownerStatus: _ownerStatus(snapshot.data!.record),
            ),
    ),
  );
}
