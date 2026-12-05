import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mbg_mobile/auth/auth_session.dart';

void main() {
  test('kesalahan CSRF 401 tidak dianggap sesi anonim', () async {
    final session = AuthSession(
      client: MockClient((_) async => http.Response('csrf denied', 401)),
      baseUrl: Uri.parse('https://example.com'),
    );
    await expectLater(session.restore(), throwsA(isA<AuthException>()));
  });
  test('sesi anonim tidak dianggap error', () async {
    final session = AuthSession(
      client: MockClient(
        (request) async => request.url.path.endsWith('/csrf/')
            ? http.Response('{"csrfToken":"token"}', 200)
            : http.Response('anonymous', 401),
      ),
      baseUrl: Uri.parse('https://example.com'),
    );
    await session.restore();
    expect(session.user, isNull);
  });

  test('kesalahan server saat refresh tetap diteruskan', () async {
    final session = AuthSession(
      client: MockClient(
        (request) async => request.url.path.endsWith('/csrf/')
            ? http.Response('{"csrfToken":"token"}', 200)
            : http.Response('server error', 500),
      ),
      baseUrl: Uri.parse('https://example.com'),
    );
    await expectLater(
      session.restore(),
      throwsA(isA<AuthException>().having((e) => e.status, 'status', 500)),
    );
  });

  test('client bersama meneruskan sesi ke request modul', () async {
    final client = MockClient((request) async {
      if (request.url.path == '/api/auth/csrf/') {
        return http.Response(
          '{"csrfToken":"token"}',
          200,
          headers: {'set-cookie': 'csrftoken=token; Path=/'},
        );
      }
      if (request.url.path == '/api/auth/login/') {
        return http.Response(
          '{}',
          200,
          headers: {'set-cookie': 'sessionid=abc; Path=/'},
        );
      }
      if (request.url.path == '/api/auth/me/') {
        return http.Response(
          '{"username":"alice","role":"donor","profile":{}}',
          200,
        );
      }
      expect(request.headers['cookie'], contains('sessionid=abc'));
      expect(request.headers['x-csrftoken'], 'token');
      return http.Response('{}', 200);
    });
    final session = AuthSession(
      client: client,
      baseUrl: Uri.parse('https://example.com'),
    );
    await session.login('alice', 'secret');
    await session.moduleClient.post(Uri.parse('https://example.com/venue/'));
  });
  test('login obtains CSRF, sends cookie and loads current user', () async {
    final requests = <http.Request>[];
    final client = MockClient((request) async {
      requests.add(request);
      switch (request.url.path) {
        case '/api/auth/csrf/':
          return http.Response(
            '{"csrfToken":"token"}',
            200,
            headers: {'set-cookie': 'csrftoken=token; Path=/'},
          );
        case '/api/auth/login/':
          expect(request.headers['x-csrftoken'], 'token');
          expect(request.headers['cookie'], contains('csrftoken=token'));
          expect(jsonDecode(request.body)['username'], 'alice');
          return http.Response(
            '{}',
            200,
            headers: {'set-cookie': 'sessionid=abc; Path=/'},
          );
        case '/api/auth/me/':
          expect(request.headers['cookie'], contains('sessionid=abc'));
          return http.Response(
            '{"username":"alice","role":"donor","profile":{}}',
            200,
          );
      }
      return http.Response('', 404);
    });
    final session = AuthSession(
      client: client,
      baseUrl: Uri.parse('https://example.com'),
    );
    await session.login('alice', 'secret');
    expect(session.user?['username'], 'alice');
    expect(requests.map((r) => r.url.path), contains('/api/auth/me/'));
  });
}
