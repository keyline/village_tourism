import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_branding.dart';
import 'location_provider.dart';
import 'navigator/app_router.dart';
import 'theme/app_theme.dart';

class TourismApp extends StatefulWidget {
  const TourismApp({this.preferences, super.key});

  final SharedPreferences? preferences;

  @override
  State<TourismApp> createState() => _TourismAppState();
}

class _TourismAppState extends State<TourismApp> {
  final _router = createAppRouter();

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => LocationProvider(widget.preferences),
      child: MaterialApp.router(
        title: AppBranding.name,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        routerConfig: _router,
      ),
    );
  }
}
