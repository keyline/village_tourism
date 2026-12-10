import 'package:flutter/material.dart';

import '../../../app_branding.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/notifications_button.dart';

class ExploreBrandHeader extends StatelessWidget {
  const ExploreBrandHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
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
              Text('Discover local experiences', style: text.bodySmall),
            ],
          ),
        ),
        const NotificationsButton(),
      ],
    );
  }
}
