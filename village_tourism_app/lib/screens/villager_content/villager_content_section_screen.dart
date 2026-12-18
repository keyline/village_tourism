import 'package:flutter/material.dart';

import '../../widgets/artwork_image.dart';

import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../models/villager_content.dart';
import '../../models/tourist_listing.dart';
import '../../navigator/app_routes.dart';
import '../../providers/villager_content_provider.dart';
import '../../service/api_error.dart';
import '../../theme/heritage_theme.dart';
import '../../widgets/workspace_body.dart';
import '../../widgets/workspace_page.dart';
import 'content_record_card.dart';

class VillagerContentSectionScreen extends StatefulWidget {
  const VillagerContentSectionScreen({
    required this.module,
    this.initialStatus,
    super.key,
  });
  final String module;
  final ContentStatus? initialStatus;
  @override
  State<VillagerContentSectionScreen> createState() =>
      _VillagerContentSectionScreenState();
}

class _VillagerContentSectionScreenState
    extends State<VillagerContentSectionScreen> {
  late Future<List<VillagerContentRecord>> _records;
  late ContentStatus? _status = widget.initialStatus;
  int? _busyId;
  @override
  void initState() {
    super.initState();
    _records = context.read<VillagerContentProvider>().records(widget.module);
  }

  Future<void> _refresh() async {
    final provider = context.read<VillagerContentProvider>();
    setState(() {
      _records = provider.records(widget.module);
    });
    await Future.wait<void>([
      _records.then<void>((_) {}).catchError((Object _) {}),
      provider.loadModules(),
    ]);
  }

  Future<void> _deactivate(VillagerContentRecord record) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Deactivate listing?'),
        content: const Text(
          'This listing will be hidden. You can resubmit it for approval later.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Deactivate'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busyId = record.id);
    try {
      await context.read<VillagerContentProvider>().deactivate(record);
      if (mounted) await _refresh();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(apiErrorMessage(error))));
      }
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _open(String route, VillagerContentRecord record) async {
    await context.pushNamed(
      route,
      pathParameters: {'module': widget.module, 'contentId': '${record.id}'},
    );
    if (mounted) await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final modules = context.watch<VillagerContentProvider>().modules;
    final label =
        modules.where((item) => item.id == widget.module).firstOrNull?.label ??
        'My listings';
    final singular = listingModuleLabel(widget.module);
    final plural = listingModuleLabel(
      widget.module,
      plural: true,
    ).toLowerCase();
    final text = Theme.of(context).textTheme;
    final isJharkhand = HeritageIdentity.of(context).usesXdDesign;
    final primary = Theme.of(context).colorScheme.primary;
    return WorkspacePage(
      title: label,
      child: WorkspaceBody(
        onRefresh: _refresh,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Your $plural', style: text.titleLarge),
                    const SizedBox(height: 3),
                    Text(
                      'Track reviews and manage your $plural.',
                      style: text.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: FilledButton.icon(
                  key: const Key('add-content'),
                  onPressed: () async {
                    await context.pushNamed(
                      AppRoutes.villagerCreateContent,
                      pathParameters: {'module': widget.module},
                    );
                    if (mounted) await _refresh();
                  },
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text('Create $singular', textAlign: TextAlign.center),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          FutureBuilder<List<VillagerContentRecord>>(
            future: _records,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Column(
                  children: [
                    Text(apiErrorMessage(snapshot.error!)),
                    TextButton(onPressed: _refresh, child: const Text('Retry')),
                  ],
                );
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final all = snapshot.data!;
              final records = all
                  .where((item) => _status == null || item.status == _status)
                  .toList();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      spacing: 8,
                      children: [
                        for (final status in <ContentStatus?>[
                          null,
                          ...ContentStatus.values,
                        ])
                          ChoiceChip(
                            key: ValueKey('filter-${status?.name ?? 'all'}'),
                            selectedColor: isJharkhand ? primary : null,
                            backgroundColor: isJharkhand ? Colors.white : null,
                            labelStyle: isJharkhand
                                ? text.labelLarge?.copyWith(
                                    color: _status == status
                                        ? Colors.white
                                        : primary,
                                  )
                                : null,
                            side: isJharkhand
                                ? BorderSide(
                                    color: primary.withValues(
                                      alpha: _status == status ? 1 : .35,
                                    ),
                                  )
                                : null,
                            showCheckmark: false,
                            label: Text(
                              '${status?.label ?? 'All'} (${all.where((item) => status == null || item.status == status).length})',
                            ),
                            selected: _status == status,
                            onSelected: (_) => setState(() => _status = status),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (records.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 36),
                      child: Column(
                        children: [
                          if (isJharkhand)
                            ArtworkImage(
                              'assets/images/xd-jharkhand-${widget.module}.svg',
                              width: 58,
                              height: 58,
                              fit: BoxFit.contain,
                              excludeFromSemantics: true,
                            )
                          else
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                              ),
                              child: Icon(
                                Icons.inventory_2_outlined,
                                size: 34,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                          const SizedBox(height: 12),
                          Text(
                            switch (_status) {
                              null => 'No $plural yet.',
                              ContentStatus.pending =>
                                'No $plural awaiting review.',
                              ContentStatus.approved => 'No approved $plural.',
                              ContentStatus.deapproved =>
                                'No $plural need changes.',
                              ContentStatus.deactivated =>
                                'No inactive $plural.',
                            },
                            style: text.titleSmall,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            all.isEmpty
                                ? 'Create your first ${singular.toLowerCase()} to share with visitors.'
                                : 'Choose another filter to see your $plural.',
                            style: text.bodySmall,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  for (final record in records)
                    ContentRecordCard(
                      key: ValueKey('content-record-${record.id}'),
                      record: record,
                      busy: _busyId != null,
                      onView: () =>
                          _open(AppRoutes.villagerViewContent, record),
                      onEdit: () =>
                          _open(AppRoutes.villagerEditContent, record),
                      onDeactivate: () => _deactivate(record),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
