import 'package:flutter/material.dart';

import '../../../app_branding.dart';
import '../../../theme/app_theme.dart';

class ExploreBrandHeader extends StatelessWidget {
  const ExploreBrandHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 40,
          width: 40,
          decoration: BoxDecoration(
            color: AppColors.forest,
            borderRadius: BorderRadius.circular(13),
          ),
          child: const Icon(Icons.spa_outlined, color: Colors.white, size: 23),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppBranding.name,
                style: text.titleMedium?.copyWith(letterSpacing: 2),
              ),
              const SizedBox(height: 3),
              Text(
                AppBranding.subtitle,
                style: text.bodySmall?.copyWith(fontSize: 9.5, height: 1.25),
              ),
              const SizedBox(height: 1),
              Text(
                AppBranding.tagline,
                style: text.bodySmall?.copyWith(fontSize: 9.5, height: 1.25),
              ),
            ],
          ),
        ),
        const Padding(
          padding: EdgeInsets.only(left: 12, top: 8),
          child: Icon(
            Icons.wb_sunny_outlined,
            color: AppColors.terracotta,
            size: 22,
          ),
        ),
      ],
    );
  }
}
