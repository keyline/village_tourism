import 'package:go_router/go_router.dart';

import '../data/demo_attractions.dart';
import '../data/demo_listings.dart';
import '../models/listing.dart';
import '../screens/activity/activity_screen.dart';
import '../screens/attraction_details/attraction_details_screen.dart';
import '../screens/explore/explore_screen.dart';
import '../screens/listing_details/listing_details_screen.dart';
import '../screens/main_layout/main_layout.dart';
import '../screens/not_found/not_found_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../screens/search/search_screen.dart';
import '../screens/villages/villages_screen.dart';
import 'app_routes.dart';

GoRouter createAppRouter() {
  return GoRouter(
    initialLocation: AppRoutes.explorePath,
    routes: [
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
                builder: (context, state) => const ActivityScreen(),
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
