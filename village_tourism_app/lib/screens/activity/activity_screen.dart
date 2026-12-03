import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../navigator/app_routes.dart';
import '../../widgets/explore_prompt.dart';

class ActivityScreen extends StatelessWidget {
  const ActivityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ExplorePrompt(
      title: 'My activity',
      icon: Icons.confirmation_number_outlined,
      heading: 'Make room for a new story',
      description: 'Your event registrations and enquiries will have a home here. For now, find something that sparks your curiosity.',
      onExplore: () => context.goNamed(AppRoutes.explore),
    );
  }
}
