import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../navigator/app_routes.dart';
import '../../../navigator/tourist_destination.dart';
import '../../../theme/app_theme.dart';

class ActivityEmptyState extends StatelessWidget {
  const ActivityEmptyState({
    this.isGuest = false,
    this.filtered = false,
    super.key,
  });
  final bool isGuest;
  final bool filtered;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 20),
        Align(
          alignment: Alignment.centerLeft,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(
                color: Theme.of(context).colorScheme.primary,
                width: 1.5,
              ),
            ),
            child: Icon(
              Icons.mail_outline_rounded,
              size: 30,
              color: AppColors.forTheme(context, JharkhandColors.primary),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          filtered ? 'No matching enquiries' : 'No enquiries yet',
          style: text.titleMedium,
        ),
        const SizedBox(height: 6),
        Text(
          isGuest
              ? 'Sign in to view your enquiries and replies. You can keep exploring as a guest.'
              : filtered
              ? 'Try another filter to see your enquiries.'
              : 'Your enquiries and replies will appear here once you submit a request.',
          style: text.bodySmall,
        ),
        const SizedBox(height: 16),
        if (isGuest) ...[
          FilledButton(
            onPressed: () =>
                context.push(touristSignInLocation(AppRoutes.activityPath)),
            child: const Text('Sign in with email'),
          ),
          const SizedBox(height: 6),
        ],
        TextButton.icon(
          style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
          onPressed: () => context.goNamed(AppRoutes.explore),
          icon: const Icon(Icons.explore_outlined, size: 17),
          label: const Text('Explore villages'),
        ),
      ],
    );
  }
}
