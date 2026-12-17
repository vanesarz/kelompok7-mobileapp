import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'package:campus_report/data/models/demo_user.dart';
import 'package:campus_report/data/models/report.dart';

String newRequestId() {
  final random = Random.secure();
  return base64Url.encode(List.generate(18, (_) => random.nextInt(256)));
}

class CampusException implements Exception {
  const CampusException(this.message, {this.statusCode});
  final String message;
  final int? statusCode;
}

typedef Session = ({String token, DemoUser user});
typedef Json = Map<String, dynamic>;

class CampusApi {
  CampusApi(this._client);

  final http.Client _client;
  static const _configured = String.fromEnvironment('API_URL');
  static const _localHosts = {'127.0.0.1', 'localhost', '::1', '10.0.2.2'};

  static String get _base {
    if (_configured.isNotEmpty) {
      return _configured.replaceFirst(RegExp(r'/+$'), '');
    }
    if (kIsWeb && (kReleaseMode || !_localHosts.contains(Uri.base.host))) {
      return '${Uri.base.origin}/api';
    }
    final android = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    return 'http://${android ? '10.0.2.2' : '127.0.0.1'}:8787/api';
  }

  static bool get showDemoAccounts =>
      _configured.isEmpty &&
      _localHosts.contains(Uri.tryParse(_base)?.host) &&
      (kIsWeb || !kReleaseMode);

  Future<Session> login(String email, String password) => _request(
    'POST',
    '/login',
    body: {'email': email.trim(), 'password': password},
    read: (data) => (
      token: data['token'] as String,
      user: DemoUser.fromJson(data['user'] as Json),
    ),
  );

  Future<void> logout(String token) =>
      _request('POST', '/logout', token: token, read: (_) {});

  Future<List<Report>> reports(String token) => _request(
    'GET',
    '/reports',
    token: token,
    read: (data) => [
      for (final item in data['reports'] as List) Report.fromJson(item as Json),
    ],
  );

  Future<Report> save(
    String token,
    Json fields, {
    String? id,
    required String requestId,
  }) => _request(
    id == null ? 'POST' : 'PUT',
    id == null ? '/reports' : '/reports/${Uri.encodeComponent(id)}',
    token: token,
    requestId: id == null ? requestId : null,
    body: fields,
    read: (data) => Report.fromJson(data['report'] as Json),
  );

  Future<Report> advance(String token, String id, int version) => _request(
    'POST',
    '/reports/${Uri.encodeComponent(id)}/advance',
    token: token,
    body: {'version': version},
    read: (data) => Report.fromJson(data['report'] as Json),
  );

  Future<void> delete(String token, String id, int version) => _request(
    'DELETE',
    '/reports/${Uri.encodeComponent(id)}',
    token: token,
    body: {'version': version},
    read: (_) {},
  );

  Future<T> _request<T>(
    String method,
    String path, {
    required T Function(Json) read,
    String? token,
    String? requestId,
    Json? body,
  }) async {
    final uri = Uri.tryParse('$_base$path');
    final localHttp =
        uri != null &&
        uri.scheme == 'http' &&
        _localHosts.contains(uri.host) &&
        (!kReleaseMode || kIsWeb);
    if (uri == null ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        (uri.scheme != 'https' && !localHttp)) {
      throw const CampusException(
        'Alamat API perlu menggunakan HTTPS. Periksa API_URL.',
      );
    }
    final request = http.Request(method, uri)..followRedirects = false;
    request.headers.addAll({
      'Accept': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
      'Idempotency-Key': ?requestId,
    });
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.bodyBytes = utf8.encode(jsonEncode(body));
    }
    try {
      final response = await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 12));
      if (response.statusCode == 204) return read({});
      final data = jsonDecode(utf8.decode(response.bodyBytes)) as Json;
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw CampusException(
          data['error'] as String? ?? 'Permintaan gagal. Coba lagi.',
          statusCode: response.statusCode,
        );
      }
      return read(data);
    } on CampusException {
      rethrow;
    } on TimeoutException {
      throw const CampusException('Server belum merespons. Coba lagi.');
    } on http.ClientException {
      throw CampusException(
        showDemoAccounts
            ? 'Server lokal belum terhubung. Jalankan node server/index.mjs lalu coba lagi.'
            : 'Tidak dapat terhubung ke server. Periksa koneksi dan coba lagi.',
      );
    } on Object {
      throw const CampusException(
        'Respons server tidak dapat dibaca. Coba lagi.',
      );
    }
  }
}
