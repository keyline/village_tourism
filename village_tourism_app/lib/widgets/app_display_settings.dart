import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_preferences_provider.dart';

class AppDisplaySettings extends StatelessWidget {
  const AppDisplaySettings({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppPreferencesProvider>();
    final media = MediaQuery.of(context);
    return MediaQuery(
      data: media
          .copyWith(
            textScaler: settings.largerText
                ? const TextScaler.linear(1.15)
                : TextScaler.noScaling,
            boldText: false,
            disableAnimations: media.disableAnimations || settings.reduceMotion,
          )
          .applyTextStyleOverrides(
            lineHeightScaleFactorOverride: null,
            letterSpacingOverride: null,
            wordSpacingOverride: null,
            paragraphSpacingOverride: null,
          ),
      child: child,
    );
  }
}
