import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../navigator/app_routes.dart';
import '../theme/heritage_theme.dart';

class WorkspacePage extends StatelessWidget {
  const WorkspacePage({
    required this.title,
    required this.child,
    this.onBack,
    this.bottomNavigationBar,
    this.fallbackRoute = AppRoutes.villagerListings,
    this.showNotifications = true,
    super.key,
  });
  final String title;
  final Widget child;
  final VoidCallback? onBack;
  final Widget? bottomNavigationBar;
  final String fallbackRoute;
  final bool showNotifications;

  @override
  Widget build(BuildContext context) => HeritageScaffold(
    appBar: AppBar(
      flexibleSpace: const HeritageAppBarBackground(),
      actions: heritageAppBarActions(
        context,
        showNotifications: showNotifications,
      ),
      title: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style:
            Theme.of(context).appBarTheme.titleTextStyle ??
            Theme.of(context).textTheme.titleSmall
                ?.copyWith(color: Theme.of(context).colorScheme.primary),
      ),
      surfaceTintColor: Colors.transparent,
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
