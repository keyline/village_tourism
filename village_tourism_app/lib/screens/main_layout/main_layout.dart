import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../theme/heritage_theme.dart';
import '../explore/widgets/explore_brand_header.dart';
import 'jharkhand_bottom_navigation.dart';

class MainLayout extends StatelessWidget {
  const MainLayout({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final isJharkhand =
        HeritageIdentity.of(context) == HeritageRegion.jharkhand;
    return HeritageScaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const FixedBrandHeader(),
            Expanded(child: navigationShell),
          ],
        ),
      ),
      bottomNavigationBar: isJharkhand
          ? JharkhandBottomNavigation(
              selectedIndex: navigationShell.currentIndex,
              onDestinationSelected: navigationShell.goBranch,
            )
          : HeritageNavigation(
              child: NavigationBar(
                selectedIndex: navigationShell.currentIndex,
                onDestinationSelected: navigationShell.goBranch,
                destinations: [
                  NavigationDestination(
                    icon: const Icon(Icons.explore_outlined, size: 22),
                    selectedIcon: const Icon(Icons.explore, size: 22),
                    label: 'Home',
                  ),
                  NavigationDestination(
                    icon: const Icon(
                      Icons.confirmation_number_outlined,
                      size: 22,
                    ),
                    selectedIcon: const Icon(
                      Icons.confirmation_number,
                      size: 22,
                    ),
                    label: 'My Activity',
                  ),
                  NavigationDestination(
                    icon: const Icon(Icons.person_outline_rounded, size: 22),
                    selectedIcon: const Icon(Icons.person, size: 22),
                    label: 'Profile',
                  ),
                ],
              ),
            ),
    );
  }
}
