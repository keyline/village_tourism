import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../navigator/app_routes.dart';
import '../../providers/tourist_session_provider.dart';
import '../../widgets/account_page_layout.dart';
import '../../widgets/demo_auth_notice.dart';
import 'widgets/tourist_profile_form.dart';

class EditProfileScreen extends StatelessWidget {
  const EditProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<TouristSessionProvider>().profile;
    if (profile == null) return const SizedBox.shrink();
    return AccountPageLayout(
      title: 'Edit profile',
      heading: 'Make yourself at home',
      description: 'Add a name and an optional phone number. Your email is used for sign-in.',
      icon: Icons.person_outline_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const DemoAuthNotice(isProfile: true),
          const SizedBox(height: 16),
          TouristProfileForm(
            profile: profile,
            onSaved: () => context.canPop()
                ? context.pop()
                : context.goNamed(AppRoutes.profile),
          ),
        ],
      ),
    );
  }
}
