import 'package:go_router/go_router.dart';

import '../screens/villager_workspace/villager_workspace_layout.dart';
import '../screens/villager_workspace/villager_dashboard_screen.dart';
import '../screens/villager_listings/villager_listings_screen.dart';
import '../screens/villager_listing_editor/villager_listing_editor_screen.dart';
import '../screens/villager_listing_details/villager_listing_details_screen.dart';
import '../screens/villager_requests/villager_requests_screen.dart';
import '../screens/villager_request_details/villager_request_details_screen.dart';
import 'app_routes.dart';
import 'villager_destination.dart';

List<RouteBase> villagerWorkspaceRoutes() => [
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
        builder: (context, state) => const VillagerListingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.villagerEnquiriesPath,
        name: AppRoutes.villagerEnquiries,
        builder: (context, state) => const VillagerRequestsScreen(),
      ),
      GoRoute(
        path: AppRoutes.villagerRegistrationsPath,
        name: AppRoutes.villagerRegistrations,
        builder: (context, state) =>
            const VillagerRequestsScreen(registrations: true),
      ),
    ],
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
