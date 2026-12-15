import 'package:dio/dio.dart';

import '../providers/connection_provider.dart';

class ConnectionInterceptor extends Interceptor {
  ConnectionInterceptor(this.connection, this.client);

  final ConnectionProvider connection;
  final Dio client;
  static const _retried = 'setu_connection_retried';

  Future<bool> _wait(RequestOptions request) => Future.any([
    connection.whenConnected,
    if (request.cancelToken case final token?)
      token.whenCancel.then<bool>((error) => throw error),
  ]);

  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (!connection.isBlocked) {
      handler.next(options);
      return;
    }
    if (options.method == 'GET') {
      try {
        if (await _wait(options)) {
          handler.next(options);
          return;
        }
      } on DioException catch (error) {
        handler.reject(error);
        return;
      }
    }
    handler.reject(
      DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
        message: 'Connection unavailable.',
      ),
    );
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    connection.reportReachable();
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    if (err.response != null) {
      connection.reportReachable();
      handler.next(err);
      return;
    }
    if (!{
      DioExceptionType.connectionError,
      DioExceptionType.connectionTimeout,
      DioExceptionType.sendTimeout,
      DioExceptionType.receiveTimeout,
    }.contains(err.type)) {
      handler.next(err);
      return;
    }
    connection.reportFailure();
    final request = err.requestOptions;
    if (request.method == 'GET' && request.extra[_retried] != true) {
      try {
        if (await _wait(request)) {
          final response = await client.fetch(
            request.copyWith(extra: {...request.extra, _retried: true}),
          );
          handler.resolve(response);
          return;
        }
      } on DioException catch (retryError) {
        handler.next(retryError);
        return;
      }
    }
    handler.next(err);
  }
}
