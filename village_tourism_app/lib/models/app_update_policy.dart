enum MobilePlatform { android, ios }

class AppVersion implements Comparable<AppVersion> {
  AppVersion.parse(this.label) {
    if (!RegExp(
      r'^(0|[1-9][0-9]{0,4})\.(0|[1-9][0-9]{0,4})\.(0|[1-9][0-9]{0,4})$',
    ).hasMatch(label)) {
      throw const FormatException('Invalid app version.');
    }
    _parts = label.split('.').map(int.parse).toList(growable: false);
  }

  final String label;
  late final List<int> _parts;

  @override
  int compareTo(AppVersion other) {
    for (var index = 0; index < 3; index++) {
      final result = _parts[index].compareTo(other._parts[index]);
      if (result != 0) return result;
    }
    return 0;
  }
}

class AppUpdatePolicy {
  const AppUpdatePolicy({this.minimumVersion, this.storeUrl});

  factory AppUpdatePolicy.fromJson(
    Map<String, dynamic> json,
    MobilePlatform platform,
  ) {
    if (!json.containsKey('minimum_version') ||
        !json.containsKey('store_url')) {
      throw const FormatException('Incomplete app update settings.');
    }
    final minimum = json['minimum_version'];
    final link = json['store_url'];
    if (minimum == null) {
      return const AppUpdatePolicy();
    }
    if (minimum is! String || link is! String) {
      throw const FormatException('Invalid app update settings.');
    }
    final uri = Uri.tryParse(link);
    if (uri == null || !isValidStoreUrl(uri, platform)) {
      throw const FormatException('Invalid app store link.');
    }
    return AppUpdatePolicy(
      minimumVersion: AppVersion.parse(minimum),
      storeUrl: uri,
    );
  }

  final AppVersion? minimumVersion;
  final Uri? storeUrl;

  bool requiresUpdate(AppVersion installed) =>
      minimumVersion != null && installed.compareTo(minimumVersion!) < 0;

  Map<String, dynamic> toJson() => {
    'minimum_version': minimumVersion?.label,
    'store_url': storeUrl?.toString(),
  };

  static bool isValidStoreUrl(Uri uri, MobilePlatform platform) {
    if (uri.scheme != 'https' ||
        uri.userInfo.isNotEmpty ||
        uri.hasPort ||
        uri.hasFragment ||
        uri.toString().length > 2048) {
      return false;
    }
    if (platform == MobilePlatform.android) {
      final id = uri.queryParameters['id'];
      return uri.host == 'play.google.com' &&
          uri.path == '/store/apps/details' &&
          id != null &&
          RegExp(
            r'^[a-z][a-z0-9_]*(?:\.[a-z][a-z0-9_]*)+$',
            caseSensitive: false,
          ).hasMatch(id);
    }
    return uri.host == 'apps.apple.com' &&
        RegExp(r'^/(?:[a-z]{2}/)?app/(?:[^/]+/)?id[1-9][0-9]*/?$')
            .hasMatch(uri.path);
  }
}
