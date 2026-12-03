import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/tourist_activity_provider.dart';
import '../../providers/tourist_session_provider.dart';
import '../../widgets/demo_request_notice.dart';
import 'widgets/activity_card.dart';
import 'widgets/activity_empty_state.dart';

class ActivityScreen extends StatefulWidget {
  const ActivityScreen({this.requestId, super.key});
  final String? requestId;

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  int _filter = 0;

  @override
  void didUpdateWidget(covariant ActivityScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.requestId != oldWidget.requestId) _filter = 0;
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<TouristSessionProvider>().profile;
    final provider = context.watch<TouristActivityProvider>();
    final all = provider.activities;
    final matching = all
        .where(
          (item) =>
              _filter == 0 || (_filter == 1 ? item.isEvent : !item.isEvent),
        )
        .toList();
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            Text('My activity', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 6),
            Text(
              'Your registrations and enquiries, in one place.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            if (profile == null)
              const ActivityEmptyState(isGuest: true)
            else ...[
              const DemoRequestNotice(),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  for (final (index, label) in [
                    (0, 'All'),
                    (1, 'Events'),
                    (2, 'Enquiries'),
                  ])
                    ChoiceChip(
                      label: Text(label),
                      selected: _filter == index,
                      onSelected: (_) => setState(() => _filter = index),
                      materialTapTargetSize: MaterialTapTargetSize.padded,
                    ),
                ],
              ),
              const SizedBox(height: 10),
              if (matching.isEmpty)
                ActivityEmptyState(filtered: all.isNotEmpty),
              for (final activity in matching) ActivityCard(activity: activity),
              if (!all.any((item) => item.isSample))
                TextButton(
                  style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                  onPressed: () {
                    provider.loadSamples();
                    setState(() => _filter = 0);
                  },
                  child: const Text('Preview sample activity'),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
