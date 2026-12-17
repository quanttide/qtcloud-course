import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:qtcloud_course_studio/screens/login_screen.dart';
import 'package:qtcloud_course_studio/services/auth_api.dart';
import 'package:qtcloud_course_studio/theme/studio_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> pumpLogin(WidgetTester tester, AuthApi api) async {
  tester.view.physicalSize = const Size(1000, 800);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  await tester.pumpWidget(
    MaterialApp(
      theme: buildStudioTheme(),
      home: LoginScreen(api: api),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> submitLogin(WidgetTester tester) async {
  await tester.enterText(find.byType(TextField).first, 'admin');
  await tester.enterText(find.byType(TextField).last, 'secret');
  await tester.tap(find.text('登录'));
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('登录遇网关 5xx 自动唤醒重试并最终成功', (tester) async {
    var calls = 0;
    final api = AuthApi(
      client: MockClient((_) async {
        calls++;
        if (calls <= 2) return http.Response('gateway', 504);
        return http.Response(
          jsonEncode({'access_token': 'jwt-admin'}),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
      baseUrl: 'http://auth.test',
    );
    await pumpLogin(tester, api);
    await submitLogin(tester);
    await tester.pump();
    await tester.pump();

    expect(calls, 1);
    expect(find.textContaining('正在重试'), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    expect(calls, 2);

    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    expect(calls, 3);
    expect(await AuthApi.token(), 'jwt-admin');
  });

  testWidgets('唤醒重试耗尽后提示稍后重试', (tester) async {
    var calls = 0;
    final api = AuthApi(
      client: MockClient((_) async {
        calls++;
        return http.Response('gateway', 502);
      }),
      baseUrl: 'http://auth.test',
    );
    await pumpLogin(tester, api);
    await submitLogin(tester);
    await tester.pump();
    await tester.pump();

    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    expect(calls, 3);
    expect(find.text('认证服务正在唤醒（首次访问约 1 分钟），请稍后重试'), findsOneWidget);
  });

  testWidgets('普通登录失败直接显示服务端文案，不重试', (tester) async {
    var calls = 0;
    final api = AuthApi(
      client: MockClient((_) async {
        calls++;
        return http.Response(
          jsonEncode({'error_description': 'bad credentials'}),
          400,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
      baseUrl: 'http://auth.test',
    );
    await pumpLogin(tester, api);
    await submitLogin(tester);
    await tester.pumpAndSettle();

    expect(calls, 1);
    expect(find.text('bad credentials'), findsOneWidget);
  });
}
