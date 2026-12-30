import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../navigator/app_routes.dart';
import '../providers/villager_onboarding_provider.dart';

class VillagerAccountSwitch extends StatelessWidget {
  const VillagerAccountSwitch({super.key});

  @override
  Widget build(BuildContext context) => TextButton.icon(
    style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
    onPressed: () {
      FocusManager.instance.primaryFocus?.unfocus();
      context.read<VillagerOnboardingProvider>().signOut();
      context.goNamed(AppRoutes.villagerSignIn);
    },
    icon: const Icon(Icons.switch_account_outlined, size: 17),
    label: const Text('Switch enterprise account'),
  );
}
