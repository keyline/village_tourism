import 'package:go_router/go_router.dart';
import 'package:flutter/widgets.dart';

import '../screens/villager_workspace/villager_workspace_layout.dart';
import '../screens/villager_workspace/villager_dashboard_screen.dart';
import '../screens/villager_listings/villager_listings_screen.dart';
import '../screens/villager_listing_editor/villager_listing_editor_screen.dart';
import '../screens/villager_listing_details/villager_listing_details_screen.dart';
import '../screens/villager_requests/villager_requests_screen.dart';
import '../screens/villager_request_details/villager_request_details_screen.dart';
import '../screens/villager_content/villager_content_chooser_screen.dart';
import '../screens/villager_content/villager_content_editor_screen.dart';
import '../screens/villager_content/villager_content_section_screen.dart';
import '../screens/villager_content/villager_content_details_screen.dart';
import '../screens/not_found/not_found_screen.dart';
import '../screens/enquiries/enquiry_details_screen.dart';
import '../models/villager_listing.dart';
import '../models/villager_content.dart';
import 'app_routes.dart';
import 'villager_destination.dart';

List<RouteBase> villagerWorkspaceRoutes() => [
  GoRoute(
    path: AppRoutes.villagerEnquiryDetailsPath,
    name: AppRoutes.villagerEnquiryDetails,
    redirect: (context, state) => villagerWorkspaceRedirect(context),
    builder: (context, state) => EnquiryDetailsScreen(
      key: state.pageKey,
      id: int.tryParse(state.pathParameters['enquiryId'] ?? '') ?? 0,
      host: true,
    ),
  ),
  ShellRoute(
    redirect: (context, state) => villagerWorkspaceRedirect(context),
    builder: (context, state, child) =>
        VillagerWorkspaceLayout(location: state.uri.path, child: child),
    routes: [
      GoRoute(
        path: AppRoutes.villagerWorkspacePath,
        name: AppRoutes.villagerWorkspace,
        builder: (context, state) => const VillagerDashboardScreen(),
      ),
      GoRoute(
        path: AppRoutes.villagerListingsPath,
        name: AppRoutes.villagerListings,
        builder: (context, state) => VillagerListingsScreen(
          key: ValueKey(state.uri.toString()),
          initialStatus:
              [ListingApprovalStatus.approved, ListingApprovalStatus.pending]
                  .where(
                    (status) =>
                        status.name == state.uri.queryParameters['status'],
                  )
                  .firstOrNull,
        ),
      ),
      GoRoute(
        path: AppRoutes.villagerEnquiriesPath,
        name: AppRoutes.villagerEnquiries,
        builder: (context, state) => const VillagerRequestsScreen(),
      ),
    ],
  ),
  GoRoute(
    path: AppRoutes.villagerContentChooserPath,
    name: AppRoutes.villagerContentChooser,
    redirect: (context, state) => villagerWorkspaceRedirect(context),
    builder: (context, state) => const VillagerContentChooserScreen(),
  ),
  GoRoute(
    path: AppRoutes.villagerCreateContentPath,
    name: AppRoutes.villagerCreateContent,
    redirect: (context, state) => villagerWorkspaceRedirect(context),
    builder: (context, state) => VillagerContentEditorScreen(
      key: ValueKey('create-${state.pathParameters['module']}'),
      module: state.pathParameters['module']!,
    ),
  ),
  GoRoute(
    path: AppRoutes.villagerEditContentPath,
    name: AppRoutes.villagerEditContent,
    redirect: (context, state) => villagerWorkspaceRedirect(context),
    builder: (context, state) {
      final id = int.tryParse(state.pathParameters['contentId'] ?? '');
      return id == null || id <= 0
          ? const NotFoundScreen()
          : VillagerContentEditorScreen(
              key: ValueKey('edit-${state.pathParameters['module']}-$id'),
              module: state.pathParameters['module']!,
              recordId: id,
            );
    },
  ),
  GoRoute(
    path: AppRoutes.villagerContentSectionPath,
    name: AppRoutes.villagerContentSection,
    redirect: (context, state) => villagerWorkspaceRedirect(context),
    builder: (context, state) => VillagerContentSectionScreen(
      key: ValueKey(
        'section-${state.pathParameters['module']}-${state.uri.query}',
      ),
      module: state.pathParameters['module']!,
      initialStatus: ContentStatus.values
          .where((status) => status.name == state.uri.queryParameters['status'])
          .firstOrNull,
    ),
  ),
  GoRoute(
    path: AppRoutes.villagerViewContentPath,
    name: AppRoutes.villagerViewContent,
    redirect: (context, state) => villagerWorkspaceRedirect(context),
    builder: (context, state) {
      final id = int.tryParse(state.pathParameters['contentId'] ?? '');
      return id == null || id <= 0
          ? const NotFoundScreen()
          : VillagerContentDetailsScreen(
              key: ValueKey('view-${state.pathParameters['module']}-$id'),
              module: state.pathParameters['module']!,
              recordId: id,
            );
    },
  ),
  GoRoute(
    path: AppRoutes.villagerCreateListingPath,
    name: AppRoutes.villagerCreateListing,
    redirect: (context, state) => villagerWorkspaceRedirect(context),
    builder: (context, state) => const VillagerListingEditorScreen(),
  ),
  GoRoute(
    path: AppRoutes.villagerEditListingPath,
    name: AppRoutes.villagerEditListing,
    redirect: (context, state) => villagerWorkspaceRedirect(context),
    builder: (context, state) => VillagerListingEditorScreen(
      listingId: state.pathParameters[AppRoutes.listingIdParameter],
    ),
  ),
  GoRoute(
    path: AppRoutes.villagerListingDetailsPath,
    name: AppRoutes.villagerListingDetails,
    redirect: (context, state) => villagerWorkspaceRedirect(context),
    builder: (context, state) => VillagerListingDetailsScreen(
      listingId: state.pathParameters[AppRoutes.listingIdParameter]!,
    ),
  ),
  GoRoute(
    path: AppRoutes.villagerRequestDetailsPath,
    name: AppRoutes.villagerRequestDetails,
    redirect: (context, state) => villagerWorkspaceRedirect(context),
    builder: (context, state) => VillagerRequestDetailsScreen(
      requestId: state.pathParameters[AppRoutes.activityIdParameter]!,
    ),
  ),
];
