import 'package:flutter/material.dart';

import '../../../app_branding.dart';
import '../../../theme/app_theme.dart';

class ExploreFooter extends StatelessWidget {
  const ExploreFooter({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.forTheme(context, JharkhandColors.highlight),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.handshake_outlined,
                size: 26,
                color: AppColors.forTheme(context, JharkhandColors.primary),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Good journeys give back.', style: text.titleSmall),
                    const SizedBox(height: 5),
                    Text(
                      'Every local discovery supports the people and traditions that make these villages special.',
                      style: text.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        Icon(
          Icons.spa_outlined,
          color: AppColors.forTheme(context, AppColors.muted),
          size: 18,
        ),
        const SizedBox(height: 6),
        Text(
          AppBranding.tagline,
          style: text.bodySmall,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
