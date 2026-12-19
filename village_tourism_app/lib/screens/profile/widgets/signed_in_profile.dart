import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../models/tourist_profile.dart';
import '../../../navigator/app_routes.dart';
import '../../../theme/app_theme.dart';

class SignedInProfile extends StatelessWidget {
  const SignedInProfile({required this.profile, super.key});

  final TouristProfile profile;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.forTheme(context, AppColors.panel),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: AppColors.forTheme(context, AppColors.line),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                    child: Icon(
                      Icons.person_outline_rounded,
                      color: AppColors.forTheme(
                        context,
                        JharkhandColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(profile.displayName, style: text.titleMedium),
                        const SizedBox(height: 3),
                        Text('Tourist', style: text.bodySmall),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(height: 26),
              Text('Email address', style: text.labelSmall),
              const SizedBox(height: 4),
              SelectableText(profile.email, style: text.bodyMedium),
              const SizedBox(height: 14),
              Text('Phone number', style: text.labelSmall),
              const SizedBox(height: 4),
              Text(
                profile.phone.isEmpty ? 'Not added (optional)' : profile.phone,
                style: text.bodyMedium,
              ),
              if (profile.address.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text('Address', style: text.labelSmall),
                const SizedBox(height: 4),
                Text(profile.address, style: text.bodyMedium),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: () => context.pushNamed(AppRoutes.editProfile),
          icon: const Icon(Icons.edit_outlined, size: 17),
          label: const Text('Edit profile'),
          style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}
