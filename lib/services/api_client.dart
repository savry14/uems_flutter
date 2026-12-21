import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'api_config.dart';

/// Exception thrown when an HTTP request fails or returns an API error.
class ApiException implements Exception {
  const ApiException(
    this.message, {
    this.statusCode,
    this.errors = const {},
  });

  final String message;
  final int? statusCode;
  final Map<String, dynamic> errors;

  @override
  String toString() => message;
}

/// Lightweight REST client using `package:http` for the Laravel API.
class ApiClient {
  ApiClient({
    http.Client? httpClient,
    String? baseUrl,
    this.timeout = const Duration(seconds: 15),
    String? authToken,
  }) : _httpClient = httpClient ?? http.Client(),
       _baseUrl = _normalizeBaseUrl(baseUrl ?? ApiConfig.baseUrl),
       _instanceAuthToken = authToken;

  static String? _sharedAuthToken;

  static String? get sharedAuthToken => _sharedAuthToken;

  static void setAuthToken(String? token) {
    final trimmed = token?.trim();
    _sharedAuthToken = (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }

  final http.Client _httpClient;
  final String _baseUrl;
  final Duration timeout;
  final String? _instanceAuthToken;

  String? get _activeToken {
    final local = _instanceAuthToken?.trim();
    if (local != null && local.isNotEmpty) return local;
    return _sharedAuthToken;
  }

  static String _normalizeBaseUrl(String raw) {
    final trimmed = raw.trim();
    return trimmed.endsWith('/')
        ? trimmed.substring(0, trimmed.length - 1)
        : trimmed;
  }

  Uri _buildUri(String path, [Map<String, String>? queryParameters]) {
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('$_baseUrl$normalizedPath');
    if (queryParameters == null || queryParameters.isEmpty) {
      return uri;
    }
    return uri.replace(queryParameters: queryParameters);
  }

  Map<String, String> get _headers {
    final headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    };
    final token = _activeToken;
    if (token != null) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? queryParameters,
  }) {
    return _send(
      () => _httpClient.get(
        _buildUri(path, queryParameters),
        headers: _headers,
      ),
    );
  }

  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
  }) {
    return _send(
      () => _httpClient.post(
        _buildUri(path),
        headers: _headers,
        body: jsonEncode(body ?? const <String, dynamic>{}),
      ),
    );
  }

  Future<Map<String, dynamic>> put(
    String path, {
    Map<String, dynamic>? body,
  }) {
    return _send(
      () => _httpClient.put(
        _buildUri(path),
        headers: _headers,
        body: jsonEncode(body ?? const <String, dynamic>{}),
      ),
    );
  }

  Future<Map<String, dynamic>> patch(
    String path, {
    Map<String, dynamic>? body,
  }) {
    return _send(
      () => _httpClient.patch(
        _buildUri(path),
        headers: _headers,
        body: jsonEncode(body ?? const <String, dynamic>{}),
      ),
    );
  }

  Future<Map<String, dynamic>> delete(String path) {
    return _send(
      () => _httpClient.delete(_buildUri(path), headers: _headers),
    );
  }

  Future<Map<String, dynamic>> postMultipart(
    String path, {
    required Map<String, String> fields,
    String? fileField,
    String? filePath,
    Uint8List? fileBytes,
    String? fileName,
  }) async {
    final request = http.MultipartRequest('POST', _buildUri(path));
    request.headers['Accept'] = 'application/json';
    final token = _activeToken;
    if (token != null) {
      request.headers['Authorization'] = 'Bearer $token';
    }
    request.fields.addAll(fields);
    if (fileField != null && fileBytes != null && fileBytes.isNotEmpty) {
      final resolvedFileName = (fileName != null && fileName.trim().isNotEmpty)
          ? fileName.trim()
          : 'upload.jpg';
      request.files.add(
        http.MultipartFile.fromBytes(
          fileField,
          fileBytes,
          filename: resolvedFileName,
        ),
      );
    } else if (fileField != null &&
        filePath != null &&
        filePath.trim().isNotEmpty) {
      request.files.add(
        await http.MultipartFile.fromPath(fileField, filePath.trim()),
      );
    }

    http.StreamedResponse streamed;
    try {
      streamed = await _httpClient.send(request).timeout(timeout);
    } on TimeoutException {
      throw const ApiException(
        'Connection timed out. Please check that the server is running and try again.',
      );
    } on http.ClientException {
      throw const ApiException(
        'Network request failed. Please verify the Laravel server is reachable.',
      );
    } catch (_) {
      throw const ApiException(
        'Unable to reach the NUM Events server. Check your network connection and server address.',
      );
    }

    final response = await http.Response.fromStream(streamed);
    return _decodeResponse(response);
  }

  Future<Map<String, dynamic>> _send(
    Future<http.Response> Function() request,
  ) async {
    http.Response response;
    try {
      response = await request().timeout(timeout);
    } on TimeoutException {
      throw const ApiException(
        'Connection timed out. Please check that the server is running and try again.',
      );
    } on http.ClientException {
      throw const ApiException(
        'Network request failed. Please verify the Laravel server is reachable.',
      );
    } catch (_) {
      throw const ApiException(
        'Unable to reach the NUM Events server. Check your network connection and server address.',
      );
    }

    return _decodeResponse(response);
  }

  Map<String, dynamic> _decodeResponse(http.Response response) {
    dynamic decoded;
    if (response.body.trim().isNotEmpty) {
      try {
        decoded = jsonDecode(response.body);
      } on FormatException {
        throw ApiException(
          'Received an invalid response from the server (HTTP ${response.statusCode}).',
          statusCode: response.statusCode,
        );
      }
    }

    if (decoded is! Map<String, dynamic>) {
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return <String, dynamic>{'success': true, 'data': decoded};
      }
      throw ApiException(
        'Unexpected server response (HTTP ${response.statusCode}).',
        statusCode: response.statusCode,
      );
    }

    final isSuccess =
        response.statusCode >= 200 &&
        response.statusCode < 300 &&
        decoded['success'] != false;

    if (!isSuccess) {
      final rawErrors = decoded['errors'];
      final errors = rawErrors is Map<String, dynamic>
          ? rawErrors
          : const <String, dynamic>{};
      final message = _extractErrorMessage(
        decoded['message']?.toString(),
        errors,
        response.statusCode,
      );
      throw ApiException(
        message,
        statusCode: response.statusCode,
        errors: errors,
      );
    }

    return decoded;
  }

  static String _extractErrorMessage(
    String? message,
    Map<String, dynamic> errors,
    int statusCode,
  ) {
    for (final value in errors.values) {
      if (value is List && value.isNotEmpty) {
        final first = value.first?.toString().trim() ?? '';
        if (first.isNotEmpty) return first;
      } else if (value is String && value.trim().isNotEmpty) {
        return value.trim();
      }
    }

    final trimmedMessage = message?.trim() ?? '';
    if (trimmedMessage.isNotEmpty) {
      return trimmedMessage;
    }
    return 'Request failed with status $statusCode.';
  }
}
