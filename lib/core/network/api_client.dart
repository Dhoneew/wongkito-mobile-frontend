import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../storage/token_storage.dart';
import 'api_exception.dart';
import 'json_parser.dart';

/// HTTP client untuk **Customer API** (`/api/customer/*`, `/api/auth/customer/*`).
///
/// Autentikasi hanya memakai `Authorization: Bearer <token>` dari
/// [TokenStorage]. Client ini tidak pernah mengirim/menyimpan cookie
/// (session staff `wk_session` tidak digunakan di aplikasi mobile).
class ApiClient {
  final ApiConfig config;
  final TokenStorage tokenStorage;
  final http.Client _http;

  ApiClient({
    required this.config,
    required this.tokenStorage,
    http.Client? httpClient,
  }) : _http = httpClient ?? http.Client();

  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? query,
    bool authenticated = true,
    Map<String, String>? headers,
  }) =>
      _send('GET', path,
          query: query, authenticated: authenticated, headers: headers);

  Future<dynamic> post(
    String path, {
    Object? body,
    Map<String, dynamic>? query,
    bool authenticated = true,
    Map<String, String>? headers,
    Duration? timeout,
  }) =>
      _send('POST', path,
          body: body,
          query: query,
          authenticated: authenticated,
          headers: headers,
          timeout: timeout);

  Future<dynamic> put(
    String path, {
    Object? body,
    bool authenticated = true,
    Map<String, String>? headers,
  }) =>
      _send('PUT', path,
          body: body, authenticated: authenticated, headers: headers);

  Future<dynamic> patch(
    String path, {
    Object? body,
    bool authenticated = true,
    Map<String, String>? headers,
  }) =>
      _send('PATCH', path,
          body: body, authenticated: authenticated, headers: headers);

  Future<dynamic> delete(
    String path, {
    Object? body,
    bool authenticated = true,
    Map<String, String>? headers,
  }) =>
      _send('DELETE', path,
          body: body, authenticated: authenticated, headers: headers);

  /// Helper: respons wajib berupa JSON object.
  Future<Map<String, dynamic>> getMap(
    String path, {
    Map<String, dynamic>? query,
    bool authenticated = true,
    Map<String, String>? headers,
  }) async =>
      JsonParser.asMap(await get(
        path,
        query: query,
        authenticated: authenticated,
        headers: headers,
      ));

  /// Helper: respons wajib berupa JSON array.
  Future<List<dynamic>> getList(
    String path, {
    Map<String, dynamic>? query,
    bool authenticated = true,
  }) async =>
      JsonParser.asList(
          await get(path, query: query, authenticated: authenticated));

  void close() => _http.close();

  Future<dynamic> _send(
    String method,
    String path, {
    Object? body,
    Map<String, dynamic>? query,
    required bool authenticated,
    Map<String, String>? headers,
    Duration? timeout,
  }) async {
    final effectiveTimeout = timeout ?? config.requestTimeout;
    final uri = config.resolve(path, query);
    final request = http.Request(method, uri);

    request.headers['Accept'] = 'application/json';
    if (headers != null) {
      headers.forEach((key, value) {
        final lower = key.toLowerCase();
        // Cegah pencampuran dengan session cookie staff atau override auth.
        if (lower == 'cookie' || lower == 'authorization') return;
        request.headers[key] = value;
      });
    }

    if (authenticated) {
      final token = await tokenStorage.readAccessToken();
      if (token != null) {
        request.headers['Authorization'] = 'Bearer $token';
      }
    }

    if (body != null) {
      request.headers['Content-Type'] = 'application/json; charset=utf-8';
      request.body = body is String ? body : jsonEncode(body);
    }

    final http.Response response;
    try {
      final streamed = await _http.send(request).timeout(effectiveTimeout);
      response = await http.Response.fromStream(streamed)
          .timeout(effectiveTimeout);
    } on TimeoutException {
      throw ApiException.timeout();
    } on http.ClientException {
      // IOClient membungkus SocketException/HttpException menjadi
      // ClientException, sehingga aman juga untuk build web.
      throw ApiException.network();
    }

    return _handleResponse(response);
  }

  dynamic _handleResponse(http.Response response) {
    final status = response.statusCode;
    final body = utf8.decode(response.bodyBytes, allowMalformed: true);

    if (status >= 200 && status < 300) {
      if (status == 204) return null;
      return JsonParser.decode(body);
    }

    throw ApiException(
      type: ApiErrorType.http,
      statusCode: status,
      message: JsonParser.extractErrorMessage(body) ??
          ApiException.defaultMessageForStatus(status),
      retryAfterSeconds: _parseRetryAfter(response.headers['retry-after']),
    );
  }

  static int? _parseRetryAfter(String? value) {
    if (value == null) return null;
    final seconds = int.tryParse(value.trim());
    if (seconds == null || seconds < 0) return null;
    return seconds;
  }
}
