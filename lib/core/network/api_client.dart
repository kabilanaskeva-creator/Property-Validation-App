import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/api_constants.dart';

class ApiException implements Exception {
  final int statusCode;
  final String code;
  final String message;
  final List<dynamic> details;

  const ApiException({
    required this.statusCode,
    required this.code,
    required this.message,
    this.details = const [],
  });

  bool get isUnauthorized => statusCode == 401;
  bool get isForbidden => statusCode == 403;
  bool get isConflict => statusCode == 409;

  @override
  String toString() => message;
}

abstract class TokenStore {
  Future<String?> getAccessToken();
  Future<void> setAccessToken(String? token);
  Future<String?> getRefreshCookie();
  Future<void> setRefreshCookie(String? cookie);
  Future<String?> getUserJson();
  Future<void> setUserJson(String? json);
  Future<String?> getCustomBaseUrl();
  Future<void> setCustomBaseUrl(String? url);
  Future<void> clear();
}

class InMemoryTokenStore implements TokenStore {
  String? _accessToken;
  String? _refreshCookie;
  String? _userJson;
  String? _customBaseUrl;

  @override
  Future<String?> getAccessToken() async => _accessToken;

  @override
  Future<void> setAccessToken(String? token) async => _accessToken = token;

  @override
  Future<String?> getRefreshCookie() async => _refreshCookie;

  @override
  Future<void> setRefreshCookie(String? cookie) async => _refreshCookie = cookie;

  @override
  Future<String?> getUserJson() async => _userJson;

  @override
  Future<void> setUserJson(String? json) async => _userJson = json;

  @override
  Future<String?> getCustomBaseUrl() async => _customBaseUrl;

  @override
  Future<void> setCustomBaseUrl(String? url) async => _customBaseUrl = url;

  @override
  Future<void> clear() async {
    _accessToken = null;
    _refreshCookie = null;
    _userJson = null;
  }
}

class SharedPrefsTokenStore implements TokenStore {
  static const _accessKey = 'ya_access_token';
  static const _refreshKey = 'ya_refresh_cookie';
  static const _userKey = 'ya_user_json';
  static const _baseUrlKey = 'ya_server_base_url';

  final InMemoryTokenStore _fallback = InMemoryTokenStore();

  Future<SharedPreferences?> _prefs() async {
    try {
      return await SharedPreferences.getInstance();
    } catch (_) {
      return null;
    }
  }

  @override
  Future<String?> getAccessToken() async {
    final prefs = await _prefs();
    if (prefs == null) return _fallback.getAccessToken();
    return prefs.getString(_accessKey) ?? await _fallback.getAccessToken();
  }

  @override
  Future<void> setAccessToken(String? token) async {
    await _fallback.setAccessToken(token);
    final prefs = await _prefs();
    if (prefs == null) return;
    if (token == null || token.isEmpty) {
      await prefs.remove(_accessKey);
    } else {
      await prefs.setString(_accessKey, token);
    }
  }

  @override
  Future<String?> getRefreshCookie() async {
    final prefs = await _prefs();
    if (prefs == null) return _fallback.getRefreshCookie();
    return prefs.getString(_refreshKey) ?? await _fallback.getRefreshCookie();
  }

  @override
  Future<void> setRefreshCookie(String? cookie) async {
    await _fallback.setRefreshCookie(cookie);
    final prefs = await _prefs();
    if (prefs == null) return;
    if (cookie == null || cookie.isEmpty) {
      await prefs.remove(_refreshKey);
    } else {
      await prefs.setString(_refreshKey, cookie);
    }
  }

  @override
  Future<String?> getUserJson() async {
    final prefs = await _prefs();
    if (prefs == null) return _fallback.getUserJson();
    return prefs.getString(_userKey) ?? await _fallback.getUserJson();
  }

  @override
  Future<void> setUserJson(String? json) async {
    await _fallback.setUserJson(json);
    final prefs = await _prefs();
    if (prefs == null) return;
    if (json == null || json.isEmpty) {
      await prefs.remove(_userKey);
    } else {
      await prefs.setString(_userKey, json);
    }
  }

  @override
  Future<String?> getCustomBaseUrl() async {
    final prefs = await _prefs();
    if (prefs == null) return _fallback.getCustomBaseUrl();
    return prefs.getString(_baseUrlKey) ?? await _fallback.getCustomBaseUrl();
  }

  @override
  Future<void> setCustomBaseUrl(String? url) async {
    await _fallback.setCustomBaseUrl(url);
    final prefs = await _prefs();
    if (prefs == null) return;
    if (url == null || url.isEmpty) {
      await prefs.remove(_baseUrlKey);
    } else {
      await prefs.setString(_baseUrlKey, url);
    }
  }

  @override
  Future<void> clear() async {
    await _fallback.clear();
    final prefs = await _prefs();
    if (prefs == null) return;
    await prefs.remove(_accessKey);
    await prefs.remove(_refreshKey);
    await prefs.remove(_userKey);
  }
}

class ApiClient {
  static final ApiClient instance = ApiClient();

  final http.Client _http;
  final TokenStore tokenStore;
  final String? baseUrlOverride;
  String? _runtimeBaseUrl;

  Future<bool>? _refreshInFlight;

  ApiClient({
    http.Client? httpClient,
    TokenStore? tokenStore,
    this.baseUrlOverride,
  }) : _http = httpClient ?? http.Client(),
       tokenStore = tokenStore ?? SharedPrefsTokenStore();

  String get baseUrl =>
      (_runtimeBaseUrl ?? baseUrlOverride ?? ApiConstants.baseUrl).replaceFirst(
        RegExp(r'/+$'),
        '',
      );

  Future<void> loadSavedBaseUrl() async {
    final saved = await tokenStore.getCustomBaseUrl();
    if (saved != null && saved.trim().isNotEmpty) {
      _runtimeBaseUrl = ApiConstants.normalizeBaseUrl(saved);
    }
  }

  Future<void> setCustomBaseUrl(String? url) async {
    final raw = url?.trim().replaceFirst(RegExp(r'/+$'), '');
    if (raw == null || raw.isEmpty) {
      _runtimeBaseUrl = null;
      await tokenStore.setCustomBaseUrl(null);
    } else {
      final cleaned = ApiConstants.normalizeBaseUrl(raw);
      _runtimeBaseUrl = cleaned;
      await tokenStore.setCustomBaseUrl(cleaned);
    }
  }

  Future<bool> testHealth([String? candidateUrl]) async {
    final target = candidateUrl == null || candidateUrl.trim().isEmpty
        ? baseUrl
        : ApiConstants.normalizeBaseUrl(candidateUrl);
    try {
      final response = await _http
          .get(
            Uri.parse('$target${ApiConstants.healthEndpoint}'),
            headers: const {'Accept': 'application/json'},
          )
          .timeout(const Duration(seconds: 6));
      return response.statusCode >= 200 && response.statusCode < 300;
    } catch (_) {
      return false;
    }
  }

  String resolveUrl(String rawUrl) {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return '';
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    final uri = Uri.tryParse(baseUrl);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) return trimmed;
    final origin = uri.hasPort
        ? '${uri.scheme}://${uri.host}:${uri.port}'
        : '${uri.scheme}://${uri.host}';
    return trimmed.startsWith('/') ? '$origin$trimmed' : '$origin/$trimmed';
  }

  Uri _buildUri(String endpoint, [Map<String, String>? query]) {
    final path = endpoint.startsWith('/') ? endpoint : '/$endpoint';
    final uri = Uri.parse('$baseUrl$path');
    if (query == null || query.isEmpty) return uri;
    final clean = <String, String>{};
    query.forEach((k, v) {
      if (v.isNotEmpty) clean[k] = v;
    });
    return clean.isEmpty ? uri : uri.replace(queryParameters: clean);
  }

  Future<Map<String, String>> _buildHeaders({
    bool includeAuth = true,
    bool includeJsonContentType = true,
    bool includeRefreshCookie = false,
  }) async {
    final headers = <String, String>{'Accept': 'application/json'};
    if (includeJsonContentType) {
      headers['Content-Type'] = 'application/json';
    }
    if (includeAuth) {
      final token = await tokenStore.getAccessToken();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }
    if (includeRefreshCookie) {
      final cookie = await tokenStore.getRefreshCookie();
      if (cookie != null && cookie.isNotEmpty) {
        headers['Cookie'] = 'ya_refresh=$cookie';
      }
    }
    return headers;
  }

  Future<void> _captureRefreshCookie(http.BaseResponse response) async {
    final setCookie = response.headers['set-cookie'];
    if (setCookie == null || setCookie.isEmpty) return;
    final match = RegExp(r'ya_refresh=([^;,\s]+)').firstMatch(setCookie);
    if (match != null) {
      final value = match.group(1);
      if (value != null && value.isNotEmpty) {
        await tokenStore.setRefreshCookie(value);
      } else {
        await tokenStore.setRefreshCookie(null);
      }
    }
  }

  dynamic _parseResponse(http.Response response) {
    Map<String, dynamic>? decoded;
    final bodyText = response.bodyBytes.isNotEmpty
        ? utf8.decode(response.bodyBytes, allowMalformed: true)
        : '';
    if (bodyText.isNotEmpty) {
      try {
        final raw = jsonDecode(bodyText);
        if (raw is Map<String, dynamic>) {
          decoded = raw;
        }
      } catch (_) {}
    }

    final okStatus = response.statusCode >= 200 && response.statusCode < 300;
    if (okStatus && decoded != null && decoded['success'] != false) {
      return decoded['data'];
    }
    if (okStatus && decoded == null) {
      return bodyText;
    }

    final err = decoded?['error'];
    final code = err is Map ? (err['code']?.toString() ?? 'API_ERROR') : 'HTTP_${response.statusCode}';
    final message = err is Map
        ? (err['message']?.toString() ?? 'Request failed (${response.statusCode})')
        : (decoded?['message']?.toString() ?? 'Request failed (${response.statusCode})');
    final details = err is Map && err['details'] is List
        ? List<dynamic>.from(err['details'] as List)
        : const <dynamic>[];

    throw ApiException(
      statusCode: response.statusCode,
      code: code,
      message: message,
      details: details,
    );
  }

  Future<dynamic> _sendWithRetry(
    Future<http.Response> Function() execute, {
    bool allowRefresh = true,
  }) async {
    try {
      var response = await execute().timeout(ApiConstants.timeout);
      await _captureRefreshCookie(response);

      if (response.statusCode == 401 && allowRefresh) {
        final refreshed = await refreshSession();
        if (refreshed) {
          response = await execute().timeout(ApiConstants.timeout);
          await _captureRefreshCookie(response);
        }
      }
      return _parseResponse(response);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException(
        statusCode: 408,
        code: 'TIMEOUT',
        message: 'Server request timed out. Check your connection.',
      );
    } on SocketException {
      throw const ApiException(
        statusCode: 503,
        code: 'NETWORK_ERROR',
        message: 'Unable to reach server. Check your internet or server URL.',
      );
    } catch (e) {
      throw ApiException(
        statusCode: 500,
        code: 'CLIENT_ERROR',
        message: e.toString(),
      );
    }
  }

  Future<bool> refreshSession() async {
    if (_refreshInFlight != null) {
      return _refreshInFlight!;
    }
    final completer = Completer<bool>();
    _refreshInFlight = completer.future;
    try {
      final cookie = await tokenStore.getRefreshCookie();
      if (cookie == null || cookie.isEmpty) {
        completer.complete(false);
        return false;
      }
      final headers = await _buildHeaders(
        includeAuth: false,
        includeJsonContentType: true,
        includeRefreshCookie: true,
      );
      final response = await _http
          .post(_buildUri(ApiConstants.refreshEndpoint), headers: headers)
          .timeout(ApiConstants.timeout);
      await _captureRefreshCookie(response);
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final data = _parseResponse(response);
        if (data is Map<String, dynamic>) {
          final token = data['accessToken']?.toString();
          if (token != null && token.isNotEmpty) {
            await tokenStore.setAccessToken(token);
            if (data['user'] is Map) {
              await tokenStore.setUserJson(jsonEncode(data['user']));
            }
            completer.complete(true);
            return true;
          }
        }
      }
      await tokenStore.clear();
      completer.complete(false);
      return false;
    } catch (_) {
      completer.complete(false);
      return false;
    } finally {
      _refreshInFlight = null;
    }
  }

  String get serverRoot {
    final uri = Uri.tryParse(baseUrl);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) return '';
    return uri.hasPort
        ? '${uri.scheme}://${uri.host}:${uri.port}'
        : '${uri.scheme}://${uri.host}';
  }

  Uri _buildRootUri(String rootPath, [Map<String, String>? query]) {
    final path = rootPath.startsWith('/') ? rootPath : '/$rootPath';
    final uri = Uri.parse('$serverRoot$path');
    if (query == null || query.isEmpty) return uri;
    final clean = <String, String>{};
    query.forEach((k, v) {
      if (v.isNotEmpty) clean[k] = v;
    });
    return clean.isEmpty ? uri : uri.replace(queryParameters: clean);
  }

  Future<dynamic> getRoot(
    String rootPath, {
    Map<String, String>? query,
    bool includeAuth = true,
  }) {
    final uri = _buildRootUri(rootPath, query);
    return _sendWithRetry(
      () async => _http.get(
        uri,
        headers: await _buildHeaders(
          includeAuth: includeAuth,
          includeJsonContentType: false,
        ),
      ),
      allowRefresh: includeAuth,
    );
  }

  Future<dynamic> postRoot(
    String rootPath, {
    Object? body,
    bool includeAuth = true,
  }) {
    final uri = _buildRootUri(rootPath);
    return _sendWithRetry(
      () async => _http.post(
        uri,
        headers: await _buildHeaders(
          includeAuth: includeAuth,
          includeJsonContentType: true,
        ),
        body: body == null ? jsonEncode(<String, dynamic>{}) : jsonEncode(body),
      ),
      allowRefresh: includeAuth,
    );
  }

  Future<dynamic> get(
    String endpoint, {
    Map<String, String>? query,
    bool includeAuth = true,
  }) {
    final uri = _buildUri(endpoint, query);
    return _sendWithRetry(
      () async => _http.get(
        uri,
        headers: await _buildHeaders(
          includeAuth: includeAuth,
          includeJsonContentType: false,
        ),
      ),
      allowRefresh: includeAuth,
    );
  }

  Future<dynamic> post(
    String endpoint, {
    Object? body,
    bool includeAuth = true,
    bool includeRefreshCookie = false,
    bool allowRefresh = true,
  }) {
    final uri = _buildUri(endpoint);
    return _sendWithRetry(
      () async => _http.post(
        uri,
        headers: await _buildHeaders(
          includeAuth: includeAuth,
          includeJsonContentType: true,
          includeRefreshCookie: includeRefreshCookie,
        ),
        body: body == null ? jsonEncode(<String, dynamic>{}) : jsonEncode(body),
      ),
      allowRefresh: allowRefresh && includeAuth,
    );
  }

  Future<dynamic> put(String endpoint, {Object? body}) {
    final uri = _buildUri(endpoint);
    return _sendWithRetry(
      () async => _http.put(
        uri,
        headers: await _buildHeaders(),
        body: body == null ? jsonEncode(<String, dynamic>{}) : jsonEncode(body),
      ),
    );
  }

  Future<dynamic> patch(String endpoint, {Object? body}) {
    final uri = _buildUri(endpoint);
    return _sendWithRetry(
      () async => _http.patch(
        uri,
        headers: await _buildHeaders(),
        body: body == null ? jsonEncode(<String, dynamic>{}) : jsonEncode(body),
      ),
    );
  }

  Future<dynamic> delete(String endpoint) {
    final uri = _buildUri(endpoint);
    return _sendWithRetry(
      () async => _http.delete(
        uri,
        headers: await _buildHeaders(includeJsonContentType: false),
      ),
    );
  }

  Future<List<Map<String, dynamic>>> uploadFiles({
    required List<String> filePaths,
    String category = 'general',
  }) async {
    Future<http.Response> sendMultipart() async {
      final request = http.MultipartRequest(
        'POST',
        _buildUri(ApiConstants.documentsEndpoint),
      );
      final token = await tokenStore.getAccessToken();
      if (token != null && token.isNotEmpty) {
        request.headers['Authorization'] = 'Bearer $token';
      }
      request.headers['Accept'] = 'application/json';
      request.fields['category'] = category;

      for (final filePath in filePaths) {
        request.files.add(await http.MultipartFile.fromPath('file', filePath));
      }
      final streamed = await _http.send(request).timeout(ApiConstants.uploadTimeout);
      return http.Response.fromStream(streamed);
    }

    final data = await _sendWithRetry(sendMultipart);
    if (data is List) {
      return data
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    }
    return const [];
  }

  Future<Map<String, dynamic>> uploadDataUrl({
    required String dataUrl,
    required String name,
    String category = 'plan',
  }) async {
    final data = await post(
      ApiConstants.documentsDataUrlEndpoint,
      body: {'dataUrl': dataUrl, 'name': name, 'category': category},
    );
    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }
    return const {};
  }
}
