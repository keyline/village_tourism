import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../models/villager_content.dart';
import '../../navigator/app_routes.dart';
import '../../providers/villager_content_provider.dart';
import '../../service/api_error.dart';
import '../../widgets/workspace_body.dart';
import '../../widgets/workspace_page.dart';
import 'content_record_card.dart';

class VillagerContentSectionScreen extends StatefulWidget {
  const VillagerContentSectionScreen({required this.module, super.key});
  final String module;
  @override
  State<VillagerContentSectionScreen> createState() =>
      _VillagerContentSectionScreenState();
}

class _VillagerContentSectionScreenState
    extends State<VillagerContentSectionScreen> {
  late Future<List<VillagerContentRecord>> _records;
  ContentStatus? _status;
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
    final text = Theme.of(context).textTheme;
    return WorkspacePage(
      title: label,
      child: WorkspaceBody(
        onRefresh: _refresh,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Your listings', style: text.titleLarge),
                    const SizedBox(height: 3),
                    Text(
                      'Track reviews and manage your listings.',
                      style: text.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              FilledButton.icon(
                key: const Key('add-content'),
                onPressed: () async {
                  await context.pushNamed(
                    AppRoutes.villagerCreateContent,
                    pathParameters: {'module': widget.module},
                  );
                  if (mounted) await _refresh();
                },
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Create listing'),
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
                          const Icon(Icons.inventory_2_outlined, size: 34),
                          const SizedBox(height: 12),
                          Text(
                            _status == null
                                ? 'No listings here yet.'
                                : 'No ${_status!.label.toLowerCase()} listings.',
                            style: text.titleSmall,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _status == null
                                ? 'Create your first listing to share with visitors.'
                                : 'Choose another filter to see your listings.',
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
