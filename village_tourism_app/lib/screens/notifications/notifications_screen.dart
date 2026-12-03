import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../navigator/app_routes.dart';
import '../../providers/app_preferences_provider.dart';
import '../../providers/notifications_provider.dart';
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
  bool _unreadOnly = false;

  @override
  Widget build(BuildContext context) {
    final feed = context.watch<NotificationsProvider>();
    final preferences = context.watch<AppPreferencesProvider>();
    final all = feed.items;
    final unread = all
        .where((item) => !preferences.isRead(feed.account, item.id))
        .toList();
    final items = _unreadOnly ? unread : all;
    return WorkspacePage(
      title: 'Notifications',
      fallbackRoute: AppRoutes.profile,
      child: WorkspaceBody(
        children: [
          Text(
            'Updates about your account and activity.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          if (all.isNotEmpty) ...[
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ChoiceChip(
                  label: const Text('All'),
                  selected: !_unreadOnly,
                  onSelected: (_) => setState(() => _unreadOnly = false),
                ),
                ChoiceChip(
                  label: Text('Unread (${unread.length})'),
                  selected: _unreadOnly,
                  onSelected: (_) => setState(() => _unreadOnly = true),
                ),
                TextButton(
                  onPressed: unread.isEmpty
                      ? null
                      : () => preferences.markRead(
                          feed.account,
                          all.map((item) => item.id),
                        ),
                  child: const Text('Mark all read'),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          if (items.isEmpty)
            AppStateMessage(
              title: feed.account.isEmpty
                  ? 'Sign in to see your updates'
                  : _unreadOnly
                  ? 'You’re all caught up'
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
          for (final item in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: NotificationCard(
                item: item,
                isRead: preferences.isRead(feed.account, item.id),
                onTap: () {
                  preferences.markRead(feed.account, [item.id]);
                  context.pushNamed(
                    item.route,
                    pathParameters: item.parameters,
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
