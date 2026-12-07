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
import '../../widgets/workspace_page.dart';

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
    setState(() => _records = provider.records(widget.module));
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

  @override
  Widget build(BuildContext context) {
    final modules = context.watch<VillagerContentProvider>().modules;
    final label =
        modules.where((item) => item.id == widget.module).firstOrNull?.label ??
        'My listings';
    return WorkspacePage(
      title: label,
      child: WorkspaceBody(
        onRefresh: _refresh,
        children: [
          FilledButton.icon(
            key: const Key('add-content'),
            onPressed: () => context.pushNamed(
              AppRoutes.villagerCreateContent,
              pathParameters: {'module': widget.module},
            ),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Create listing'),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              ChoiceChip(
                label: const Text('All'),
                selected: _status == null,
                onSelected: (_) => setState(() => _status = null),
              ),
              for (final status in ContentStatus.values)
                ChoiceChip(
                  label: Text(status.label),
                  selected: _status == status,
                  onSelected: (_) => setState(() => _status = status),
                ),
            ],
          ),
          const SizedBox(height: 12),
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
              final records = snapshot.data!
                  .where((item) => _status == null || item.status == _status)
                  .toList();
              if (records.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Text(
                    'No listings here yet.',
                    textAlign: TextAlign.center,
                  ),
                );
              }
              return Column(
                children: [
                  for (final record in records)
                    Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              record.name,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: switch (record.status) {
                                      ContentStatus.approved => AppColors.sage,
                                      ContentStatus.pending => const Color(
                                        0xFFFFF1CF,
                                      ),
                                      ContentStatus.deapproved => const Color(
                                        0xFFFBE5DE,
                                      ),
                                      ContentStatus.deactivated => const Color(
                                        0xFFEEEEEB,
                                      ),
                                    },
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    child: Text(
                                      record.status.label,
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelSmall,
                                    ),
                                  ),
                                ),
                                Text(
                                  DateFormat('d MMM yyyy')
                                      .format(record.updatedAt.toLocal()),
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              children: [
                                TextButton.icon(
                                  onPressed: _busyId != null
                                      ? null
                                      : () => context.pushNamed(
                                          AppRoutes.villagerEditContent,
                                          pathParameters: {
                                            'module': widget.module,
                                            'contentId': '${record.id}',
                                          },
                                        ),
                                  icon: Icon(
                                    record.status == ContentStatus.deactivated
                                        ? Icons.refresh_rounded
                                        : Icons.edit_outlined,
                                    size: 17,
                                  ),
                                  label: Text(
                                    record.status == ContentStatus.deactivated
                                        ? 'Reactivate for review'
                                        : 'View / edit',
                                  ),
                                ),
                                if (record.status != ContentStatus.deactivated)
                                  TextButton(
                                    onPressed: _busyId != null
                                        ? null
                                        : () => _deactivate(record),
                                    child: Text(
                                      _busyId == record.id
                                          ? 'Updating...'
                                          : 'Deactivate',
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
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
