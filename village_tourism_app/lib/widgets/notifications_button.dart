import 'package:flutter/material.dart';

import 'artwork_image.dart';

import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../navigator/app_routes.dart';
import '../providers/app_session_provider.dart';
import '../providers/notifications_provider.dart';
import '../theme/heritage_theme.dart';

class NotificationsButton extends StatelessWidget {
  const NotificationsButton({super.key});

  @override
  Widget build(BuildContext context) {
    final role = context.select<AppSessionProvider?, AppRole?>(
      (session) => session?.role,
    );
    if (role == null || role == AppRole.guest) {
      return const SizedBox.shrink();
    }
    final feed = context.watch<NotificationsProvider>();
    final unread = feed.unreadCount;
    return IconButton(
      tooltip: unread == 0 ? 'Notifications' : 'Notifications, $unread unread',
      onPressed: () => context.pushNamed(AppRoutes.notifications),
      icon: Badge(
        isLabelVisible: unread > 0,
        label: Text('$unread'),
        child: HeritageIdentity.of(context).usesXdDesign
            ? ArtworkImage(
                'assets/images/xd-jharkhand-bell.svg',
                width: 22,
                height: 22,
                excludeFromSemantics: true,
              )
            : const Icon(Icons.notifications_none_rounded, size: 22),
      ),
    );
  }
}
