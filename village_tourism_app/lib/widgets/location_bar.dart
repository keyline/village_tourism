import 'package:flutter/material.dart';

import '../models/tourism_state.dart';
import '../models/village.dart';

class LocationBar extends StatelessWidget {
  const LocationBar({
    required this.state,
    required this.village,
    required this.onChooseState,
    required this.onChooseVillage,
    super.key,
  });

  final TourismState state;
  final Village? village;
  final VoidCallback onChooseState;
  final VoidCallback onChooseVillage;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Theme.of(context).colorScheme.primary),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: _LocationControl(
                key: const Key('state-picker'),
                label: state.label,
                tooltip: 'Change state: ${state.label}',
                icon: Icons.place_outlined,
                onTap: onChooseState,
              ),
            ),
            const VerticalDivider(width: 1, indent: 12, endIndent: 12),
            Expanded(
              child: _LocationControl(
                key: const Key('village-picker'),
                label: village?.name ?? 'All villages',
                tooltip: 'Change village: ${village?.name ?? 'All villages'}',
                onTap: onChooseVillage,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LocationControl extends StatelessWidget {
  const _LocationControl({
    required this.label,
    required this.tooltip,
    required this.onTap,
    this.icon,
    super.key,
  });

  final String label;
  final String tooltip;
  final IconData? icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              children: [
                if (icon != null) ...[
                  Icon(
                    icon,
                    size: 17,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(width: 6),
                ],
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall
                        ?.copyWith(fontSize: 12),
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 18,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
