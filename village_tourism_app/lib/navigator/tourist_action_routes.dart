import 'package:flutter/widgets.dart';

import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../data/demo_listings.dart';
import '../screens/enquiries/enquiry_create_screen.dart';
import '../screens/enquiries/enquiry_details_screen.dart';
import '../screens/activity_details/activity_details_screen.dart';
import '../screens/listing_request/listing_request_screen.dart';
import '../screens/not_found/not_found_screen.dart';
import '../screens/request_confirmation/request_confirmation_screen.dart';
import '../providers/tourist_session_provider.dart';
import '../providers/villager_workspace_provider.dart';
import 'app_routes.dart';
import 'tourist_destination.dart';

List<GoRoute> touristActionRoutes() => [
  GoRoute(
    path: AppRoutes.enquirePath,
    name: AppRoutes.enquire,
    redirect: (context, state) =>
        context.read<TouristSessionProvider>().isSignedIn
        ? null
        : touristSignInLocation(state.uri.path),
    builder: (context, state) => EnquiryCreateScreen(
      key: ValueKey((
        state.pathParameters['module'],
        state.pathParameters['contentId'],
      )),
      module: state.pathParameters['module']!,
      contentId: int.tryParse(state.pathParameters['contentId'] ?? '') ?? 0,
    ),
  ),
  GoRoute(
    path: AppRoutes.enquiryDetailsPath,
    name: AppRoutes.enquiryDetails,
    redirect: (context, state) =>
        context.read<TouristSessionProvider>().isSignedIn
        ? null
        : touristSignInLocation(state.uri.path),
    builder: (context, state) => EnquiryDetailsScreen(
      key: state.pageKey,
      id: int.tryParse(state.pathParameters['enquiryId'] ?? '') ?? 0,
      submitted: state.uri.queryParameters['sent'] == '1',
    ),
  ),
  GoRoute(
    path: AppRoutes.requestPath,
    name: AppRoutes.request,
    redirect: (context, state) {
      final listing = listingById(
        state.pathParameters[AppRoutes.listingIdParameter],
        source: context.read<VillagerWorkspaceProvider>().publicListings,
      );
      if (listing == null) return null;
      if (!context.read<TouristSessionProvider>().isSignedIn) {
        return touristSignInLocation(state.uri.path);
      }
      return null;
    },
    builder: (context, state) {
      final listing = listingById(
        state.pathParameters[AppRoutes.listingIdParameter],
        source: context.watch<VillagerWorkspaceProvider>().publicListings,
      );
      return listing == null
          ? const NotFoundScreen()
          : ListingRequestScreen(listing: listing);
    },
  ),
  GoRoute(
    path: AppRoutes.requestConfirmationPath,
    name: AppRoutes.requestConfirmation,
    redirect: (context, state) =>
        context.read<TouristSessionProvider>().isSignedIn
        ? null
        : touristSignInLocation(state.uri.path),
    builder: (context, state) => RequestConfirmationScreen(
      activityId: state.pathParameters[AppRoutes.activityIdParameter]!,
    ),
  ),
  GoRoute(
    path: AppRoutes.activityDetailsPath,
    name: AppRoutes.activityDetails,
    redirect: (context, state) =>
        context.read<TouristSessionProvider>().isSignedIn
        ? null
        : touristSignInLocation(state.uri.path),
    builder: (context, state) => ActivityDetailsScreen(
      activityId: state.pathParameters[AppRoutes.activityIdParameter]!,
    ),
  ),
];
