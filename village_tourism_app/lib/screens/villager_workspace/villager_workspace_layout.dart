import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../navigator/app_routes.dart';
import '../../providers/villager_onboarding_provider.dart';
import '../../widgets/notifications_button.dart';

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
    AppRoutes.villagerRegistrationsPath,
  ];
  static const _labels = ['Overview', 'Listings', 'Enquiries', 'Events'];
  static const _icons = [
    Icons.dashboard_outlined,
    Icons.inventory_2_outlined,
    Icons.mail_outline_rounded,
    Icons.event_available_outlined,
  ];

  @override
  Widget build(BuildContext context) {
    if (!context.watch<VillagerOnboardingProvider>().isApproved) {
      return const SizedBox.shrink();
    }
    final index = _paths.indexOf(location);
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(
          index == 0 ? 'My workspace' : _labels[index.clamp(0, 3)],
          style: Theme.of(context).textTheme.titleMedium,
        ),
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        actions: [
          const NotificationsButton(),
          IconButton(
            tooltip: 'Profile',
            onPressed: () => context.pushNamed(AppRoutes.villagerProfile),
            icon: const Icon(Icons.person_outline_rounded, size: 22),
          ),
        ],
      ),
      body: SafeArea(top: false, bottom: false, child: child),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index < 0 ? 0 : index,
        onDestinationSelected: (value) => context.go(_paths[value]),
        destinations: [
          for (var i = 0; i < _paths.length; i++)
            NavigationDestination(
              icon: Icon(_icons[i], size: 21),
              label: _labels[i],
            ),
        ],
      ),
    );
  }
}
