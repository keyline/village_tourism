import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../navigator/app_routes.dart';
import '../../providers/villager_onboarding_provider.dart';
import '../../theme/heritage_theme.dart';
import '../explore/widgets/explore_brand_header.dart';

class VillagerWorkspaceLayout extends StatelessWidget {
  const VillagerWorkspaceLayout({
    required this.child,
    required this.location,
    super.key,
  });
  final Widget child;
  final String location;

  static const _paths = [
    AppRoutes.villagerWorkspacePath,
    AppRoutes.villagerListingsPath,
    AppRoutes.villagerEnquiriesPath,
  ];
  static const _labels = ['Overview', 'Listings', 'Enquiries'];
  static const _icons = [
    Icons.dashboard_outlined,
    Icons.inventory_2_outlined,
    Icons.mail_outline_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    if (!context.watch<VillagerOnboardingProvider>().isApproved) {
      return const SizedBox.shrink();
    }
    final index = _paths.indexOf(location);
    return HeritageScaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const FixedBrandHeader(),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      index == 0
                          ? 'My workspace'
                          : _labels[index.clamp(0, _labels.length - 1)],
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Profile',
                    onPressed: () =>
                        context.pushNamed(AppRoutes.villagerProfile),
                    icon: const Icon(Icons.person_outline_rounded, size: 22),
                  ),
                ],
              ),
            ),
            Expanded(child: child),
          ],
        ),
      ),
      bottomNavigationBar: HeritageNavigation(
        child: NavigationBar(
          selectedIndex: index < 0 ? 0 : index,
          indicatorShape: const CircleBorder(),
          onDestinationSelected: (value) => context.go(_paths[value]),
          destinations: [
            for (var i = 0; i < _paths.length; i++)
              NavigationDestination(
                icon: Icon(_icons[i], size: 21),
                label: _labels[i],
              ),
          ],
        ),
      ),
    );
  }
}
