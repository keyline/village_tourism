import 'package:flutter/material.dart';

import '../../../theme/heritage_theme.dart';

class WorkspaceStats extends StatelessWidget {
  const WorkspaceStats({required this.values, super.key});
  final Map<String, int> values;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final entry in values.entries)
          SizedBox(
            width: (constraints.maxWidth - 10) / 2,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: HeritageIdentity.of(context).highlightColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${entry.value}',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 2),
                  Text(entry.key, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
          ),
      ],
    ),
  );
}
