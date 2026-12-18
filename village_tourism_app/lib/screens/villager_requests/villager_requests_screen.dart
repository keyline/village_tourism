import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/villager_workspace_provider.dart';
import '../../widgets/workspace_body.dart';
import '../../providers/enquiry_provider.dart';
import '../../widgets/enquiry_inbox.dart';
import '../../widgets/app_dropdown_field.dart';
import 'widgets/received_request_card.dart';

class VillagerRequestsScreen extends StatefulWidget {
  const VillagerRequestsScreen({super.key});
  @override
  State<VillagerRequestsScreen> createState() => _VillagerRequestsScreenState();
}

class _VillagerRequestsScreenState extends State<VillagerRequestsScreen> {
  String? _listingId;
  int _filter = 0;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<VillagerWorkspaceProvider>();
    final all = provider.received;
    final options = {
      for (final request in all) request.listing.id: request.listing.title,
    };
    final matching = all
        .where(
          (item) =>
              (_listingId == null || item.listing.id == _listingId) &&
              (_filter == 0 || (_filter == 1 ? !item.hasReply : item.hasReply)),
        )
        .toList();
    final text = Theme.of(context).textTheme;
    if (all.isEmpty) {
      return WorkspaceBody(
        onRefresh: () => context.read<EnquiryProvider>().load(refresh: true),
        children: [
          Text(
            'Requests from travellers on your listings.',
            style: text.bodySmall,
          ),
          const SizedBox(height: 8),
          const EnquiryInbox(host: true),
        ],
      );
    }
    return WorkspaceBody(
      children: [
        if (context.watch<EnquiryProvider>().items.isNotEmpty)
          const EnquiryInbox(host: true),
        Text(
          'Requests from travellers on your listings.',
          style: text.bodySmall,
        ),
        const SizedBox(height: 12),
        if (options.isNotEmpty)
          AppDropdownField<String>(
            initialValue: _listingId,
            label: 'Filter by listing',
            options: {null: 'All listings', ...options},
            onChanged: (value) => setState(() => _listingId = value),
          ),
        ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              for (final (index, label) in [
                (0, 'All'),
                (1, 'Awaiting reply'),
                (2, 'Replied'),
              ])
                ChoiceChip(
                  label: Text(label),
                  selected: _filter == index,
                  onSelected: (_) => setState(() => _filter = index),
                ),
            ],
          ),
        ],
        const SizedBox(height: 12),
        Text('${matching.length} enquiries', style: text.labelLarge),
        const SizedBox(height: 8),
        if (matching.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Text(
              'No matching enquiries.',
              textAlign: TextAlign.center,
              style: text.bodySmall,
            ),
          ),
        for (final request in matching) ReceivedRequestCard(request: request),
      ],
    );
  }
}
