import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../navigator/app_routes.dart';
import '../providers/app_preferences_provider.dart';
import '../providers/notifications_provider.dart';

class NotificationsButton extends StatelessWidget {
  const NotificationsButton({super.key});

  @override
  Widget build(BuildContext context) {
    final feed = context.watch<NotificationsProvider>();
    final preferences = context.watch<AppPreferencesProvider>();
    final unread = feed.items
        .where((item) => !preferences.isRead(feed.account, item.id))
        .length;
    return IconButton(
      tooltip: unread == 0 ? 'Notifications' : 'Notifications, $unread unread',
      onPressed: () => context.pushNamed(AppRoutes.notifications),
      icon: Badge(
        isLabelVisible: unread > 0,
        label: Text('$unread'),
        child: const Icon(Icons.notifications_none_rounded, size: 22),
      ),
    );
  }
}
