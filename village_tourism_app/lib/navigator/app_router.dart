import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../providers/villager_workspace_provider.dart';
import '../providers/app_session_provider.dart';

import '../data/demo_attractions.dart';
import '../data/demo_listings.dart';
import '../models/listing.dart';
import '../models/tourist_listing.dart';
import '../screens/activity/activity_screen.dart';
import '../screens/attraction_details/attraction_details_screen.dart';
import '../screens/explore/explore_screen.dart';
import '../screens/listing_details/listing_details_screen.dart';
import '../screens/listing_details/tourist_listing_details_screen.dart';
import '../screens/main_layout/main_layout.dart';
import '../screens/not_found/not_found_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../screens/search/search_screen.dart';
import '../screens/villages/villages_screen.dart';
import 'app_routes.dart';
import 'tourist_routes.dart';
import 'tourist_action_routes.dart';
import 'villager_routes.dart';
import 'villager_workspace_routes.dart';
import 'role_redirect.dart';
import 'shared_routes.dart';

GoRouter createAppRouter(AppSessionProvider session) {
  return GoRouter(
    initialLocation: AppRoutes.explorePath,
    refreshListenable: session,
    redirect: (context, state) => roleRedirect(session, state),
    routes: [
      GoRoute(
        path: AppRoutes.touristListingDetailsPath,
        name: AppRoutes.touristListingDetails,
        builder: (context, state) => TouristListingDetailsScreen(
          key: state.pageKey,
          module: state.pathParameters['module']!,
          id: int.tryParse(state.pathParameters['contentId'] ?? '') ?? 0,
        ),
      ),
      GoRoute(
        path: AppRoutes.rootPath,
        redirect: (context, state) => AppRoutes.explorePath,
      ),
      GoRoute(
        path: AppRoutes.attractionDetailsPath,
        name: AppRoutes.attractionDetails,
        builder: (context, state) {
          final attraction = attractionById(
            state.pathParameters[AppRoutes.attractionIdParameter],
          );
          return attraction == null
              ? const NotFoundScreen()
              : AttractionDetailsScreen(attraction: attraction);
        },
      ),
      GoRoute(
        path: AppRoutes.listingDetailsPath,
        name: AppRoutes.listingDetails,
        builder: (context, state) {
          final listing = listingById(
            state.pathParameters[AppRoutes.listingIdParameter],
            source: context.watch<VillagerWorkspaceProvider>().publicListings,
          );
          return listing == null
              ? const NotFoundScreen()
              : ListingDetailsScreen(listing: listing);
        },
      ),
      GoRoute(
        path: AppRoutes.searchPath,
        name: AppRoutes.search,
        builder: (context, state) => SearchScreen(
          key: ValueKey(state.uri.toString()),
          nearMe: state.uri.queryParameters['near_me'] == '1',
          initialCommunity: switch (state.uri.queryParameters['community']) {
            final String community
                when community.trim().isNotEmpty && community.length <= 150 =>
              community.trim(),
            _ => null,
          },
          initialCategory: switch (state.uri.queryParameters['category']) {
            final String category
                when category.trim().isNotEmpty && category.length <= 150 =>
              category.trim(),
            _ => null,
          },
          initialModule:
              touristListingModules.containsKey(
                state.uri.queryParameters['module'],
              )
              ? state.uri.queryParameters['module']
              : null,
          initialNearestFirst:
              state.uri.queryParameters[AppRoutes.sortQueryParameter] ==
              AppRoutes.nearestSort,
          initialQuery:
              state.uri.queryParameters[AppRoutes.searchQueryParameter] ?? '',
          initialType: ListingType.values
              .where(
                (type) =>
                    type.name ==
                    state.uri.queryParameters[AppRoutes
                        .listingTypeQueryParameter],
              )
              .firstOrNull,
        ),
      ),
      GoRoute(
        path: AppRoutes.villagesPath,
        name: AppRoutes.villages,
        builder: (context, state) => const VillagesScreen(),
      ),
      ...sharedRoutes(),
      ...touristRoutes(),
      ...touristActionRoutes(),
      ...villagerRoutes(),
      ...villagerWorkspaceRoutes(),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            MainLayout(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.explorePath,
                name: AppRoutes.explore,
                builder: (context, state) => const ExploreScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.activityPath,
                name: AppRoutes.activity,
                builder: (context, state) => ActivityScreen(
                  requestId:
                      state.uri.queryParameters[AppRoutes.activityIdParameter],
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.profilePath,
                name: AppRoutes.profile,
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) => const NotFoundScreen(),
  );
}
