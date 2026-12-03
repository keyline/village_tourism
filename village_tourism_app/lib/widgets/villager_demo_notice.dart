import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../providers/villager_onboarding_provider.dart';

class VillagerDemoNotice extends StatelessWidget {
  const VillagerDemoNotice({
    this.showCode = false,
    this.isApplication = false,
    super.key,
  });
  final bool showCode;
  final bool isApplication;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: AppColors.sage,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Text(
      showCode
          ? 'Demo SMS code: ${VillagerOnboardingProvider.demoCode}. No SMS is sent.'
          : isApplication
          ? 'Demo application · Saved for this app session. Nothing is sent for review.'
          : 'Demo access · No SMS is sent. Accounts stay in this app session.',
      style: Theme.of(context).textTheme.bodySmall,
    ),
  );
}
