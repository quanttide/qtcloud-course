import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:quanttide_course/quanttide_course.dart' as qc;
import 'package:qtcloud_course_studio/services/course_api.dart';

void main() {
  test('listCourses 发 GET /courses 并解析模型', () async {
    late http.Request seen;
    final client = MockClient((request) async {
      seen = request;
      return http.Response(
        jsonEncode([
          {
            'id': 'cour-1',
            'title': '生产实习',
            'name': 'prod',
            'level': '职业',
            'description': '真实课题',
          },
        ]),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    final api = CourseApi(
      client: client,
      baseUrl: 'http://api.test/',
      tokenProvider: () async => null,
    );

    final courses = await api.listCourses();
    expect(seen.method, 'GET');
    expect(seen.url.toString(), 'http://api.test/courses');
    expect(courses.single.title, '生产实习');
    expect(courses.single.level, '职业');
  });

  test('listAllLessons 发 GET /lessons 并解析全部课时', () async {
    late http.Request seen;
    final client = MockClient((request) async {
      seen = request;
      return http.Response(
        jsonEncode([
          {
            'id': 'less-1',
            'courseId': 'cour-1',
            'title': '第一课',
            'content': 'prod/l1/index.html',
          },
        ]),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    final api = CourseApi(
      client: client,
      baseUrl: 'http://api.test',
      tokenProvider: () async => null,
    );

    final lessons = await api.listAllLessons();
    expect(seen.method, 'GET');
    expect(seen.url.path, '/lessons');
    expect(lessons.single.title, '第一课');
  });

  test('createCourse 发 POST 带 Bearer 与 JSON body', () async {
    late http.Request seen;
    final client = MockClient((request) async {
      seen = request;
      return http.Response(
        jsonEncode({
          'id': 'cour-1',
          'title': '生产实习',
          'name': 'prod',
          'level': '职业',
          'description': '真实课题',
        }),
        201,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });
    final api = CourseApi(
      client: client,
      baseUrl: 'http://api.test',
      tokenProvider: () async => 'admin-token',
    );

    final created = await api.createCourse(
      qc.Course(
        id: '',
        title: '生产实习',
        name: 'prod',
        level: '职业',
        description: '真实课题',
      ),
    );
    expect(created.id, 'cour-1');
    expect(seen.method, 'POST');
    expect(seen.url.path, '/courses');
    expect(seen.headers['Authorization'], 'Bearer admin-token');
    expect(jsonDecode(seen.body)['name'], 'prod');
  });

  test('Criterion 创建按 sceneId 选择课时级或场景级子路由', () async {
    final paths = <String>[];
    final client = MockClient((request) async {
      paths.add(request.url.path);
      return http.Response(
        jsonEncode({
          'id': 'cri-1',
          'lessonId': 'less-1',
          'sceneId': request.url.path.contains('/scenes/') ? 'scen-1' : null,
          'title': '标准',
          'description': '判定',
        }),
        201,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });
    final api = CourseApi(
      client: client,
      baseUrl: 'http://api.test',
      tokenProvider: () async => 'admin-token',
    );

    await api.createCriterion(
      qc.Criterion(id: '', lessonId: 'less-1', title: '标准', description: '判定'),
    );
    await api.createCriterion(
      qc.Criterion(
        id: '',
        lessonId: 'less-1',
        sceneId: 'scen-1',
        title: '标准2',
        description: '判定2',
      ),
    );
    expect(paths, ['/lessons/less-1/criteria', '/scenes/scen-1/criteria']);
  });

  test('路径参数做 URL 编码，更新与删除走对应资源路径', () async {
    final seen = <String>[];
    final client = MockClient((request) async {
      seen.add('${request.method} ${request.url.path}');
      if (request.method == 'DELETE') return http.Response('', 204);
      return http.Response(
        jsonEncode({
          'id': 'a/b',
          'lessonId': 'less-1',
          'title': '课时',
          'courseId': 'cour-1',
          'content': 'x/index.html',
        }),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });
    final api = CourseApi(
      client: client,
      baseUrl: 'http://api.test',
      tokenProvider: () async => 'admin-token',
    );

    await api.updateLesson(
      const qc.Lesson(
        id: 'a/b',
        title: '课时',
        courseId: 'cour-1',
        content: 'x/index.html',
      ),
    );
    await api.deleteLesson('a/b');
    expect(seen, ['PUT /lessons/a%2Fb', 'DELETE /lessons/a%2Fb']);
  });

  test('写操作没有 token 时直接提示管理员登录', () async {
    final api = CourseApi(
      client: MockClient((_) async => http.Response('', 204)),
      baseUrl: 'http://api.test',
      tokenProvider: () async => null,
    );
    await expectLater(
      api.deleteCourse('cour-1'),
      throwsA(
        isA<ApiException>().having(
          (e) => e.message,
          'message',
          contains('管理员登录'),
        ),
      ),
    );
  });

  test('非 2xx 响应转换为可读中文错误', () async {
    final api = CourseApi(
      client: MockClient(
        (_) async =>
            http.Response(jsonEncode({'error': 'name already exists'}), 409),
      ),
      baseUrl: 'http://api.test',
      tokenProvider: () async => 'admin-token',
    );
    await expectLater(
      api.listCourses(),
      throwsA(
        isA<ApiException>().having(
          (e) => e.message,
          'message',
          contains('名称已被占用'),
        ),
      ),
    );
  });
}
