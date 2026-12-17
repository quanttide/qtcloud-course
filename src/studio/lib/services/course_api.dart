import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:quanttide_course/quanttide_course.dart' as qc;

import 'auth_api.dart';

/// 课程云内容资源访问接口。UI 只依赖这层，测试可注入内存实现。
abstract class CourseRepository {
  Future<List<qc.Course>> listCourses();
  Future<qc.Course> createCourse(qc.Course course);
  Future<qc.Course> updateCourse(qc.Course course);
  Future<void> deleteCourse(String id);

  Future<List<qc.Lesson>> listAllLessons();
  Future<List<qc.Lesson>> listLessons(String courseId);
  Future<qc.Lesson> createLesson(qc.Lesson lesson);
  Future<qc.Lesson> updateLesson(qc.Lesson lesson);
  Future<void> deleteLesson(String id);

  Future<List<qc.Scene>> listScenes(String lessonId);
  Future<qc.Scene> createScene(qc.Scene scene);
  Future<qc.Scene> updateScene(qc.Scene scene);
  Future<void> deleteScene(String id);

  Future<List<qc.Criterion>> listCriteria(String lessonId);
  Future<qc.Criterion> createCriterion(qc.Criterion criterion);
  Future<qc.Criterion> updateCriterion(qc.Criterion criterion);
  Future<void> deleteCriterion(String id);
}

/// 课程云 Provider API 客户端：Course / Lesson / Scene / Criterion 四资源 CRUD。
class CourseApi implements CourseRepository {
  CourseApi({
    http.Client? client,
    String? baseUrl,
    Future<String?> Function()? tokenProvider,
  }) : _client = client ?? http.Client(),
       baseUrl = (baseUrl ?? defaultBaseUrl()).replaceFirst(RegExp(r'/$'), ''),
       _tokenProvider = tokenProvider ?? AuthApi.token;

  static String defaultBaseUrl() {
    const fromEnv = String.fromEnvironment('QTCLOUD_COURSE_API_BASE_URL');
    if (fromEnv.isNotEmpty) return fromEnv;
    if (kReleaseMode) return 'https://api.quanttide.com/qtcloud-course';
    return 'http://localhost:8080';
  }

  final http.Client _client;
  final String baseUrl;
  final Future<String?> Function() _tokenProvider;

  Uri _uri(String path) => Uri.parse('$baseUrl$path');

  String _segment(String value) => Uri.encodeComponent(value);

  Future<http.Response> _request(
    String method,
    String path, {
    Object? body,
    bool auth = false,
  }) async {
    final headers = <String, String>{'Accept': 'application/json'};
    if (body != null) headers['Content-Type'] = 'application/json';
    if (auth) {
      final token = await _tokenProvider();
      if (token == null || token.isEmpty) {
        throw const ApiException('需要管理员登录后才能修改课程内容');
      }
      headers['Authorization'] = 'Bearer $token';
    }

    final encodedBody = body == null ? null : jsonEncode(body);
    final uri = _uri(path);
    try {
      late http.Response resp;
      switch (method) {
        case 'GET':
          resp = await _client
              .get(uri, headers: headers)
              .timeout(const Duration(seconds: 15));
        case 'POST':
          resp = await _client
              .post(uri, headers: headers, body: encodedBody)
              .timeout(const Duration(seconds: 15));
        case 'PUT':
          resp = await _client
              .put(uri, headers: headers, body: encodedBody)
              .timeout(const Duration(seconds: 15));
        case 'DELETE':
          resp = await _client
              .delete(uri, headers: headers)
              .timeout(const Duration(seconds: 15));
        default:
          throw UnsupportedError('不支持的 HTTP 方法：$method');
      }
      if (resp.statusCode < 200 || resp.statusCode >= 300) {
        throw ApiException(_errorMessage(resp), statusCode: resp.statusCode);
      }
      return resp;
    } on TimeoutException {
      throw const ApiException('请求超时，请检查网络后重试');
    } on ApiException {
      rethrow;
    } catch (_) {
      throw const ApiException('请求失败，请检查后端地址或网络连接');
    }
  }

  String _errorMessage(http.Response resp) {
    String? detail;
    try {
      final body = jsonDecode(utf8.decode(resp.bodyBytes));
      if (body is Map && body['error'] is String) {
        detail = body['error'] as String;
      }
    } catch (_) {
      // 非 JSON 错误体：按状态码给口径
    }
    switch (resp.statusCode) {
      case 400:
        return detail == null ? '请求不合法' : '请求不合法：$detail';
      case 401:
        return '未登录或管理员凭据无效';
      case 403:
        return '需要管理员权限';
      case 404:
        return '资源不存在';
      case 409:
        return '名称已被占用${detail == null ? '' : '：$detail'}';
      case 412:
        return '数据已被其他人更新，请刷新后重试';
      default:
        return detail == null
            ? '请求失败（HTTP ${resp.statusCode}）'
            : '请求失败（HTTP ${resp.statusCode}）：$detail';
    }
  }

  Map<String, dynamic> _decodeObject(http.Response resp) {
    final value = jsonDecode(utf8.decode(resp.bodyBytes));
    if (value is! Map<String, dynamic>) {
      throw const ApiException('响应格式不对：应为 JSON 对象');
    }
    return value;
  }

  List<Map<String, dynamic>> _decodeList(http.Response resp) {
    final value = jsonDecode(utf8.decode(resp.bodyBytes));
    if (value is! List) {
      throw const ApiException('响应格式不对：应为 JSON 数组');
    }
    return value.map((item) {
      if (item is! Map<String, dynamic>) {
        throw const ApiException('响应格式不对：数组项应为 JSON 对象');
      }
      return item;
    }).toList();
  }

  T _parseOne<T>(http.Response resp, T Function(Map<String, dynamic>) parser) =>
      parser(_decodeObject(resp));

  List<T> _parseList<T>(
    http.Response resp,
    T Function(Map<String, dynamic>) parser,
  ) => _decodeList(resp).map(parser).toList();

  // ── Course ──

  @override
  Future<List<qc.Course>> listCourses() async {
    final resp = await _request('GET', '/courses');
    return _parseList(resp, qc.Course.fromJson);
  }

  @override
  Future<qc.Course> createCourse(qc.Course course) async {
    final resp = await _request(
      'POST',
      '/courses',
      body: course.toJson(),
      auth: true,
    );
    return _parseOne(resp, qc.Course.fromJson);
  }

  @override
  Future<qc.Course> updateCourse(qc.Course course) async {
    final resp = await _request(
      'PUT',
      '/courses/${_segment(course.id)}',
      body: course.toJson(),
      auth: true,
    );
    return _parseOne(resp, qc.Course.fromJson);
  }

  @override
  Future<void> deleteCourse(String id) async {
    await _request('DELETE', '/courses/${_segment(id)}', auth: true);
  }

  // ── Lesson ──

  @override
  Future<List<qc.Lesson>> listAllLessons() async {
    final resp = await _request('GET', '/lessons');
    return _parseList(resp, qc.Lesson.fromJson);
  }

  @override
  Future<List<qc.Lesson>> listLessons(String courseId) async {
    final resp = await _request(
      'GET',
      '/courses/${_segment(courseId)}/lessons',
    );
    return _parseList(resp, qc.Lesson.fromJson);
  }

  @override
  Future<qc.Lesson> createLesson(qc.Lesson lesson) async {
    final resp = await _request(
      'POST',
      '/courses/${_segment(lesson.courseId)}/lessons',
      body: lesson.toJson(),
      auth: true,
    );
    return _parseOne(resp, qc.Lesson.fromJson);
  }

  @override
  Future<qc.Lesson> updateLesson(qc.Lesson lesson) async {
    final id = lesson.id;
    if (id == null || id.isEmpty) {
      throw const ApiException('课时缺少 ID，无法更新');
    }
    final resp = await _request(
      'PUT',
      '/lessons/${_segment(id)}',
      body: lesson.toJson(),
      auth: true,
    );
    return _parseOne(resp, qc.Lesson.fromJson);
  }

  @override
  Future<void> deleteLesson(String id) async {
    await _request('DELETE', '/lessons/${_segment(id)}', auth: true);
  }

  // ── Scene ──

  @override
  Future<List<qc.Scene>> listScenes(String lessonId) async {
    final resp = await _request('GET', '/lessons/${_segment(lessonId)}/scenes');
    return _parseList(resp, qc.Scene.fromJson);
  }

  @override
  Future<qc.Scene> createScene(qc.Scene scene) async {
    final resp = await _request(
      'POST',
      '/lessons/${_segment(scene.lessonId)}/scenes',
      body: scene.toJson(),
      auth: true,
    );
    return _parseOne(resp, qc.Scene.fromJson);
  }

  @override
  Future<qc.Scene> updateScene(qc.Scene scene) async {
    final resp = await _request(
      'PUT',
      '/scenes/${_segment(scene.id)}',
      body: scene.toJson(),
      auth: true,
    );
    return _parseOne(resp, qc.Scene.fromJson);
  }

  @override
  Future<void> deleteScene(String id) async {
    await _request('DELETE', '/scenes/${_segment(id)}', auth: true);
  }

  // ── Criterion ──

  @override
  Future<List<qc.Criterion>> listCriteria(String lessonId) async {
    final resp = await _request(
      'GET',
      '/lessons/${_segment(lessonId)}/criteria',
    );
    return _parseList(resp, qc.Criterion.fromJson);
  }

  @override
  Future<qc.Criterion> createCriterion(qc.Criterion criterion) async {
    final sceneId = criterion.sceneId;
    final path = (sceneId != null && sceneId.isNotEmpty)
        ? '/scenes/${_segment(sceneId)}/criteria'
        : '/lessons/${_segment(criterion.lessonId)}/criteria';
    final resp = await _request(
      'POST',
      path,
      body: {'title': criterion.title, 'description': criterion.description},
      auth: true,
    );
    return _parseOne(resp, qc.Criterion.fromJson);
  }

  @override
  Future<qc.Criterion> updateCriterion(qc.Criterion criterion) async {
    final resp = await _request(
      'PUT',
      '/criteria/${_segment(criterion.id)}',
      body: criterion.toJson(),
      auth: true,
    );
    return _parseOne(resp, qc.Criterion.fromJson);
  }

  @override
  Future<void> deleteCriterion(String id) async {
    await _request('DELETE', '/criteria/${_segment(id)}', auth: true);
  }
}

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}
