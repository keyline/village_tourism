import 'package:go_router/go_router.dart';

import '../screens/about/about_screen.dart';
import '../screens/notifications/notifications_screen.dart';
import '../screens/settings/settings_screen.dart';
import 'app_routes.dart';

List<RouteBase> sharedRoutes() => [
  GoRoute(
    path: AppRoutes.notificationsPath,
    name: AppRoutes.notifications,
    builder: (context, state) => const NotificationsScreen(),
  ),
  GoRoute(
    path: AppRoutes.settingsPath,
    name: AppRoutes.settings,
    builder: (context, state) => const SettingsScreen(),
  ),
  GoRoute(
    path: AppRoutes.aboutPath,
    name: AppRoutes.about,
    builder: (context, state) => const AboutScreen(),
  ),
];
