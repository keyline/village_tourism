import 'package:go_router/go_router.dart';

import '../providers/app_session_provider.dart';
import 'app_routes.dart';
import 'villager_destination.dart';

String? roleRedirect(AppSessionProvider session, GoRouterState state) {
  final path = state.uri.path;
  if ([
    AppRoutes.notificationsPath,
    AppRoutes.settingsPath,
    AppRoutes.aboutPath,
  ].contains(path)) {
    return null;
  }
  final villagerPath = path == '/villager' || path.startsWith('/villager/');
  if (session.isVillager) {
    if (path == AppRoutes.profilePath) return AppRoutes.villagerProfilePath;
    return villagerPath ? null : villagerDestination(session.villager);
  }
  if (session.isTourist &&
      (villagerPath || path == AppRoutes.accountRolePath)) {
    return AppRoutes.profilePath;
  }
  if (path == AppRoutes.villagerProfilePath) return AppRoutes.profilePath;
  return null;
}
