import 'package:dio/dio.dart';

class BackendClient {
  BackendClient(String origin)
    : dio = Dio(
        BaseOptions(
          baseUrl: origin,
          connectTimeout: const Duration(seconds: 5),
          receiveTimeout: const Duration(seconds: 5),
        ),
      );
  final Dio dio;
  Future<String> check() async {
    try {
      final health = await dio.get<Map<String, dynamic>>('/api/v1/health');
      if (health.data?['status'] != 'ok' ||
          health.data?['api_version'] != 'v1') {
        throw StateError('Unexpected API response.');
      }
      final ready = await dio.get<Map<String, dynamic>>('/api/v1/ready');
      if (ready.data?['status'] != 'ready') {
        throw StateError('Unexpected readiness response.');
      }
      return 'API connected · database reachable';
    } on DioException catch (error) {
      if (error.response?.statusCode == 503) {
        return 'API connected · database unavailable';
      }
      throw StateError(
        'Connection failed. Check the address, server, CORS and network permissions.',
      );
    } finally {
      dio.close();
    }
  }
}
