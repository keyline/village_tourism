class YouTubeVideo {
  static String? id(String value) {
    final uri = Uri.tryParse(value.trim());
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.userInfo.isNotEmpty ||
        uri.hasPort) {
      return null;
    }
    String? id;
    if (uri.host == 'youtu.be') {
      id = uri.path.startsWith('/') ? uri.path.substring(1) : '';
    } else if ([
      'youtube.com',
      'www.youtube.com',
      'm.youtube.com',
      'www.youtube-nocookie.com',
    ].contains(uri.host)) {
      id = uri.path == '/watch'
          ? uri.queryParameters['v']
          : RegExp(r'^/(?:shorts|live|embed)/([A-Za-z0-9_-]{11})/?$')
                .firstMatch(uri.path)
                ?.group(1);
    }
    return id != null && RegExp(r'^[A-Za-z0-9_-]{11}$').hasMatch(id)
        ? id
        : null;
  }

  static Uri watch(String id) =>
      Uri.https('www.youtube.com', '/watch', {'v': id});
  static String thumbnail(String id) =>
      'https://i.ytimg.com/vi/$id/hqdefault.jpg';
}
