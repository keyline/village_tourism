import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../models/villager_application.dart';
import '../../../navigator/app_routes.dart';
import '../../../widgets/sign_out_button.dart';
import 'villager_status_refresh.dart';

class VillagerApprovalActions extends StatelessWidget {
  const VillagerApprovalActions({required this.status, super.key});
  final VillagerApprovalStatus status;

  @override
  Widget build(BuildContext context) {
    final rejected = status == VillagerApprovalStatus.rejected;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton(
          onPressed: () => context.goNamed(
            rejected ? AppRoutes.villagerRegister : AppRoutes.villagerProfile,
          ),
          child: Text(rejected ? 'Edit and resubmit' : 'Back to Profile'),
        ),
        const SizedBox(height: 6),
        const VillagerStatusRefresh(),
        const SignOutButton(),
      ],
    );
  }
}
