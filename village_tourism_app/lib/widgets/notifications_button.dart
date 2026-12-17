import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../navigator/app_routes.dart';
import '../providers/notifications_provider.dart';
import '../theme/heritage_theme.dart';

class NotificationsButton extends StatelessWidget {
  const NotificationsButton({super.key});

  @override
  Widget build(BuildContext context) {
    final feed = context.watch<NotificationsProvider>();
    final unread = feed.unreadCount;
    return IconButton(
      tooltip: unread == 0 ? 'Notifications' : 'Notifications, $unread unread',
      onPressed: () => context.pushNamed(AppRoutes.notifications),
      icon: Badge(
        isLabelVisible: unread > 0,
        label: Text('$unread'),
        child: HeritageIdentity.of(context) == HeritageRegion.jharkhand
            ? Image.asset(
                'assets/images/xd-jharkhand-bell.png',
                width: 22,
                height: 22,
                excludeFromSemantics: true,
              )
            : const Icon(Icons.notifications_none_rounded, size: 22),
      ),
    );
  }
}
