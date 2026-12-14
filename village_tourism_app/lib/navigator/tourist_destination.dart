import '../data/demo_listings.dart';
import '../models/tourist_listing.dart';
import 'app_routes.dart';

String? touristDestination(String? value) {
  final uri = Uri.tryParse(value ?? '');
  if (uri == null ||
      uri.hasScheme ||
      uri.hasAuthority ||
      uri.hasQuery ||
      uri.hasFragment) {
    return null;
  }
  final parts = uri.pathSegments;
  if (parts.length == 4 &&
      parts[0] == 'discover' &&
      parts[3] == 'enquire' &&
      touristListingModules.containsKey(parts[1]) &&
      (int.tryParse(parts[2]) ?? 0) > 0) {
    return uri.path;
  }
  if (parts.length == 2 &&
      parts[0] == 'enquiries' &&
      (int.tryParse(parts[1]) ?? 0) > 0) {
    return uri.path;
  }
  if (uri.path == AppRoutes.activityPath) return uri.path;
  if (parts.length == 3 &&
      parts[0] == 'listings' &&
      parts[2] == 'request' &&
      listingById(parts[1]) != null) {
    return uri.path;
  }
  if ((parts.length == 2 || parts.length == 3 && parts[2] == 'confirmation') &&
      parts[0] == 'activity' &&
      RegExp(r'^[A-Za-z0-9-]+$').hasMatch(parts[1])) {
    return uri.path;
  }
  return null;
}

Map<String, String> touristReturnQuery(String? value) {
  final destination = touristDestination(value);
  return destination == null
      ? {}
      : {AppRoutes.returnToQueryParameter: destination};
}

String touristSignInLocation(String destination) => Uri(
  path: AppRoutes.signInPath,
  queryParameters: touristReturnQuery(destination),
).toString();
