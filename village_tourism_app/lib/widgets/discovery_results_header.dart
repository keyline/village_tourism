import 'package:flutter/material.dart';

class DiscoveryResultsHeader extends StatelessWidget {
  const DiscoveryResultsHeader({
    required this.isFiltered,
    required this.nearestFirst,
    required this.resultCount,
    required this.onReset,
    this.title,
    this.showCount = false,
    super.key,
  });

  final bool isFiltered;
  final bool nearestFirst;
  final int resultCount;
  final VoidCallback onReset;
  final String? title;
  final bool showCount;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title ??
                    (isFiltered
                        ? 'Your discoveries'
                        : nearestFirst
                        ? 'A little closer to you'
                        : 'Worth the detour'),
                style: text.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(
                isFiltered || showCount
                    ? '$resultCount ${resultCount == 1 ? 'experience' : 'experiences'} to explore'
                    : 'Made, hosted and shared by local people.',
                style: text.bodySmall,
              ),
            ],
          ),
        ),
        if (isFiltered)
          TextButton(
            onPressed: onReset,
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: const Size(48, 48),
              alignment: Alignment.centerRight,
            ),
            child: const Text('Reset'),
          ),
      ],
    );
  }
}
