import 'package:dio/dio.dart';

class AppException implements Exception {
  final String message;
  final int? statusCode;
  final String? code;

  const AppException({required this.message, this.statusCode, this.code});

  @override
  String toString() => message;
}

class NetworkException extends AppException {
  const NetworkException({super.message = 'No internet connection'});
}

class ServerException extends AppException {
  const ServerException({required super.message, super.statusCode, super.code});
}

class UnauthorizedException extends AppException {
  const UnauthorizedException({super.message = 'Session expired. Please login again.'});
}

class ValidationException extends AppException {
  final Map<String, String>? errors;

  const ValidationException({required super.message, this.errors});
}

class TimeoutException extends AppException {
  const TimeoutException({super.message = 'Request timed out. Please try again.'});
}

/// Parse a [DioException] into an [AppException].
AppException mapDioException(DioException e) {
  switch (e.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
      return const TimeoutException();
    case DioExceptionType.connectionError:
      return const NetworkException();
    case DioExceptionType.badResponse:
      final statusCode = e.response?.statusCode;
      final body = e.response?.data;
      final message = body is Map ? (body['message'] ?? 'Unknown error') : 'Unknown error';
      final code = body is Map ? body['code'] : null;

      if (statusCode == 401) {
        return UnauthorizedException(message: message);
      }
      if (statusCode == 422) {
        return ValidationException(message: message);
      }
      return ServerException(message: message, statusCode: statusCode, code: code);
    default:
      return AppException(message: e.message ?? 'Something went wrong');
  }
}
