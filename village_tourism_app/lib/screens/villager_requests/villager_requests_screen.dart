import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/villager_workspace_provider.dart';
import '../../widgets/workspace_body.dart';
import '../../widgets/app_dropdown_field.dart';
import 'widgets/received_request_card.dart';

class VillagerRequestsScreen extends StatefulWidget {
  const VillagerRequestsScreen({this.registrations = false, super.key});
  final bool registrations;
  @override
  State<VillagerRequestsScreen> createState() => _VillagerRequestsScreenState();
}

class _VillagerRequestsScreenState extends State<VillagerRequestsScreen> {
  String? _listingId;
  int _filter = 0;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<VillagerWorkspaceProvider>();
    final all = provider.received
        .where((item) => item.isEvent == widget.registrations)
        .toList();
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
    return WorkspaceBody(
      children: [
        Text(
          widget.registrations
              ? 'People registered for your events.'
              : 'Requests from travellers on your listings.',
          style: text.bodySmall,
        ),
        const SizedBox(height: 12),
        if (options.isNotEmpty)
          AppDropdownField<String>(
            initialValue: _listingId,
            label: widget.registrations
                ? 'Filter by event'
                : 'Filter by listing',
            options: {null: 'All listings', ...options},
            onChanged: (value) => setState(() => _listingId = value),
          ),
        if (!widget.registrations) ...[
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
        Text(
          '${matching.length} ${widget.registrations ? 'registrations' : 'enquiries'}',
          style: text.labelLarge,
        ),
        const SizedBox(height: 8),
        if (matching.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Text(
              widget.registrations
                  ? 'No registrations here yet.'
                  : 'No enquiries here yet.',
              textAlign: TextAlign.center,
              style: text.bodySmall,
            ),
          ),
        for (final request in matching) ReceivedRequestCard(request: request),
      ],
    );
  }
}
