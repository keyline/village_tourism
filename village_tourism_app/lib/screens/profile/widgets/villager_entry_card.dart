import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../navigator/app_routes.dart';
import '../../../providers/villager_onboarding_provider.dart';
import '../../../widgets/account_option_card.dart';

class VillagerEntryCard extends StatelessWidget {
  const VillagerEntryCard({this.showIdentity = false, super.key});
  final bool showIdentity;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<VillagerOnboardingProvider>();
    final application = provider.application;
    return AccountOptionCard(
      title: application == null
          ? provider.hasVerifiedPhone
                ? 'Complete enterprise registration'
                : 'Enterprise account'
          : provider.isApproved
          ? 'My workspace'
          : 'Enterprise application',
      description: application == null
          ? provider.hasVerifiedPhone
                ? '${provider.formattedPhone} · Add your contact details and optional location.'
                : 'Sign in or register using your mobile number.'
          : showIdentity
          ? '${application.registration.name} · Enterprise\n${application.registration.formattedPhone}\n${application.status.label} · ${application.registration.locationLabel}'
          : '${application.status.label} · ${application.registration.locationLabel}',
      icon: Icons.cottage_outlined,
      onTap: () => context.pushNamed(
        application == null
            ? provider.hasVerifiedPhone
                  ? AppRoutes.villagerRegister
                  : AppRoutes.accountRole
            : provider.isApproved
            ? AppRoutes.villagerWorkspace
            : AppRoutes.villagerApproval,
      ),
    );
  }
}
