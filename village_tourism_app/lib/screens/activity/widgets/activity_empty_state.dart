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
        const Align(
          alignment: Alignment.centerLeft,
          child: Icon(
            Icons.confirmation_number_outlined,
            size: 30,
            color: AppColors.forest,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          filtered ? 'Nothing here yet' : 'Make room for a new story',
          style: text.titleMedium,
        ),
        const SizedBox(height: 6),
        Text(
          isGuest
              ? 'Sign in to view your event registrations and enquiries. You can keep exploring as a guest.'
              : filtered
              ? 'Your matching requests will appear here.'
              : 'Your event registrations and enquiries will appear here once you submit a request.',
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
