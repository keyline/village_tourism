import 'package:flutter/material.dart';

import '../../theme/heritage_theme.dart';

import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../navigator/app_routes.dart';
import '../../widgets/explore_prompt.dart';
import '../../providers/app_session_provider.dart';
import '../../navigator/villager_destination.dart';

class NotFoundScreen extends StatelessWidget {
  const NotFoundScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.watch<AppSessionProvider>();
    return HeritageScaffold(
      body: SafeArea(
        child: ExplorePrompt(
          title: 'Page not found',
          icon: Icons.wrong_location_outlined,
          heading: 'Let’s find another path',
          description: session.isVillager
              ? 'This page is unavailable. Return to your enterprise account to continue.'
              : 'This page is unavailable. Return to Explore to discover the villages.',
          actionLabel: session.isVillager
              ? session.villager.isApproved
                    ? 'Back to workspace'
                    : 'Back to my application'
              : 'Explore villages',
          actionIcon: session.isVillager
              ? Icons.cottage_outlined
              : Icons.explore_outlined,
          onExplore: () => context.go(
            session.isVillager
                ? villagerDestination(session.villager)
                : AppRoutes.explorePath,
          ),
        ),
      ),
    );
  }
}
