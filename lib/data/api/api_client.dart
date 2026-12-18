import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:rolodex/data/api/api_failure.dart';

class ApiClient {
  ApiClient({
    http.Client? client,
    String baseUrl = const String.fromEnvironment(
      'API_BASE_URL',
      defaultValue: 'https://dummyjson.com',
    ),
    this.timeout = const Duration(seconds: 10),
  }) : _client = client ?? http.Client(),
       baseUrl = baseUrl.endsWith('/')
           ? baseUrl.substring(0, baseUrl.length - 1)
           : baseUrl;

  final http.Client _client;
  final String baseUrl;
  final Duration timeout;

  static const _acceptHeaders = {'Accept': 'application/json'};

  static const _jsonHeaders = {
    'Accept': 'application/json',
    'Content-Type': 'application/json; charset=utf-8',
  };

  Future<Object?> get(
    String path, {
    Map<String, String>? query,
    Map<String, String>? headers,
  }) => _send(
    () => _client.get(
      _uri(path, query),
      headers: {..._acceptHeaders, ...?headers},
    ),
  );

  Future<Object?> post(
    String path, {
    Object? body,
    Map<String, String>? headers,
  }) => _send(
    () => _client.post(
      _uri(path, null),
      headers: {..._jsonHeaders, ...?headers},
      body: body == null ? null : jsonEncode(body),
    ),
  );

  Uri _uri(String path, Map<String, String>? query) {
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('$baseUrl$normalizedPath');
    return query == null ? uri : uri.replace(queryParameters: query);
  }

  Future<Object?> _send(Future<http.Response> Function() request) async {
    final http.Response response;
    try {
      response = await request().timeout(timeout);
    } on TimeoutException {
      throw const TimeoutFailure();
    } on http.ClientException {
      throw const NetworkFailure();
    }

    final status = response.statusCode;
    if (status >= 500) throw ServerFailure(status);
    if (status >= 400) {
      throw RequestFailure(status, _serverMessage(response));
    }

    if (response.bodyBytes.isEmpty) return null;

    try {
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException catch (error) {
      throw ParseFailure('Некорректный JSON: ${error.message}');
    }
  }

  String _serverMessage(http.Response response) {
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is Map<String, dynamic>) {
        final message = decoded['message'] ?? decoded['error'];
        if (message is String && message.isNotEmpty) return message;
      }
    } on FormatException {
      // тело не JSON — ниже вернём общий текст
    }
    return 'Запрос отклонён сервером';
  }

  void close() => _client.close();
}
