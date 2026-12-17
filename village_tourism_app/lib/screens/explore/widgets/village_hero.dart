import 'package:flutter/material.dart';

import '../../../models/tourism_state.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/app_image.dart';

class VillageHero extends StatelessWidget {
  const VillageHero({required this.state, required this.onExplore, super.key});

  final TourismState state;
  final VoidCallback onExplore;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final isJharkhand =
        Theme.of(context).colorScheme.primary == JharkhandColors.primary;
    final overlay = isJharkhand
        ? const Color(0xFF492713)
        : const Color(0xFF152E23);
    return ClipRRect(
      borderRadius: BorderRadius.circular(isJharkhand ? 6 : 20),
      child: Stack(
        children: [
          Positioned.fill(child: AppImage(asset: state.image)),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    overlay.withValues(alpha: 0.86),
                    overlay.withValues(alpha: 0.18),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'BEYOND THE EVERYDAY',
                  style: text.labelSmall?.copyWith(
                    color: const Color(0xFFF0D6A4),
                    fontSize: 9,
                    letterSpacing: 1.7,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Small villages.\nExtraordinary stories.',
                  style: text.headlineMedium?.copyWith(color: Colors.white),
                ),
                const SizedBox(height: 10),
                Text(
                  'Discover ${state.label}.\nMeet the makers. Feel the rhythm.',
                  style: text.bodySmall?.copyWith(
                    color: const Color(0xFFF2F0E8),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: onExplore,
                  style: FilledButton.styleFrom(
                    backgroundColor: isJharkhand
                        ? null
                        : const Color(0xFFF7F4E8),
                    foregroundColor: isJharkhand ? null : AppColors.forest,
                    minimumSize: const Size(48, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  label: const Text('Discover villages'),
                  icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                  iconAlignment: IconAlignment.end,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
