import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../navigator/app_routes.dart';
import '../../providers/tourist_session_provider.dart';
import '../../providers/villager_onboarding_provider.dart';
import '../../widgets/account_option_card.dart';
import '../../widgets/account_page_layout.dart';

class AccountRoleScreen extends StatelessWidget {
  const AccountRoleScreen({super.key});

  @override
  Widget build(BuildContext context) => AccountPageLayout(
    title: 'Choose your role',
    centerContent: true,
    heading: 'There is a place for you at SETU',
    description: 'Discover local experiences or join the community that makes them possible.',
    icon: Icons.people_outline_rounded,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AccountOptionCard(
          title: 'Continue as a tourist',
          description:
              'Explore villages, register for events and send enquiries.',
          icon: Icons.explore_outlined,
          onTap: () {
            if (context.read<TouristSessionProvider>().isSignedIn) {
              context.goNamed(AppRoutes.profile);
            } else {
              context.pushNamed(AppRoutes.signIn);
            }
          },
        ),
        const SizedBox(height: 12),
        AccountOptionCard(
          title: 'Continue as an enterprise',
          description: 'Sign in with your mobile number or register a new enterprise profile.',
          icon: Icons.cottage_outlined,
          onTap: () => context.pushNamed(
            !context.read<VillagerOnboardingProvider>().hasVerifiedPhone
                ? AppRoutes.villagerSignIn
                : context.read<VillagerOnboardingProvider>().application == null
                ? AppRoutes.villagerRegister
                : AppRoutes.villagerApproval,
          ),
        ),
        const SizedBox(height: 12),
        TextButton(
          onPressed: () => context.goNamed(AppRoutes.explore),
          style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
          child: const Text('Keep exploring'),
        ),
      ],
    ),
  );
}
