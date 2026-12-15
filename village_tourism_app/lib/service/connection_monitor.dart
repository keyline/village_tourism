import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';

import '../providers/connection_provider.dart';
import 'api_client.dart';
import 'api_endpoints.dart';

ConnectionProvider createConnectionProvider() {
  final connectivity = Connectivity();
  bool hasNetwork(List<ConnectivityResult> results) =>
      results.any((result) => result != ConnectivityResult.none);
  return ConnectionProvider(
    checkNetwork: () async =>
        hasNetwork(await connectivity.checkConnectivity()),
    networkChanges: connectivity.onConnectivityChanged.map(hasNetwork),
    probe: probeApiConnection,
  );
}

Future<void> probeApiConnection({Dio? client}) async {
  final probe = client ?? createApiClient();
  try {
    final response = await probe.get<dynamic>(
      ApiEndpoints.states,
      options: Options(
        sendTimeout: const Duration(seconds: 8),
        receiveTimeout: const Duration(seconds: 8),
        followRedirects: false,
        validateStatus: (status) => status != null,
      ),
    );
    final status = response.statusCode!;
    if (status >= 300 && status < 400 ||
        status < 300 && response.data is! Map ||
        status < 300 && (response.data as Map)['data'] is! List) {
      throw const FormatException('The SETU API is not reachable.');
    }
  } finally {
    if (client == null) probe.close(force: true);
  }
}
