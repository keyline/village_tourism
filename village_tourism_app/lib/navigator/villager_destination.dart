import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../providers/villager_onboarding_provider.dart';
import 'app_routes.dart';

String villagerDestination(VillagerOnboardingProvider provider) =>
    provider.isApproved
    ? AppRoutes.villagerWorkspacePath
    : provider.application == null
    ? AppRoutes.villagerRegisterPath
    : AppRoutes.villagerApprovalPath;

String? villagerWorkspaceRedirect(BuildContext context) {
  final provider = context.read<VillagerOnboardingProvider>();
  if (!provider.hasVerifiedPhone) return AppRoutes.villagerSignInPath;
  return provider.isApproved ? null : villagerDestination(provider);
}
