import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../models/villager_application.dart';
import '../../../navigator/app_routes.dart';
import '../../../widgets/sign_out_button.dart';

class VillagerApprovalActions extends StatelessWidget {
  const VillagerApprovalActions({
    required this.status,
    required this.isPreview,
    super.key,
  });
  final VillagerApprovalStatus status;
  final bool isPreview;

  @override
  Widget build(BuildContext context) {
    final rejected = status == VillagerApprovalStatus.rejected;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton(
          onPressed: () => context.goNamed(
            isPreview
                ? AppRoutes.villagerApproval
                : rejected
                ? AppRoutes.villagerRegister
                : AppRoutes.villagerProfile,
          ),
          child: Text(
            isPreview
                ? 'Back to my application'
                : rejected
                ? 'Edit and resubmit'
                : 'Back to Profile',
          ),
        ),
        const SizedBox(height: 6),
        if (!isPreview && !rejected)
          TextButton(
            onPressed: () => context.pushNamed(
              AppRoutes.villagerApproval,
              queryParameters: {
                AppRoutes.villagerPreviewQueryParameter:
                    AppRoutes.rejectionPreview,
              },
            ),
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            child: const Text('Preview rejection state'),
          ),
        if (!isPreview) const SignOutButton(),
      ],
    );
  }
}
