import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../navigator/app_routes.dart';

class WorkspacePage extends StatelessWidget {
  const WorkspacePage({
    required this.title,
    required this.child,
    this.onBack,
    this.bottomNavigationBar,
    this.fallbackRoute = AppRoutes.villagerListings,
    super.key,
  });
  final String title;
  final Widget child;
  final VoidCallback? onBack;
  final Widget? bottomNavigationBar;
  final String fallbackRoute;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.titleSmall,
      ),
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      leading: IconButton(
        tooltip: 'Back',
        icon: const Icon(Icons.arrow_back_rounded, size: 21),
        onPressed:
            onBack ??
            () => context.canPop()
                ? context.pop()
                : context.goNamed(fallbackRoute),
      ),
    ),
    bottomNavigationBar: bottomNavigationBar,
    body: SafeArea(top: false, child: child),
  );
}
