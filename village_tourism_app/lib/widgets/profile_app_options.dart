import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../navigator/app_routes.dart';
import '../providers/app_preferences_provider.dart';
import '../providers/notifications_provider.dart';

class ProfileAppOptions extends StatelessWidget {
  const ProfileAppOptions({super.key});

  @override
  Widget build(BuildContext context) {
    final feed = context.watch<NotificationsProvider>();
    final preferences = context.watch<AppPreferencesProvider>();
    final unread = feed.items
        .where((item) => !preferences.isRead(feed.account, item.id))
        .length;
    return Column(
      children: [
        const Divider(height: 24),
        ListTile(
          contentPadding: EdgeInsets.zero,
          minTileHeight: 48,
          leading: const Icon(Icons.notifications_none_rounded, size: 20),
          title: const Text('Notifications'),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (unread > 0) Badge(label: Text('$unread')),
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right, size: 18),
            ],
          ),
          onTap: () => context.pushNamed(AppRoutes.notifications),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          minTileHeight: 48,
          leading: const Icon(Icons.settings_outlined, size: 20),
          title: const Text('Settings'),
          trailing: const Icon(Icons.chevron_right, size: 18),
          onTap: () => context.pushNamed(AppRoutes.settings),
        ),
      ],
    );
  }
}
