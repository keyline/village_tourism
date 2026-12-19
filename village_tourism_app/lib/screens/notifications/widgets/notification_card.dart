import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../models/app_notification.dart';
import '../../../theme/app_theme.dart';

class NotificationCard extends StatelessWidget {
  const NotificationCard({
    required this.item,
    required this.isRead,
    required this.onTap,
    super.key,
  });
  final AppNotification item;
  final bool isRead;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    label: isRead ? 'Read notification' : 'Unread notification',
    child: Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: AppColors.forTheme(context, AppColors.line)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Icon(
                  isRead
                      ? Icons.notifications_none_rounded
                      : Icons.notifications_active_outlined,
                  size: 18,
                  color: AppColors.forTheme(context, JharkhandColors.primary),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: isRead ? FontWeight.w500 : FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      item.message,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 5),
                    Text(
                      DateFormat('d MMM yyyy · h:mm a')
                          .format(item.date.toLocal()),
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppColors.forTheme(context, AppColors.muted),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.chevron_right,
                size: 18,
                color: AppColors.forTheme(context, AppColors.muted),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
