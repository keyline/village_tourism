import 'package:flutter/foundation.dart';

import '../models/app_notification.dart';
import '../navigator/app_routes.dart';
import 'app_session_provider.dart';
import 'tourist_activity_provider.dart';
import 'villager_workspace_provider.dart';

class NotificationsProvider extends ChangeNotifier {
  NotificationsProvider(this.session, this.activities, this.workspace) {
    session.addListener(notifyListeners);
    activities.addListener(notifyListeners);
    workspace.addListener(notifyListeners);
  }
  final AppSessionProvider session;
  final TouristActivityProvider activities;
  final VillagerWorkspaceProvider workspace;

  String get account {
    final phone = session.villager.verifiedPhone;
    final profile = session.tourist.profile;
    if (session.isVillager && phone != null) return 'villager:$phone';
    if (session.isTourist && profile != null) return 'tourist:${profile.email}';
    return '';
  }

  List<AppNotification> get items {
    final result = <AppNotification>[];
    if (session.isTourist) {
      for (final item in activities.activities.where(
        (item) => !item.isSample,
      )) {
        result.add(
          AppNotification(
            id: '${item.id}:${item.createdAt.toIso8601String()}:${item.status.name}:${item.repliedAt?.toIso8601String() ?? ''}',
            title: item.hasReply
                ? 'Your host replied'
                : item.isEvent
                ? 'Registration confirmed'
                : 'Enquiry sent',
            message: item.listing.title,
            date: item.repliedAt ?? item.createdAt,
            route: AppRoutes.activityDetails,
            parameters: {AppRoutes.activityIdParameter: item.id},
          ),
        );
      }
    } else if (session.isVillager) {
      final application = session.villager.application;
      if (application != null) {
        result.add(
          AppNotification(
            id: 'application:${application.status.name}:${application.submittedAt.toIso8601String()}',
            title: 'Villager application · ${application.status.label}',
            message: application.rejectionReason.isNotEmpty
                ? application.rejectionReason
                : application.registration.locationLabel,
            date: application.submittedAt,
            route: AppRoutes.villagerApproval,
          ),
        );
      }
      for (final item in workspace.listings) {
        result.add(
          AppNotification(
            id: 'listing:${item.listing.id}:${item.status.name}:${item.updatedAt.toIso8601String()}',
            title: 'Listing · ${item.status.label}',
            message: item.listing.title,
            date: item.updatedAt,
            route: AppRoutes.villagerListingDetails,
            parameters: {AppRoutes.listingIdParameter: item.listing.id},
          ),
        );
      }
      for (final item in workspace.received) {
        result.add(
          AppNotification(
            id: 'request:${item.id}:${item.createdAt.toIso8601String()}',
            title: item.isEvent ? 'New event registration' : 'New enquiry',
            message: '${item.name} · ${item.listing.title}',
            date: item.createdAt,
            route: AppRoutes.villagerRequestDetails,
            parameters: {AppRoutes.activityIdParameter: item.id},
          ),
        );
      }
    }
    return result..sort((a, b) => b.date.compareTo(a.date));
  }

  @override
  void dispose() {
    session.removeListener(notifyListeners);
    activities.removeListener(notifyListeners);
    workspace.removeListener(notifyListeners);
    super.dispose();
  }
}
