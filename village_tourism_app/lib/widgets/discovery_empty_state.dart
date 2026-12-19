import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class DiscoveryEmptyState extends StatelessWidget {
  const DiscoveryEmptyState({
    required this.stateLabel,
    required this.onReset,
    super.key,
  });

  final String stateLabel;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: Theme.of(context).colorScheme.primary),
            ),
            child: Icon(
              Icons.travel_explore,
              size: 38,
              color: AppColors.forTheme(context, JharkhandColors.primary),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'No matching listings',
            style: text.titleMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'Try another village, search, category or listing type in $stateLabel.',
            style: text.bodySmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: onReset,
            child: const Text('Explore all listings'),
          ),
        ],
      ),
    );
  }
}
