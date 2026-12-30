import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../navigator/app_routes.dart';
import '../../providers/notifications_provider.dart';
import '../../providers/villager_onboarding_provider.dart';
import '../../widgets/app_state_message.dart';
import '../../widgets/workspace_body.dart';
import '../../widgets/workspace_page.dart';
import 'widgets/notification_card.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});
  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        final feed = context.read<NotificationsProvider>();
        unawaited(feed.load(refresh: true));
        unawaited(feed.requestPushPermission());
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final feed = context.watch<NotificationsProvider>();
    return WorkspacePage(
      title: 'Notifications',
      showNotifications: false,
      fallbackRoute: AppRoutes.profile,
      child: WorkspaceBody(
        onRefresh: () => feed.load(refresh: true),
        children: [
          Text(
            'Updates about your account and activity.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          if (feed.account.isNotEmpty) ...[
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ChoiceChip(
                  label: const Text('All'),
                  selected: !feed.unreadOnly,
                  onSelected: feed.isUpdating
                      ? null
                      : (_) => feed.filterUnread(false),
                ),
                ChoiceChip(
                  label: Text('Unread (${feed.unreadCount})'),
                  selected: feed.unreadOnly,
                  onSelected: feed.isUpdating
                      ? null
                      : (_) => feed.filterUnread(true),
                ),
                TextButton(
                  onPressed: feed.unreadCount == 0 || feed.isUpdating
                      ? null
                      : feed.markAllRead,
                  child: const Text('Mark all read'),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          if (feed.isLoading || feed.isUpdating)
            const LinearProgressIndicator(),
          if (feed.error != null)
            AppStateMessage(
              title: 'Could not update notifications',
              message: feed.error!,
              icon: Icons.wifi_off_rounded,
              actionLabel: 'Try again',
              onAction: () => feed.load(refresh: true),
            ),
          if (feed.items.isEmpty && !feed.isLoading && feed.error == null)
            AppStateMessage(
              title: feed.account.isEmpty
                  ? 'Sign in to see your updates'
                  : feed.unreadOnly
                  ? "You're all caught up"
                  : 'No updates yet',
              message: feed.account.isEmpty
                  ? 'Your account updates will appear here after signing in.'
                  : 'New updates will appear here when there is activity.',
              icon: Icons.notifications_none_rounded,
              actionLabel: feed.account.isEmpty ? 'Go to Profile' : null,
              onAction: feed.account.isEmpty
                  ? () => context.goNamed(AppRoutes.profile)
                  : null,
            ),
          for (final item in feed.items)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: NotificationCard(
                item: item,
                isRead: item.isRead,
                onTap: () async {
                  final version = feed.sessionVersion;
                  if (item.route == AppRoutes.villagerApproval) {
                    final error = await context
                        .read<VillagerOnboardingProvider>()
                        .refreshStatus();
                    if (!context.mounted || version != feed.sessionVersion) {
                      return;
                    }
                    if (error != null) {
                      ScaffoldMessenger.of(context)
                          .showSnackBar(SnackBar(content: Text(error)));
                      return;
                    }
                  }
                  final read = await feed.markRead(item);
                  if (!context.mounted ||
                      !read ||
                      version != feed.sessionVersion) {
                    return;
                  }
                  context.pushNamed(
                    item.route,
                    pathParameters: item.parameters,
                  );
                },
              ),
            ),
          if (feed.hasMore)
            OutlinedButton(
              onPressed: feed.isLoading || feed.isUpdating
                  ? null
                  : () => feed.load(),
              child: const Text('Load more'),
            ),
        ],
      ),
    );
  }
}
