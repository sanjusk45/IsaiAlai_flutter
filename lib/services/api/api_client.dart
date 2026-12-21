import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart' show MediaType;
import 'package:shared_preferences/shared_preferences.dart';

import '../../config/app_config.dart';

/// Error from the API, with the server's message (``detail``).
class ApiException implements Exception {
  final int statusCode;
  final String message;
  ApiException(this.statusCode, this.message);
  @override
  String toString() => message;
}

/// A file to upload in a multipart request.
class UploadFile {
  final String field;
  final String filename;
  final Uint8List bytes;
  final String contentType;
  UploadFile(this.field, this.filename, this.bytes, this.contentType);
}

/// HTTP client for the SoundWave API: JSON helpers, saved access + refresh
/// tokens, and one automatic refresh-and-retry when the access token expires.
class ApiClient {
  ApiClient({String? baseUrl, http.Client? client})
      : baseUrl = baseUrl ?? AppConfig.apiBaseUrl,
        _http = client ?? http.Client();

  static final ApiClient instance = ApiClient();

  final String baseUrl;
  final http.Client _http;

  static const _accessKey = 'api_access_token';
  static const _refreshKey = 'api_refresh_token';

  String? _access;
  String? _refresh;
  bool _loaded = false;
  Future<bool>? _refreshing;

  /// Called when the session can't be refreshed (logged out elsewhere, banned...).
  VoidCallback? onSessionExpired;

  bool get hasSession => _refresh != null;

  Future<void> _loadTokens() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      _access = prefs.getString(_accessKey);
      _refresh = prefs.getString(_refreshKey);
    } catch (_) {}
  }

  Future<bool> hasSavedSession() async {
    await _loadTokens();
    return _refresh != null;
  }

  Future<void> saveTokens(String access, String refresh) async {
    _access = access;
    _refresh = refresh;
    _loaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_accessKey, access);
      await prefs.setString(_refreshKey, refresh);
    } catch (_) {}
  }

  Future<void> clearTokens() async {
    _access = null;
    _refresh = null;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_accessKey);
      await prefs.remove(_refreshKey);
    } catch (_) {}
  }

  String? get refreshToken => _refresh;

  Uri uri(String path, [Map<String, dynamic>? query]) {
    final q = <String, String>{};
    query?.forEach((k, v) {
      if (v != null && v.toString().isNotEmpty) q[k] = v.toString();
    });
    return Uri.parse('$baseUrl$path').replace(queryParameters: q.isEmpty ? null : q);
  }

  Map<String, String> _headers({bool json = true}) => {
        if (json) 'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (_access != null) 'Authorization': 'Bearer $_access',
      };

  /// Swap the refresh token for a new pair. Concurrent callers share one call.
  Future<bool> _refreshTokens() {
    return _refreshing ??= () async {
      try {
        if (_refresh == null) return false;
        final res = await _http.post(uri('/api/auth/refresh'),
            headers: {'Content-Type': 'application/json'}, body: jsonEncode({'refresh_token': _refresh}));
        if (res.statusCode != 200) {
          await clearTokens();
          onSessionExpired?.call();
          return false;
        }
        final body = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
        await saveTokens(body['access_token'] as String, body['refresh_token'] as String);
        return true;
      } catch (e) {
        debugPrint('Token refresh failed: $e');
        return false;
      } finally {
        _refreshing = null;
      }
    }();
  }

  Future<http.Response> _send(Future<http.Response> Function() request, {bool auth = true}) async {
    await _loadTokens();
    http.Response res;
    try {
      res = await request();
    } catch (e) {
      throw ApiException(0, 'Cannot reach the server. Check your connection.');
    }
    if (res.statusCode == 401 && auth && _refresh != null && await _refreshTokens()) {
      res = await request();
    }
    if (res.statusCode >= 400) throw ApiException(res.statusCode, _detail(res));
    return res;
  }

  String _detail(http.Response res) {
    try {
      final body = jsonDecode(utf8.decode(res.bodyBytes));
      final d = body is Map ? body['detail'] : null;
      if (d is String) return d;
      if (d is List && d.isNotEmpty) {
        final first = d.first;
        if (first is Map && first['msg'] != null) return first['msg'].toString();
      }
    } catch (_) {}
    return 'Request failed (${res.statusCode})';
  }

  dynamic _decode(http.Response res) =>
      res.bodyBytes.isEmpty ? null : jsonDecode(utf8.decode(res.bodyBytes));

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) async =>
      _decode(await _send(() => _http.get(uri(path, query), headers: _headers())));

  Future<dynamic> post(String path, {Object? body, Map<String, dynamic>? query}) async => _decode(await _send(
      () => _http.post(uri(path, query), headers: _headers(), body: body == null ? null : jsonEncode(body))));

  Future<dynamic> put(String path, {Object? body}) async =>
      _decode(await _send(() => _http.put(uri(path), headers: _headers(), body: jsonEncode(body ?? {}))));

  Future<dynamic> patch(String path, {Object? body}) async =>
      _decode(await _send(() => _http.patch(uri(path), headers: _headers(), body: body == null ? null : jsonEncode(body))));

  Future<dynamic> delete(String path, {Map<String, dynamic>? query}) async =>
      _decode(await _send(() => _http.delete(uri(path, query), headers: _headers())));

  /// OAuth2 password form (login endpoints).
  Future<dynamic> postForm(String path, Map<String, String> fields) async => _decode(await _send(
        () => _http.post(uri(path),
            headers: {'Content-Type': 'application/x-www-form-urlencoded', 'Accept': 'application/json'}, body: fields),
        auth: false,
      ));

  Future<dynamic> multipart(String method, String path, Map<String, String> fields, List<UploadFile> files) async {
    Future<http.Response> build() async {
      final req = http.MultipartRequest(method, uri(path))
        ..headers.addAll(_headers(json: false))
        ..fields.addAll(fields);
      for (final f in files) {
        req.files.add(http.MultipartFile.fromBytes(f.field, f.bytes,
            filename: f.filename, contentType: _mediaType(f.contentType)));
      }
      return http.Response.fromStream(await _http.send(req));
    }

    return _decode(await _send(build));
  }

  static MediaType? _mediaType(String contentType) {
    final parts = contentType.split('/');
    return parts.length == 2 ? MediaType(parts[0], parts[1]) : null;
  }

  /// GET whose body is read piece by piece (big files such as the admin MP3
  /// downloads). Signed in, with one refresh-and-retry like the other calls.
  /// The caller must read or cancel the stream.
  Future<http.StreamedResponse> getStream(String path, {Map<String, dynamic>? query}) async {
    await _loadTokens();
    Future<http.StreamedResponse> open() {
      final req = http.Request('GET', uri(path, query))..headers.addAll(_headers(json: false));
      return _http.send(req);
    }

    http.StreamedResponse res;
    try {
      res = await open();
      if (res.statusCode == 401 && _refresh != null) {
        await res.stream.drain<void>();
        if (await _refreshTokens()) res = await open();
      }
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(0, 'Cannot reach the server. Check your connection.');
    }
    if (res.statusCode >= 400) {
      throw ApiException(res.statusCode, _detail(await http.Response.fromStream(res)));
    }
    return res;
  }

  /// Raw GET for reading picked files (blob: URLs on web).
  Future<Uint8List> fetchBytes(String url) async {
    final res = await _http.get(Uri.parse(url));
    if (res.statusCode >= 400) throw ApiException(res.statusCode, 'Could not read the file');
    return res.bodyBytes;
  }
}
