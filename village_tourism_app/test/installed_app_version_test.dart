import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:setu/models/app_update_policy.dart';
import 'package:setu/providers/app_update_provider.dart';
import 'package:setu/service/installed_app_version.dart';

void main() {
  setUp(() {
    PackageInfo.setMockInitialValues(
      appName: 'SETU',
      packageName: 'com.example.setu_app',
      version: '2.0.0',
      buildNumber: '1',
      buildSignature: '',
    );
  });

  test(
    'uses the embedded build version without relying on native metadata',
    () async {
      expect(await loadInstalledAppVersion(buildVersion: '0.1.0'), '0.1.0');
    },
  );

  test(
    'falls back to native metadata when build metadata is unavailable',
    () async {
      expect(await loadInstalledAppVersion(buildVersion: ''), '2.0.0');
    },
  );

  test(
    'embedded version still enforces the admin minimum on both platforms',
    () async {
      final preferences = await SharedPreferences.getInstance();
      for (final platform in MobilePlatform.values) {
        final update = AppUpdateProvider(
          platform: platform,
          preferences: preferences,
          loadVersion: () => loadInstalledAppVersion(buildVersion: '0.1.0'),
          loadPolicy: (_) async => AppUpdatePolicy(
            minimumVersion: AppVersion.parse('1.0.0'),
            storeUrl: Uri.parse(
              platform == MobilePlatform.android
                  ? 'https://play.google.com/store/apps/details?id=com.example.setu_app'
                  : 'https://apps.apple.com/app/id123456789',
            ),
          ),
        );
        addTearDown(update.dispose);
        await update.check();
        expect(update.checkFailed, isFalse);
        expect(update.installedVersion, '0.1.0');
        expect(update.requiresUpdate, isTrue);
        expect(update.isBlocked, isTrue);
      }
    },
  );
}
