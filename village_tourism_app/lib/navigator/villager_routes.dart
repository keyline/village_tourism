import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../screens/account_role/account_role_screen.dart';
import '../screens/villager_approval/villager_approval_screen.dart';
import '../screens/villager_phone_otp/villager_phone_otp_screen.dart';
import '../screens/villager_registration/villager_registration_screen.dart';
import '../screens/villager_sign_in/villager_sign_in_screen.dart';
import '../screens/villager_profile/villager_profile_screen.dart';
import '../providers/villager_onboarding_provider.dart';
import 'app_routes.dart';
import 'villager_destination.dart';

List<GoRoute> villagerRoutes() => [
  GoRoute(
    path: AppRoutes.villagerProfilePath,
    name: AppRoutes.villagerProfile,
    builder: (context, state) => const VillagerProfileScreen(),
  ),
  GoRoute(
    path: AppRoutes.villagerSignInPath,
    name: AppRoutes.villagerSignIn,
    redirect: (context, state) {
      final provider = context.read<VillagerOnboardingProvider>();
      if (!provider.hasVerifiedPhone) return null;
      return villagerDestination(provider);
    },
    builder: (context, state) => const VillagerSignInScreen(),
  ),
  GoRoute(
    path: AppRoutes.accountRolePath,
    name: AppRoutes.accountRole,
    builder: (context, state) => const AccountRoleScreen(),
  ),
  GoRoute(
    path: AppRoutes.villagerRegisterPath,
    name: AppRoutes.villagerRegister,
    redirect: (context, state) {
      final provider = context.read<VillagerOnboardingProvider>();
      if (!provider.hasVerifiedPhone) return AppRoutes.villagerSignInPath;
      if (provider.isApproved) return AppRoutes.villagerWorkspacePath;
      return provider.awaitingApproval ? AppRoutes.villagerApprovalPath : null;
    },
    builder: (context, state) => const VillagerRegistrationScreen(),
  ),
  GoRoute(
    path: AppRoutes.villagerVerifyPhonePath,
    name: AppRoutes.villagerVerifyPhone,
    redirect: (context, state) {
      final provider = context.read<VillagerOnboardingProvider>();
      if (provider.hasVerifiedPhone) {
        return villagerDestination(provider);
      }
      return provider.hasPendingVerification
          ? null
          : AppRoutes.villagerSignInPath;
    },
    builder: (context, state) => const VillagerPhoneOtpScreen(),
  ),
  GoRoute(
    path: AppRoutes.villagerApprovalPath,
    name: AppRoutes.villagerApproval,
    redirect: (context, state) {
      final provider = context.read<VillagerOnboardingProvider>();
      if (!provider.hasVerifiedPhone) return AppRoutes.villagerSignInPath;
      return provider.isApproved || provider.application == null
          ? villagerDestination(provider)
          : null;
    },
    builder: (context, state) => VillagerApprovalScreen(
      previewRejection:
          state.uri.queryParameters[AppRoutes.villagerPreviewQueryParameter] ==
          AppRoutes.rejectionPreview,
    ),
  ),
];
