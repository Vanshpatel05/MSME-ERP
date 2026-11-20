class ApiException implements Exception {
  final int? statusCode;
  final String message;
  final dynamic details;

  ApiException({
    this.statusCode,
    required this.message,
    this.details,
  });

  bool get isUnauthorized => statusCode == 401;
  bool get isNotFound => statusCode == 404;
  bool get isForbidden => statusCode == 403;
  bool get isBadRequest => statusCode == 400;

  @override
  String toString() => message;
}
