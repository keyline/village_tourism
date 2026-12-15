import 'package:flutter/material.dart';

import '../../widgets/account_page_layout.dart';
import 'widgets/villager_registration_form.dart';

class VillagerRegistrationScreen extends StatelessWidget {
  const VillagerRegistrationScreen({super.key});

  @override
  Widget build(BuildContext context) => const AccountPageLayout(
    title: 'Villager registration',
    centerContent: true,
    heading: 'Bring your community to SETU',
    description: 'Your mobile number is verified. Add your details to submit your profile for manual review.',
    icon: Icons.cottage_outlined,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [VillagerRegistrationForm()],
    ),
  );
}
