import 'package:package_info_plus/package_info_plus.dart';

Future<String> loadInstalledAppVersion({
  String buildVersion = const String.fromEnvironment('FLUTTER_BUILD_NAME'),
}) async {
  // Flutter embeds the version used by Android versionName and iOS bundle metadata.
  if (buildVersion.isNotEmpty) return buildVersion;
  return (await PackageInfo.fromPlatform()).version;
}
