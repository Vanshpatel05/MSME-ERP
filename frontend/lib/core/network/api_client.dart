import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/api_endpoints.dart';
import '../storage/local_storage.dart';
import 'api_exception.dart';

class ApiClient {
  final LocalStorage? _storage;
  final http.Client _httpClient;
  void Function()? onUnauthorized;

  ApiClient({LocalStorage? storage, http.Client? httpClient})
      : _storage = storage,
        _httpClient = httpClient ?? http.Client();

  Future<Map<String, String>> _buildHeaders([Map<String, String>? extraHeaders]) async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };

    String? token;
    final storage = _storage;
    if (storage != null) {
      token = storage.getToken();
    } else {
      final prefs = await SharedPreferences.getInstance();
      token = prefs.getString('auth_token');
    }

    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }

    if (extraHeaders != null) {
      headers.addAll(extraHeaders);
    }
    return headers;
  }

  Uri _buildUri(String path, [Map<String, dynamic>? queryParams]) {
    final base = ApiEndpoints.baseUrl;
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    final fullUrl = '$base$normalizedPath';

    if (queryParams == null || queryParams.isEmpty) {
      return Uri.parse(fullUrl);
    }

    final sanitizedParams = <String, String>{};
    queryParams.forEach((key, value) {
      if (value != null && value.toString().isNotEmpty) {
        sanitizedParams[key] = value.toString();
      }
    });

    return Uri.parse(fullUrl).replace(queryParameters: sanitizedParams);
  }

  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? queryParams,
    Map<String, String>? headers,
  }) async {
    final uri = _buildUri(path, queryParams);
    return _sendRequest(() async => _httpClient.get(uri, headers: await _buildHeaders(headers)));
  }

  Future<dynamic> post(
    String path, {
    dynamic body,
    Map<String, dynamic>? queryParams,
    Map<String, String>? headers,
  }) async {
    final uri = _buildUri(path, queryParams);
    final encodedBody = body != null ? jsonEncode(body) : null;
    return _sendRequest(
      () async => _httpClient.post(uri, headers: await _buildHeaders(headers), body: encodedBody),
    );
  }

  Future<dynamic> put(
    String path, {
    dynamic body,
    Map<String, dynamic>? queryParams,
    Map<String, String>? headers,
  }) async {
    final uri = _buildUri(path, queryParams);
    final encodedBody = body != null ? jsonEncode(body) : null;
    return _sendRequest(
      () async => _httpClient.put(uri, headers: await _buildHeaders(headers), body: encodedBody),
    );
  }

  Future<dynamic> delete(
    String path, {
    Map<String, dynamic>? queryParams,
    Map<String, String>? headers,
  }) async {
    final uri = _buildUri(path, queryParams);
    return _sendRequest(
      () async => _httpClient.delete(uri, headers: await _buildHeaders(headers)),
    );
  }

  Future<dynamic> _sendRequest(Future<http.Response> Function() requestFn) async {
    try {
      final response = await requestFn().timeout(const Duration(seconds: 25));
      return _handleResponse(response);
    } on TimeoutException {
      throw ApiException(
        statusCode: 408,
        message: 'Request timed out. Please check your connection to the server.',
      );
    } on ApiException {
      rethrow;
    } catch (e) {
      if (kDebugMode) {
        print('API Client Network Error: $e');
      }
      throw ApiException(
        message: 'Cannot connect to backend server. Ensure backend is running at ${ApiEndpoints.baseUrl}',
      );
    }
  }

  dynamic _handleResponse(http.Response response) {
    dynamic decoded;
    if (response.body.isNotEmpty) {
      try {
        decoded = jsonDecode(response.body);
      } catch (_) {
        decoded = response.body;
      }
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    }

    String errorMessage = 'Request failed (${response.statusCode})';
    dynamic errorDetails;

    if (decoded is Map<String, dynamic>) {
      if (decoded['message'] != null) {
        errorMessage = decoded['message'].toString();
      } else if (decoded['error'] != null) {
        errorMessage = decoded['error'].toString();
      }
      errorDetails = decoded['details'] ?? decoded['error'];
    }

    if (response.statusCode == 401) {
      onUnauthorized?.call();
    }

    throw ApiException(
      statusCode: response.statusCode,
      message: errorMessage,
      details: errorDetails,
    );
  }
}
