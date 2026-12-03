import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../navigator/app_routes.dart';
import '../../widgets/explore_prompt.dart';

class NotFoundScreen extends StatelessWidget {
  const NotFoundScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ExplorePrompt(
          title: 'Page not found',
          icon: Icons.wrong_location_outlined,
          heading: 'Let’s find another path',
          description: 'This page is unavailable. Return to Explore to discover the villages.',
          onExplore: () => context.goNamed(AppRoutes.explore),
        ),
      ),
    );
  }
}
