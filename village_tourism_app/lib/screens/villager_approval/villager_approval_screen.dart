import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/villager_application.dart';
import '../../theme/app_theme.dart';
import '../../providers/villager_onboarding_provider.dart';
import '../../widgets/account_page_layout.dart';
import 'widgets/villager_application_summary.dart';
import 'widgets/villager_approval_actions.dart';

class VillagerApprovalScreen extends StatelessWidget {
  const VillagerApprovalScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final application = context.watch<VillagerOnboardingProvider>().application;
    if (application == null) return const SizedBox.shrink();
    final status = application.status;
    final rejected = status == VillagerApprovalStatus.rejected;
    final text = Theme.of(context).textTheme;
    final reason = application.rejectionReason;
    return AccountPageLayout(
      title: 'Enterprise application',
      centerContent: true,
      heading: rejected
          ? 'Your application needs changes'
          : 'Your application is under review',
      description: rejected
          ? 'Review the feedback before updating and resubmitting your registration.'
          : 'Your phone verification is complete. The SETU team will review your profile manually.',
      icon: rejected ? Icons.info_outline_rounded : Icons.hourglass_top_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.center,
            child: Text(
              status.label,
              style: text.labelLarge?.copyWith(
                color: rejected
                    ? AppColors.terracotta
                    : Theme.of(context).colorScheme.primary,
              ),
            ),
          ),
          if (rejected) ...[
            const SizedBox(height: 8),
            Text(
              reason.isEmpty
                  ? 'Please review your registration details before submitting again.'
                  : reason,
              style: text.bodyMedium,
            ),
          ],
          const SizedBox(height: 12),
          VillagerApplicationSummary(application: application),
          const SizedBox(height: 12),
          Text(
            'Your profile stays hidden until approved. You cannot publish listings yet. Each listing will also need separate manual approval.',
            style: text.bodySmall,
          ),
          const SizedBox(height: 16),
          VillagerApprovalActions(status: status),
        ],
      ),
    );
  }
}
