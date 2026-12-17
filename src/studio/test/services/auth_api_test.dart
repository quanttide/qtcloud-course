import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:qtcloud_course_studio/services/auth_api.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('登录成功后保存 token', () async {
    late http.Request seen;
    final api = AuthApi(
      client: MockClient((request) async {
        seen = request;
        return http.Response(
          jsonEncode({'access_token': 'jwt-admin'}),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
      baseUrl: 'http://auth.test/',
    );

    await api.login(username: ' admin ', password: 'secret');

    expect(seen.method, 'POST');
    expect(seen.url.toString(), 'http://auth.test/oauth/token');
    expect(seen.headers['Content-Type'], 'application/x-www-form-urlencoded');
    expect(await AuthApi.token(), 'jwt-admin');
  });

  for (final status in [502, 503, 504]) {
    test('网关 $status 视为认证服务冷启动唤醒', () async {
      final api = AuthApi(
        client: MockClient((_) async => http.Response('gateway', status)),
        baseUrl: 'http://auth.test',
      );

      await expectLater(
        api.login(username: 'admin', password: 'secret'),
        throwsA(
          isA<AuthApiException>()
              .having((e) => e.statusCode, 'statusCode', status)
              .having((e) => e.waking, 'waking', isTrue)
              .having((e) => e.message, 'message', contains('认证服务正在唤醒')),
        ),
      );
    });
  }

  test('普通登录失败不使用唤醒语义', () async {
    final api = AuthApi(
      client: MockClient(
        (_) async => http.Response(
          jsonEncode({'error_description': 'bad credentials'}),
          400,
          headers: {'content-type': 'application/json; charset=utf-8'},
        ),
      ),
      baseUrl: 'http://auth.test',
    );

    await expectLater(
      api.login(username: 'admin', password: 'wrong'),
      throwsA(
        isA<AuthApiException>()
            .having((e) => e.statusCode, 'statusCode', 400)
            .having((e) => e.waking, 'waking', isFalse)
            .having((e) => e.message, 'message', 'bad credentials'),
      ),
    );
  });
}
