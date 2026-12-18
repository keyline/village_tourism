import 'package:flutter/material.dart';

import '../../../theme/heritage_theme.dart';

class WorkspaceStats extends StatelessWidget {
  const WorkspaceStats({
    required this.values,
    required this.onSelected,
    super.key,
  });
  final Map<String, int> values;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final entry in values.entries)
          SizedBox(
            width: (constraints.maxWidth - 10) / 2,
            child: Material(
              color: HeritageIdentity.of(context) == HeritageRegion.jharkhand
                  ? Colors.white
                  : HeritageIdentity.of(context).highlightColor,
              borderRadius: BorderRadius.circular(12),
              clipBehavior: Clip.antiAlias,
              child: Semantics(
                button: true,
                child: InkWell(
                  onTap: () => onSelected(entry.key),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${entry.value}',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          entry.key,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
