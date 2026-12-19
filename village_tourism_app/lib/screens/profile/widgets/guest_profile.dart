import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../navigator/app_routes.dart';
import '../../../theme/app_theme.dart';

class GuestProfile extends StatelessWidget {
  const GuestProfile({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.center,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(30),
              border: Border.all(
                color: Theme.of(context).colorScheme.primary,
                width: 1.5,
              ),
            ),
            child: Icon(
              Icons.person_outline_rounded,
              size: 28,
              color: AppColors.forTheme(context, JharkhandColors.primary),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Welcome, traveller',
          style: text.titleMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 6),
        Text(
          'Explore villages and local experiences freely. Sign in when you want to register for an event or send an enquiry.',
          style: text.bodySmall,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 20),
        FilledButton.icon(
          onPressed: () => context.pushNamed(AppRoutes.signIn),
          icon: const Icon(Icons.mail_outline_rounded, size: 17),
          label: const Text('Sign in with email'),
        ),
        const SizedBox(height: 6),
        Text(
          "We'll send a sign-in code to your email. No password needed.",
          style: text.bodySmall,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: () => context.goNamed(AppRoutes.explore),
          icon: const Icon(Icons.explore_outlined, size: 17),
          label: const Text('Explore villages'),
        ),
      ],
    );
  }
}
