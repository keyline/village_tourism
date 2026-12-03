import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../navigator/app_routes.dart';
import '../../providers/villager_onboarding_provider.dart';
import '../../widgets/sign_out_button.dart';
import '../../widgets/profile_app_options.dart';
import '../../widgets/workspace_body.dart';
import '../../widgets/workspace_page.dart';
import '../profile/widgets/villager_entry_card.dart';

class VillagerProfileScreen extends StatelessWidget {
  const VillagerProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final villager = context.watch<VillagerOnboardingProvider>();
    if (!villager.hasVerifiedPhone) return const SizedBox.shrink();
    return WorkspacePage(
      title: 'Profile',
      fallbackRoute: villager.isApproved
          ? AppRoutes.villagerWorkspace
          : villager.application == null
          ? AppRoutes.villagerRegister
          : AppRoutes.villagerApproval,
      child: const WorkspaceBody(
        children: [
          VillagerEntryCard(showIdentity: true),
          SizedBox(height: 12),
          SignOutButton(),
          ProfileAppOptions(),
        ],
      ),
    );
  }
}
