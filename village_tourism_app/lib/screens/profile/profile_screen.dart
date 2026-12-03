import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../navigator/app_routes.dart';
import '../../widgets/explore_prompt.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ExplorePrompt(
      title: 'Profile',
      icon: Icons.person_outline_rounded,
      heading: 'Welcome, traveller',
      description: 'A quiet escape. A handmade treasure. A story worth sharing. Your next village discovery is just around the corner.',
      onExplore: () => context.goNamed(AppRoutes.explore),
    );
  }
}
