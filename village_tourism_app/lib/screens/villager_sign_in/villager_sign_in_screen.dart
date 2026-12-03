import 'package:flutter/material.dart';

import '../../widgets/account_page_layout.dart';
import '../../widgets/villager_demo_notice.dart';
import 'widgets/villager_phone_form.dart';

class VillagerSignInScreen extends StatelessWidget {
  const VillagerSignInScreen({super.key});
  @override
  Widget build(BuildContext context) => const AccountPageLayout(
    title: 'Villager access',
    heading: 'Sign in or join your community',
    description: 'Verify your mobile number. We will open your existing application or help you register a new profile.',
    icon: Icons.phone_android_rounded,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        VillagerDemoNotice(),
        SizedBox(height: 16),
        VillagerPhoneForm(),
      ],
    ),
  );
}
