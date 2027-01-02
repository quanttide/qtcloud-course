import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/studio_models.dart';
import 'auth_api.dart';

/// 课程云内容资源访问接口。UI 只依赖这层，测试可注入内存实现。
abstract class CourseRepository {
  Future<List<CourseLevel>> listLevels();
  Future<List<StudioCourse>> listCourses();
  Future<StudioCourse> createCourse(StudioCourse course);
  Future<StudioCourse> updateCourse(StudioCourse course);
  Future<void> deleteCourse(String id);

  Future<List<StudioLesson>> listAllLessons();
  Future<List<StudioLesson>> listLessons(String courseId);
  Future<StudioLesson> createLesson(StudioLesson lesson);
  Future<StudioLesson> updateLesson(StudioLesson lesson);
  Future<void> deleteLesson(String id);

  Future<List<Section>> listSections(String lessonId);
  Future<Section> createSection(Section section);
  Future<Section> updateSection(Section section);
  Future<void> deleteSection(String id);

  Future<List<Rubric>> listRubrics(String lessonId);
  Future<Rubric> createRubric(Rubric rubric);
  Future<Rubric> updateRubric(Rubric rubric);
  Future<void> deleteRubric(String id);

  // ── 备课接口：课程大纲 / 案例 / 教案 / 备课预览 ──
  Future<Outline?> getOutline(String courseId);
  Future<Outline> saveOutline(String courseId, Outline outline);
  Future<List<Case>> listCases(String courseId);
  Future<Case?> getCase(String courseId, String version);
  Future<Case> saveCase(String courseId, String version, Case example);
  Future<PromptPreview> getPrepPreview(
    String courseId,
    String caseVersion,
    String lessonId,
  );
  Future<List<LessonPlan>> listLessonPlans(
    String courseId, {
    String? example,
    String? scope,
  });
  Future<LessonPlan> createLessonPlan(
    String courseId, {
    required String example,
    required String scope,
  });
}

/// 课程云 Provider API 客户端：Course / Lesson / Section / Rubric 四资源 CRUD，
/// 以及课程大纲、案例、教案与备课预览。
/// 兼容期（studio 0.2.1）：写走新路由；读先走新路由，新路由 404 时回退旧路由。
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
    Duration timeout = const Duration(seconds: 15),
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
          resp = await _client.get(uri, headers: headers).timeout(timeout);
        case 'POST':
          resp = await _client
              .post(uri, headers: headers, body: encodedBody)
              .timeout(timeout);
        case 'PUT':
          resp = await _client
              .put(uri, headers: headers, body: encodedBody)
              .timeout(timeout);
        case 'DELETE':
          resp = await _client.delete(uri, headers: headers).timeout(timeout);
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

  /// 读新路由，404 时回退旧路由（兼容期：线上 provider 可能只挂了旧路由）。
  Future<http.Response> _getWithFallback(String path, String fallbackPath) async {
    try {
      return await _request('GET', path);
    } on ApiException catch (error) {
      if (error.statusCode != 404) rethrow;
      return _request('GET', fallbackPath);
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
      case 502:
        return detail == null ? '上游服务不可用，请稍后重试' : '上游服务不可用：$detail';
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

  // ── Level 学年字典 ──

  @override
  Future<List<CourseLevel>> listLevels() async {
    final resp = await _request('GET', '/levels');
    final levels = _parseList(resp, CourseLevel.fromJson)
      ..removeWhere((level) => level.key.isEmpty)
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return levels;
  }

  @override
  Future<List<StudioCourse>> listCourses() async {
    final resp = await _request('GET', '/courses');
    return _parseList(resp, StudioCourse.fromJson);
  }

  @override
  Future<StudioCourse> createCourse(StudioCourse course) async {
    final resp = await _request(
      'POST',
      '/courses',
      body: course.toJson(),
      auth: true,
    );
    return _parseOne(resp, StudioCourse.fromJson);
  }

  @override
  Future<StudioCourse> updateCourse(StudioCourse course) async {
    final resp = await _request(
      'PUT',
      '/courses/${_segment(course.id)}',
      body: course.toJson(),
      auth: true,
    );
    return _parseOne(resp, StudioCourse.fromJson);
  }

  @override
  Future<void> deleteCourse(String id) async {
    await _request('DELETE', '/courses/${_segment(id)}', auth: true);
  }

  // ── Lesson ──

  @override
  Future<List<StudioLesson>> listAllLessons() async {
    final resp = await _request('GET', '/lessons');
    return _parseList(resp, StudioLesson.fromJson);
  }

  @override
  Future<List<StudioLesson>> listLessons(String courseId) async {
    final resp = await _request(
      'GET',
      '/courses/${_segment(courseId)}/lessons',
    );
    return _parseList(resp, StudioLesson.fromJson);
  }

  @override
  Future<StudioLesson> createLesson(StudioLesson lesson) async {
    final resp = await _request(
      'POST',
      '/courses/${_segment(lesson.courseId)}/lessons',
      body: lesson.toJson(),
      auth: true,
    );
    return _parseOne(resp, StudioLesson.fromJson);
  }

  @override
  Future<StudioLesson> updateLesson(StudioLesson lesson) async {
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
    return _parseOne(resp, StudioLesson.fromJson);
  }

  @override
  Future<void> deleteLesson(String id) async {
    await _request('DELETE', '/lessons/${_segment(id)}', auth: true);
  }

  // ── Section（环节，原 Scene）──

  @override
  Future<List<Section>> listSections(String lessonId) async {
    final resp = await _getWithFallback(
      '/lessons/${_segment(lessonId)}/sections',
      '/lessons/${_segment(lessonId)}/scenes',
    );
    return _parseList(resp, Section.fromJson);
  }

  @override
  Future<Section> createSection(Section section) async {
    final resp = await _request(
      'POST',
      '/lessons/${_segment(section.lessonId)}/sections',
      body: section.toJson(),
      auth: true,
    );
    return _parseOne(resp, Section.fromJson);
  }

  @override
  Future<Section> updateSection(Section section) async {
    final resp = await _request(
      'PUT',
      '/sections/${_segment(section.id)}',
      body: section.toJson(),
      auth: true,
    );
    return _parseOne(resp, Section.fromJson);
  }

  @override
  Future<void> deleteSection(String id) async {
    await _request('DELETE', '/sections/${_segment(id)}', auth: true);
  }

  // ── Rubric（评分细则，原 Criterion）──

  @override
  Future<List<Rubric>> listRubrics(String lessonId) async {
    final resp = await _getWithFallback(
      '/lessons/${_segment(lessonId)}/rubrics',
      '/lessons/${_segment(lessonId)}/criteria',
    );
    return _parseList(resp, Rubric.fromJson);
  }

  @override
  Future<Rubric> createRubric(Rubric rubric) async {
    final sectionId = rubric.sectionId;
    final path = (sectionId != null && sectionId.isNotEmpty)
        ? '/sections/${_segment(sectionId)}/rubrics'
        : '/lessons/${_segment(rubric.lessonId)}/rubrics';
    final resp = await _request(
      'POST',
      path,
      body: {
        'title': rubric.title,
        'description': rubric.description,
        if (rubric.points != null) 'points': rubric.points,
      },
      auth: true,
    );
    return _parseOne(resp, Rubric.fromJson);
  }

  @override
  Future<Rubric> updateRubric(Rubric rubric) async {
    final resp = await _request(
      'PUT',
      '/rubrics/${_segment(rubric.id)}',
      body: rubric.toJson(),
      auth: true,
    );
    return _parseOne(resp, Rubric.fromJson);
  }

  @override
  Future<void> deleteRubric(String id) async {
    await _request('DELETE', '/rubrics/${_segment(id)}', auth: true);
  }

  // ── Outline（课程大纲，原课程蓝图）──

  @override
  Future<Outline?> getOutline(String courseId) async {
    try {
      final resp = await _getWithFallback(
        '/courses/${_segment(courseId)}/outline',
        '/courses/${_segment(courseId)}/blueprint',
      );
      return _parseOne(resp, Outline.fromJson);
    } on ApiException catch (error) {
      if (error.statusCode == 404) return null;
      rethrow;
    }
  }

  @override
  Future<Outline> saveOutline(String courseId, Outline outline) async {
    final resp = await _request(
      'PUT',
      '/courses/${_segment(courseId)}/outline',
      body: outline.toJson(),
      auth: true,
    );
    return _parseOne(resp, Outline.fromJson);
  }

  // ── Case（案例，原例子版本）──

  @override
  Future<List<Case>> listCases(String courseId) async {
    final resp = await _getWithFallback(
      '/courses/${_segment(courseId)}/cases',
      '/courses/${_segment(courseId)}/examples',
    );
    return _parseList(resp, Case.fromJson);
  }

  @override
  Future<Case?> getCase(String courseId, String version) async {
    try {
      final resp = await _getWithFallback(
        '/courses/${_segment(courseId)}/cases/${_segment(version)}',
        '/courses/${_segment(courseId)}/examples/${_segment(version)}',
      );
      return _parseOne(resp, Case.fromJson);
    } on ApiException catch (error) {
      if (error.statusCode == 404) return null;
      rethrow;
    }
  }

  @override
  Future<Case> saveCase(
    String courseId,
    String version,
    Case example,
  ) async {
    final resp = await _request(
      'PUT',
      '/courses/${_segment(courseId)}/cases/${_segment(version)}',
      body: example.toJson(),
      auth: true,
    );
    return _parseOne(resp, Case.fromJson);
  }

  // ── 备课预览（原提示词预览）──

  @override
  Future<PromptPreview> getPrepPreview(
    String courseId,
    String caseVersion,
    String lessonId,
  ) async {
    final resp = await _getWithFallback(
      '/courses/${_segment(courseId)}/lesson-plans/preview/'
          '${_segment(caseVersion)}/${_segment(lessonId)}',
      '/courses/${_segment(courseId)}/prompt/'
          '${_segment(caseVersion)}/${_segment(lessonId)}',
    );
    return _parseOne(resp, PromptPreview.fromJson);
  }

  // ── LessonPlan（教案，原计划）──

  @override
  Future<List<LessonPlan>> listLessonPlans(
    String courseId, {
    String? example,
    String? scope,
  }) async {
    final params = <String, String>{};
    if (example != null && example.isNotEmpty) params['example'] = example;
    if (scope != null && scope.isNotEmpty) params['scope'] = scope;
    String withQuery(String base) {
      if (params.isEmpty) return base;
      final query = params.entries
          .map(
            (entry) =>
                '${Uri.encodeQueryComponent(entry.key)}='
                '${Uri.encodeQueryComponent(entry.value)}',
          )
          .join('&');
      return '$base?$query';
    }

    final resp = await _getWithFallback(
      withQuery('/courses/${_segment(courseId)}/lesson-plans'),
      withQuery('/courses/${_segment(courseId)}/plans'),
    );
    return _parseList(resp, LessonPlan.fromJson);
  }

  @override
  Future<LessonPlan> createLessonPlan(
    String courseId, {
    required String example,
    required String scope,
  }) async {
    final resp = await _request(
      'POST',
      '/courses/${_segment(courseId)}/lesson-plans',
      body: {'example': example, 'scope': scope},
      auth: true,
      timeout: const Duration(seconds: 180),
    );
    return _parseOne(resp, LessonPlan.fromJson);
  }
}

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}
