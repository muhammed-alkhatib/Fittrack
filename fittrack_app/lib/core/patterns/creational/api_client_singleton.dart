import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';

class ApiException implements Exception {
  final String message;
  final bool isConnectionError;

  const ApiException(this.message, {this.isConnectionError = false});

  factory ApiException.from(Object error) {
    if (error is ApiException) return error;
    if (error is DioException) {
      if (error.type == DioExceptionType.connectionError ||
          error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.sendTimeout ||
          error.type == DioExceptionType.receiveTimeout) {
        return const ApiException(
          'Sunucuya bağlanılamadı. Çevrimdışı yerel mod kullanılıyor.',
          isConnectionError: true,
        );
      }
      final data = error.response?.data;
      if (data is Map && data['detail'] != null) {
        return ApiException(data['detail'].toString());
      }
      return ApiException(
        error.message ?? 'FitTrack sunucusuna bağlanılamadı.',
      );
    }
    return ApiException(error.toString().replaceFirst('Exception: ', ''));
  }

  @override
  String toString() => message;
}

class ApiClient {
  static final ApiClient _instance = ApiClient._internal();
  late final Dio dio;

  String get baseUrl => dio.options.baseUrl;

  factory ApiClient() {
    return _instance;
  }

  ApiClient._internal() {
    dio = Dio(
      BaseOptions(
        baseUrl: const String.fromEnvironment(
          'FITTRACK_API_BASE_URL',
          defaultValue: kIsWeb
              ? 'http://localhost:8000'
              : 'http://10.0.2.2:8000',
        ),
        connectTimeout: const Duration(seconds: 5),
        receiveTimeout: const Duration(seconds: 8),
        headers: {'Content-Type': 'application/json'},
      ),
    );
  }

  void updateBaseUrl(String endpoint) {
    final uri = Uri.tryParse(endpoint.trim());
    if (uri == null ||
        !uri.isAbsolute ||
        uri.host.isEmpty ||
        !const {'http', 'https'}.contains(uri.scheme) ||
        uri.hasQuery ||
        uri.hasFragment) {
      throw const FormatException(
        'Enter a valid HTTP or HTTPS API endpoint without query or fragment.',
      );
    }

    final normalizedPath = uri.path.replaceFirst(RegExp(r'/+$'), '');
    dio.options.baseUrl = uri.replace(path: normalizedPath).toString();
  }

  Future<void> checkConnection() async {
    await dio.get<void>('/openapi.json');
  }
}
