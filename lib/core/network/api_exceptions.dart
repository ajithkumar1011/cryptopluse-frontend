class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final String code;
  final String? dataSource;

  const ApiException({
    required this.message,
    this.statusCode,
    this.code = 'API_ERROR',
    this.dataSource,
  });

  @override
  String toString() => message;
}

class NetworkException extends ApiException {
  const NetworkException([
    String message = 'Unable to connect to the CryptoPulse server. Check your connection and ensure the backend is running.',
  ]) : super(message: message, code: 'NETWORK_ERROR');
}

class RateLimitException extends ApiException {
  const RateLimitException([
    String message = 'Market API rate limit exceeded. Please wait a moment and try again.',
    String? dataSource,
  ]) : super(
          message: message,
          statusCode: 429,
          code: 'RATE_LIMIT_EXCEEDED',
          dataSource: dataSource,
        );
}

class NotFoundException extends ApiException {
  const NotFoundException([
    String message = 'The requested cryptocurrency was not found.',
    String? dataSource,
  ]) : super(
          message: message,
          statusCode: 404,
          code: 'RESOURCE_NOT_FOUND',
          dataSource: dataSource,
        );
}

class ValidationException extends ApiException {
  const ValidationException([
    String message = 'Invalid request parameters.',
  ]) : super(
          message: message,
          statusCode: 400,
          code: 'VALIDATION_ERROR',
        );
}

class ServerUnavailableException extends ApiException {
  const ServerUnavailableException([
    String message = 'Market data provider is temporarily unavailable.',
    String? dataSource,
  ]) : super(
          message: message,
          statusCode: 503,
          code: 'EXTERNAL_API_UNAVAILABLE',
          dataSource: dataSource,
        );
}

class RequestCancelledException extends ApiException {
  const RequestCancelledException()
      : super(message: 'Request was cancelled.', code: 'REQUEST_CANCELLED');
}
