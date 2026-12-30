import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

import 'data/notification_repository.dart';
import 'data/push_device_repository.dart';
import 'providers/push_notifications_provider.dart';
import 'service/push_messaging.dart';

import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';

import 'app_branding.dart';
import 'data/tourist_catalog_repository.dart';
import 'providers/tourist_catalog_provider.dart';
import 'data/villager_content_repository.dart';
import 'data/tourist_repository.dart';
import 'widgets/tourist_session_restore.dart';
import 'providers/villager_content_provider.dart';
import 'data/villager_repository.dart';
import 'data/villager_listing_repository.dart';
import 'data/location_repository.dart';
import 'providers/village_directory_provider.dart';
import 'data/enquiry_repository.dart';
import 'models/tourist_activity.dart';
import 'providers/enquiry_provider.dart';
import 'providers/villager_workspace_provider.dart';
import 'providers/app_session_provider.dart';
import 'providers/location_provider.dart';
import 'navigator/app_router.dart';
import 'theme/app_theme.dart';
import 'theme/heritage_theme.dart';
import 'providers/tourist_session_provider.dart';
import 'providers/tourist_activity_provider.dart';
import 'providers/villager_onboarding_provider.dart';
import 'providers/app_preferences_provider.dart';
import 'providers/listing_photo_provider.dart';
import 'providers/notifications_provider.dart';
import 'widgets/app_display_settings.dart';
import 'widgets/villager_session_monitor.dart';
import 'widgets/villager_session_restore.dart';
import 'service/villager_session_store.dart';
import 'service/installed_app_version.dart';
import 'providers/connection_provider.dart';
import 'service/connection_monitor.dart';
import 'widgets/connection_guard.dart';
import 'data/app_update_repository.dart';
import 'models/app_update_policy.dart';
import 'providers/app_update_provider.dart';
import 'widgets/app_update_guard.dart';
import 'widgets/initial_state_selection_guard.dart';

class TourismApp extends StatelessWidget {
  const TourismApp({
    this.preferences,
    this.imagePicker,
    this.locationRepository,
    this.villagerRepository,
    this.listingRepository,
    this.contentRepository,
    this.touristRepository,
    this.catalogRepository,
    this.enquiryRepository,
    this.notificationRepository,
    this.notificationUpdates,
    this.requestPushPermission,
    this.pushMessaging,
    this.pushDeviceRepository,
    this.connection,
    this.appUpdate,
    this.initialActivities = const [],
    super.key,
  });

  final SharedPreferences? preferences;
  final ImagePicker? imagePicker;
  final LocationRepository? locationRepository;
  final VillagerRepository? villagerRepository;
  final VillagerListingRepository? listingRepository;
  final VillagerContentRepository? contentRepository;
  final TouristRepository? touristRepository;
  final TouristCatalogRepository? catalogRepository;
  final EnquiryRepository? enquiryRepository;
  final NotificationRepository? notificationRepository;
  final Stream<void>? notificationUpdates;
  final Future<void> Function()? requestPushPermission;
  final PushMessaging? pushMessaging;
  final PushDeviceRepository? pushDeviceRepository;
  final ConnectionProvider? connection;
  final AppUpdateProvider? appUpdate;
  final Iterable<TouristActivity> initialActivities;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<AppUpdateRepository>(
          create: (_) => AppUpdateRepository(),
          dispose: (_, repository) => repository.close(),
        ),
        ChangeNotifierProvider(
          lazy: false,
          create: (context) =>
              (appUpdate ??
                    AppUpdateProvider(
                      platform: kIsWeb
                          ? null
                          : switch (defaultTargetPlatform) {
                              TargetPlatform.android => MobilePlatform.android,
                              TargetPlatform.iOS => MobilePlatform.ios,
                              _ => null,
                            },
                      loadVersion: loadInstalledAppVersion,
                      loadPolicy: context
                          .read<AppUpdateRepository>()
                          .fetchPolicy,
                      preferences: preferences,
                    ))
                ..check(),
        ),
        ChangeNotifierProvider(
          lazy: false,
          create: (_) => (connection ?? createConnectionProvider())..start(),
        ),
        Provider<LocationRepository>(
          create: (context) =>
              locationRepository ??
              LocationRepository(
                connection: context.read<ConnectionProvider>(),
              ),
          dispose: (_, repository) => repository.close(),
        ),
        Provider<TouristCatalogRepository>(
          create: (context) =>
              catalogRepository ??
              TouristCatalogRepository(
                connection: context.read<ConnectionProvider>(),
              ),
          dispose: (_, repository) => repository.close(),
        ),
        ChangeNotifierProvider(
          create: (context) => TouristCatalogProvider(
            context.read<TouristCatalogRepository>(),
            context.read<LocationRepository>(),
            preferences: preferences,
          )..start(),
        ),
        ChangeNotifierProvider(
          create: (context) =>
              VillageDirectoryProvider(context.read<LocationRepository>()),
        ),
        ChangeNotifierProvider(
          create: (_) => AppPreferencesProvider(preferences),
        ),
        ChangeNotifierProvider(create: (_) => LocationProvider(preferences)),
        Provider<TouristRepository>(
          create: (context) =>
              touristRepository ??
              TouristRepository(connection: context.read<ConnectionProvider>()),
          dispose: (_, repository) => repository.close(),
        ),
        ChangeNotifierProvider(
          lazy: false,
          create: (context) => TouristSessionProvider(
            repository: context.read<TouristRepository>(),
            sessionStore: VillagerSessionStore(
              key: 'setu.tourist.access_token',
            ),
          )..restoreSession(),
        ),
        Provider<VillagerRepository>(
          create: (context) =>
              villagerRepository ??
              VillagerRepository(
                connection: context.read<ConnectionProvider>(),
              ),
          dispose: (_, repository) => repository.close(),
        ),
        ChangeNotifierProvider(
          create: (context) => VillagerOnboardingProvider(
            repository: context.read<VillagerRepository>(),
            sessionStore: VillagerSessionStore(),
            availableVillages: () =>
                context.read<VillageDirectoryProvider>().availableVillages,
          )..restoreSession(),
        ),
        ChangeNotifierProvider(
          create: (context) => AppSessionProvider(
            context.read<TouristSessionProvider>(),
            context.read<VillagerOnboardingProvider>(),
          ),
        ),
        Provider<EnquiryRepository>(
          create: (context) =>
              enquiryRepository ??
              EnquiryRepository(connection: context.read<ConnectionProvider>()),
          dispose: (_, repository) => repository.close(),
        ),
        ChangeNotifierProvider(
          create: (context) => EnquiryProvider(
            context.read<AppSessionProvider>(),
            context.read<EnquiryRepository>(),
          ),
        ),
        ChangeNotifierProvider(
          create: (context) => TouristActivityProvider(
            context.read<TouristSessionProvider>(),
            initialActivities: initialActivities,
          ),
        ),
        Provider<VillagerContentRepository>(
          create: (context) =>
              contentRepository ??
              VillagerContentRepository(
                connection: context.read<ConnectionProvider>(),
              ),
          dispose: (_, repository) => repository.close(),
        ),
        ChangeNotifierProvider(
          lazy: false,
          create: (context) => VillagerContentProvider(
            context.read<VillagerOnboardingProvider>(),
            context.read<VillagerContentRepository>(),
          ),
        ),
        Provider<VillagerListingRepository>(
          create: (context) =>
              listingRepository ??
              VillagerListingRepository(
                connection: context.read<ConnectionProvider>(),
              ),
          dispose: (_, repository) => repository.close(),
        ),
        ChangeNotifierProvider(
          create: (context) => VillagerWorkspaceProvider(
            context.read<VillagerOnboardingProvider>(),
            context.read<TouristActivityProvider>(),
            repository: context.read<VillagerListingRepository>(),
          ),
        ),
        ChangeNotifierProvider(
          lazy: false,
          create: (context) => ListingPhotoProvider(
            context.read<VillagerOnboardingProvider>(),
            picker: imagePicker,
            preferences: preferences,
          )..recover(),
        ),
        Provider<NotificationRepository>(
          create: (context) =>
              notificationRepository ??
              NotificationRepository(
                connection: context.read<ConnectionProvider>(),
              ),
          dispose: (_, repository) => repository.close(),
        ),
        Provider<PushDeviceRepository>(
          create: (_) => pushDeviceRepository ?? PushDeviceRepository(),
          dispose: (_, repository) => repository.close(),
        ),
        ChangeNotifierProvider(
          lazy: false,
          create: (context) => PushNotificationsProvider(
            context.read<AppSessionProvider>(),
            context.read<PushDeviceRepository>(),
            context.read<NotificationRepository>(),
            messaging: pushMessaging,
            requestPermission: requestPushPermission,
          ),
        ),
        ChangeNotifierProvider(
          lazy: false,
          create: (context) => NotificationsProvider(
            context.read<AppSessionProvider>(),
            context.read<NotificationRepository>(),
            pushUpdates: notificationUpdates,
            requestPushPermission: () async {
              await requestPushPermission?.call();
              if (context.mounted) {
                await context.read<PushNotificationsProvider>().refresh();
              }
            },
          ),
        ),
      ],
      child: const _RoutedTourismApp(),
    );
  }
}

class _RoutedTourismApp extends StatefulWidget {
  const _RoutedTourismApp();

  @override
  State<_RoutedTourismApp> createState() => _RoutedTourismAppState();
}

class _RoutedTourismAppState extends State<_RoutedTourismApp> {
  late final _router = createAppRouter(context.read<AppSessionProvider>());
  late final _push = context.read<PushNotificationsProvider>();

  @override
  void initState() {
    super.initState();
    _push.addListener(_openPush);
    _openPush();
  }

  void _openPush() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final item = _push.takeDestination();
      if (item != null) {
        _router.pushNamed(item.route, pathParameters: item.parameters);
        context.read<NotificationsProvider>().load(refresh: true);
      }
    });
  }

  @override
  void dispose() {
    _push.removeListener(_openPush);
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp.router(
    title: AppBranding.name,
    debugShowCheckedModeBanner: false,
    theme: AppTheme.lightFor(
      HeritageTheme.selectedRegion(context).primaryColor,
      background: HeritageTheme.selectedRegion(context).backgroundColor,
    ),
    routerConfig: _router,
    themeAnimationDuration: context.watch<AppPreferencesProvider>().reduceMotion
        ? Duration.zero
        : kThemeAnimationDuration,
    builder: (context, child) => HeritageTheme(
      child: VillagerSessionMonitor(
        child: AppDisplaySettings(
          child: ConnectionGuard(
            child: AppUpdateGuard(
              child: VillagerSessionRestore(
                child: TouristSessionRestore(
                  child: InitialStateSelectionGuard(child: child!),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
