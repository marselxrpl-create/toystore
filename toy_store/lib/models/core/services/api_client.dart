import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:http/http.dart' as http;

/// Alamat Laravel bila aplikasi berjalan di komputer yang sama (web/desktop/iOS simulator).
const String kLocalApiBaseUrl = 'http://127.0.0.1:8000/api';

/// 10.0.2.2 adalah alias komputer host dari dalam Android Emulator.
const String kEmulatorApiBaseUrl = 'http://10.0.2.2:8000/api';

/// Alamat tetap yang dibakar saat build (mis. untuk APK HP fisik):
/// flutter build apk --dart-define=API_BASE_URL=http://192.168.50.24:8000/api
const String kApiBaseUrlOverride = String.fromEnvironment('API_BASE_URL');

/// Default mengikuti tempat aplikasi dijalankan. HP fisik memakai IP LAN komputer.
String get kDefaultApiBaseUrl {
  if (kApiBaseUrlOverride.isNotEmpty) return kApiBaseUrlOverride;
  return !kIsWeb && defaultTargetPlatform == TargetPlatform.android
      ? kEmulatorApiBaseUrl
      : kLocalApiBaseUrl;
}

/// Alias emulator hanya berlaku di Android; di platform lain alamat itu tidak ada tujuannya.
bool get isEmulatorAliasUsable => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

class ApiException implements Exception {
  ApiException(this.message, {this.statusCode, this.errors});

  final String message;
  final int? statusCode;
  final Map<String, List<String>>? errors;

  bool get isUnauthorized => statusCode == 401;

  String get detail {
    final first = errors?.entries.firstOrNull;
    if (first != null && first.value.isNotEmpty) return first.value.first;
    return message;
  }

  @override
  String toString() => detail;
}

class ApiClient {
  ApiClient({String? baseUrl}) : baseUrl = baseUrl ?? kDefaultApiBaseUrl;

  String baseUrl;
  String? token;

  final http.Client _http = http.Client();
  static const Duration _timeout = Duration(seconds: 25);

  Map<String, String> get _headers => {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  Uri _uri(String path, Map<String, dynamic>? query) {
    final normalized = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('$baseUrl$normalized');
    if (query == null || query.isEmpty) return uri;

    final params = <String, String>{};
    query.forEach((key, value) {
      if (value == null) return;
      if (value is bool) {
        params[key] = value ? '1' : '0';
      } else {
        params[key] = '$value';
      }
    });

    return uri.replace(queryParameters: {...uri.queryParameters, ...params});
  }

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) =>
      _send('GET', path, query: query);

  Future<dynamic> post(String path, {Object? body, Map<String, dynamic>? query}) =>
      _send('POST', path, body: body, query: query);

  Future<dynamic> put(String path, {Object? body}) => _send('PUT', path, body: body);

  Future<dynamic> delete(String path) => _send('DELETE', path);

  Future<dynamic> _send(
    String method,
    String path, {
    Object? body,
    Map<String, dynamic>? query,
  }) async {
    final uri = _uri(path, query);

    try {
      late http.Response response;

      switch (method) {
        case 'POST':
          response = await _http.post(uri, headers: _headers, body: jsonEncode(body ?? {})).timeout(_timeout);
        case 'PUT':
          response = await _http.put(uri, headers: _headers, body: jsonEncode(body ?? {})).timeout(_timeout);
        case 'DELETE':
          response = await _http.delete(uri, headers: _headers).timeout(_timeout);
        default:
          response = await _http.get(uri, headers: _headers).timeout(_timeout);
      }

      return _decode(response);
    } on TimeoutException {
      throw ApiException('Server terlalu lama merespons. Periksa koneksi dan pastikan Laravel berjalan.');
    } on SocketException {
      throw ApiException('Tidak dapat terhubung ke $baseUrl. Periksa server Laravel dan alamat API.');
    } on http.ClientException {
      throw ApiException('Koneksi ke server gagal. Periksa alamat API dan jaringan perangkat.');
    }
  }

  /// Unggah produk beserta gambar (multipart/form-data).
  Future<dynamic> postMultipart(
    String path, {
    required Map<String, String> fields,
    String? filePath,
    String fileField = 'image',
  }) async {
    final request = http.MultipartRequest('POST', _uri(path, null))
      ..headers.addAll({
        'Accept': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      })
      ..fields.addAll(fields);

    if (filePath != null && filePath.isNotEmpty) {
      request.files.add(await http.MultipartFile.fromPath(fileField, filePath));
    }

    try {
      final streamed = await request.send().timeout(_timeout);
      final response = await http.Response.fromStream(streamed);
      return _decode(response);
    } on TimeoutException {
      throw ApiException('Server terlalu lama merespons saat mengunggah gambar.');
    } on SocketException {
      throw ApiException('Tidak dapat terhubung ke $baseUrl.');
    }
  }

  dynamic _decode(http.Response response) {
    final raw = response.bodyBytes.isEmpty ? '' : utf8.decode(response.bodyBytes);
    dynamic decoded;

    if (raw.isNotEmpty) {
      try {
        decoded = jsonDecode(raw);
      } catch (_) {
        decoded = null;
      }
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    }

    final message = decoded is Map && decoded['message'] is String
        ? decoded['message'] as String
        : 'Permintaan gagal (${response.statusCode}).';

    Map<String, List<String>>? errors;
    if (decoded is Map && decoded['errors'] is Map) {
      errors = (decoded['errors'] as Map).map(
        (key, value) => MapEntry(
          '$key',
          value is List ? value.map((e) => '$e').toList() : <String>['$value'],
        ),
      );
    }

    throw ApiException(message, statusCode: response.statusCode, errors: errors);
  }
}
