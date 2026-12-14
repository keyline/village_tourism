import 'package:flutter/material.dart';

import 'data/notification_repository.dart';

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
  final Iterable<TouristActivity> initialActivities;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<LocationRepository>(
          create: (_) => locationRepository ?? LocationRepository(),
          dispose: (_, repository) => repository.close(),
        ),
        Provider<TouristCatalogRepository>(
          create: (_) => catalogRepository ?? TouristCatalogRepository(),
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
          create: (_) => touristRepository ?? TouristRepository(),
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
          create: (_) => villagerRepository ?? VillagerRepository(),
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
          create: (_) => enquiryRepository ?? EnquiryRepository(),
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
          create: (_) => contentRepository ?? VillagerContentRepository(),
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
          create: (_) => listingRepository ?? VillagerListingRepository(),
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
          create: (_) => notificationRepository ?? NotificationRepository(),
          dispose: (_, repository) => repository.close(),
        ),
        ChangeNotifierProvider(
          lazy: false,
          create: (context) => NotificationsProvider(
            context.read<AppSessionProvider>(),
            context.read<NotificationRepository>(),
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

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp.router(
    title: AppBranding.name,
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light,
    routerConfig: _router,
    themeAnimationDuration: context.watch<AppPreferencesProvider>().reduceMotion
        ? Duration.zero
        : kThemeAnimationDuration,
    builder: (context, child) => VillagerSessionMonitor(
      child: AppDisplaySettings(
        child: VillagerSessionRestore(
          child: TouristSessionRestore(child: child!),
        ),
      ),
    ),
  );
}
