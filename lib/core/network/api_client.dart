import 'package:dio/dio.dart';
import 'package:serveeasy_ios/core/config/app_config.dart';
import 'package:serveeasy_ios/core/logging/app_logger.dart';

class ApiClient {
  ApiClient({required this.nativeTokenReader}) {
    dio = Dio(BaseOptions(
      baseUrl: AppConfig.baseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 20),
    ));
    dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await nativeTokenReader();
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
      onError: (error, handler) {
        if (error.response?.statusCode == 401) {
          const AppLogger('ApiClient').d('Unauthorized response');
        }
        handler.next(error);
      },
    ));
  }

  final Future<String?> Function() nativeTokenReader;
  late final Dio dio;
}
