import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/villager_onboarding_provider.dart';
import '../theme/app_theme.dart';

class VillagerVerificationNotice extends StatelessWidget {
  const VillagerVerificationNotice({super.key});

  @override
  Widget build(BuildContext context) {
    final code = context.watch<VillagerOnboardingProvider>().localCode;
    if (code == null) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.forTheme(context, JharkhandColors.highlight),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        'Local development code: $code. No SMS is sent.',
        style: Theme.of(context).textTheme.bodySmall,
      ),
    );
  }
}
