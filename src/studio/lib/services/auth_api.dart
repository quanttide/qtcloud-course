import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// 课程云 Studio 的管理员登录与令牌存储。
///
/// 写入面（POST / PUT / DELETE）经 qtcloud-auth 签发 token，provider 核对 `role=admin`。
class AuthApi {
  AuthApi({http.Client? client, String? baseUrl})
    : _client = client ?? http.Client(),
      baseUrl = baseUrl ?? defaultBaseUrl();

  static const tokenKey = 'qtcloud_course_studio_token';

  final http.Client _client;
  final String baseUrl;

  static String defaultBaseUrl() {
    const fromEnv = String.fromEnvironment('QTCLOUD_AUTH_API_BASE_URL');
    if (fromEnv.isNotEmpty) return fromEnv;
    if (kReleaseMode) return 'https://api.quanttide.com/qtcloud-auth';
    return 'http://localhost:8080';
  }

  static Future<String?> token() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(tokenKey);
  }

  static Future<bool> hasToken() async {
    final value = await token();
    return value != null && value.isNotEmpty;
  }

  static Future<void> saveToken(String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(tokenKey, value);
  }

  static Future<void> clearToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(tokenKey);
  }

  Future<void> login({
    required String username,
    required String password,
  }) async {
    final resp = await _client
        .post(
          Uri.parse('${baseUrl.replaceFirst(RegExp(r'/$'), '')}/oauth/token'),
          headers: const {'Content-Type': 'application/x-www-form-urlencoded'},
          body: {
            'grant_type': 'password',
            'username': username,
            'password': password,
          },
        )
        .timeout(const Duration(seconds: 15));
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw AuthApiException(_errorMessage(resp), resp.statusCode);
    }
    final body =
        jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
    final accessToken = body['access_token'] as String?;
    if (accessToken == null || accessToken.isEmpty) {
      throw const AuthApiException('登录失败：认证服务未返回 token');
    }
    await saveToken(accessToken);
  }

  String _errorMessage(http.Response resp) {
    // 网关 5xx 多半是共享 RDS Serverless 冷启动，按唤醒处理而不是登录失败。
    if (resp.statusCode >= 502 && resp.statusCode <= 504) {
      return '认证服务正在唤醒（首次访问约 1 分钟），请稍后重试';
    }
    try {
      final body =
          jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
      return body['error_description'] as String? ??
          body['error'] as String? ??
          '登录失败（HTTP ${resp.statusCode}）';
    } on FormatException {
      return '登录失败（HTTP ${resp.statusCode}）';
    }
  }
}

class AuthApiException implements Exception {
  const AuthApiException(this.message, [this.statusCode = 0]);

  final String message;
  final int statusCode;

  /// 网关 502/503/504：认证服务冷启动唤醒中，可重试。
  bool get waking => statusCode >= 502 && statusCode <= 504;

  @override
  String toString() => message;
}
