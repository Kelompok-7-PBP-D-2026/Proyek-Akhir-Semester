import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import 'platform_client.dart';

final AuthSession sharedSession = AuthSession();

class AuthSession extends ChangeNotifier {
  AuthSession({http.Client? client, Uri? baseUrl})
    : _client = client ?? createClient(),
      baseUrl = baseUrl ?? Uri.parse(ApiConfig.activeUrl);
  final http.Client _client;
  late final http.Client moduleClient = _ModuleClient(this);
  final Uri baseUrl;
  final Map<String, String> _cookies = {};
  String? _csrf;
  Map<String, dynamic>? user;

  Map<String, String> headers() => {
    if (!browserCookies && _cookies.isNotEmpty)
      'Cookie': _cookies.entries.map((e) => '${e.key}=${e.value}').join('; '),
    'X-CSRFToken': ?_csrf,
  };

  Future<http.Response> send(String method, String path, {Object? body}) async {
    final request = http.Request(method, baseUrl.resolve(path));
    request.headers.addAll({'Accept': 'application/json', ...headers()});
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    final response = await http.Response.fromStream(
      await _client.send(request),
    );
    if (!browserCookies) {
      final raw = response.headers['set-cookie'];
      if (raw != null) {
        for (final match in RegExp(
          r'(?:^|,\s*)([\w-]+)=([^;,]*)',
        ).allMatches(raw)) {
          final name = match.group(1)!;
          final value = match.group(2)!;
          if (value.isEmpty) {
            _cookies.remove(name);
          } else {
            _cookies[name] = value;
          }
        }
      }
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AuthException(response.statusCode, response.body);
    }
    return response;
  }

  Future<void> csrf() async {
    final response = await send('GET', '/api/auth/csrf/');
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    _csrf = data['csrfToken'] as String;
  }

  Future<void>? _restoration;

  Future<void> restore() => _restoration ??= _restore();

  Future<void> _restore() async {
    await csrf();
    try {
      await refresh();
    } on AuthException catch (e) {
      if (e.status != 401) rethrow;
    }
  }

  Future<void> login(String username, String password) async {
    await csrf();
    await send(
      'POST',
      '/api/auth/login/',
      body: {'username': username, 'password': password},
    );
    await csrf(); // Django rotates CSRF at login.
    await refresh();
  }

  Future<void> refresh() async {
    final response = await send('GET', '/api/auth/me/');
    user = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    notifyListeners();
  }

  Future<void> logout() async {
    await csrf();
    await send('POST', '/api/auth/logout/');
    user = null;
    _cookies.clear();
    _csrf = null;
    notifyListeners();
  }
}

class _ModuleClient extends http.BaseClient {
  _ModuleClient(this.session);
  final AuthSession session;
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    if (request.url.origin == session.baseUrl.origin) {
      request.headers.addAll(session.headers());
    }
    return session._client.send(request);
  }
}

class AuthException implements Exception {
  AuthException(this.status, this.body);
  final int status;
  final String body;
  @override
  String toString() => 'Permintaan gagal (HTTP $status).';
}
