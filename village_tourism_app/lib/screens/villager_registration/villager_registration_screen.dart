import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/village_directory_provider.dart';
import '../../theme/app_theme.dart';
import '../../theme/heritage_theme.dart';
import '../../widgets/account_page_layout.dart';
import 'widgets/villager_registration_form.dart';

class VillagerRegistrationScreen extends StatelessWidget {
  const VillagerRegistrationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.select<VillageDirectoryProvider, String?>(
      (directory) => directory.state?.label,
    );
    final region = HeritageRegion.fromState(state);
    return Theme(
      data: AppTheme.lightFor(
        JharkhandColors.primary,
        background: region.backgroundColor,
      ),
      child: HeritageIdentity(
        region: region,
        child: const AccountPageLayout(
          title: 'Enterprise registration',
          centerContent: true,
          heading: 'Bring your community to SETU',
          description: 'Your mobile number is verified. Add your details to submit your profile for manual review.',
          icon: Icons.cottage_outlined,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [VillagerRegistrationForm()],
          ),
        ),
      ),
    );
  }
}
