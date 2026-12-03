import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../screens/edit_profile/edit_profile_screen.dart';
import '../screens/tourist_otp/tourist_otp_screen.dart';
import '../screens/tourist_sign_in/tourist_sign_in_screen.dart';
import '../providers/tourist_session_provider.dart';
import 'app_routes.dart';
import 'tourist_destination.dart';

List<GoRoute> touristRoutes() => [
  GoRoute(
    path: AppRoutes.signInPath,
    name: AppRoutes.signIn,
    redirect: (context, state) =>
        context.read<TouristSessionProvider>().isSignedIn
        ? touristDestination(
                state.uri.queryParameters[AppRoutes.returnToQueryParameter],
              ) ??
              AppRoutes.profilePath
        : null,
    builder: (context, state) => TouristSignInScreen(
      returnTo: state.uri.queryParameters[AppRoutes.returnToQueryParameter],
    ),
  ),
  GoRoute(
    path: AppRoutes.verifyEmailPath,
    name: AppRoutes.verifyEmail,
    redirect: (context, state) {
      final session = context.read<TouristSessionProvider>();
      final destination = touristDestination(
        state.uri.queryParameters[AppRoutes.returnToQueryParameter],
      );
      if (session.isSignedIn) return destination ?? AppRoutes.profilePath;
      return session.pendingEmail == null
          ? destination == null
                ? AppRoutes.signInPath
                : touristSignInLocation(destination)
          : null;
    },
    builder: (context, state) => TouristOtpScreen(
      returnTo: state.uri.queryParameters[AppRoutes.returnToQueryParameter],
    ),
  ),
  GoRoute(
    path: AppRoutes.editProfilePath,
    name: AppRoutes.editProfile,
    redirect: (context, state) =>
        context.read<TouristSessionProvider>().isSignedIn
        ? null
        : AppRoutes.signInPath,
    builder: (context, state) => const EditProfileScreen(),
  ),
];
