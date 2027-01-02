import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:qtcloud_course_studio/models/studio_models.dart';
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
            'level': '大一',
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
    expect(courses.single.level, '大一');
  });

  test('listLevels 发 GET /levels 并按 sortOrder 升序解析学年字典', () async {
    late http.Request seen;
    final client = MockClient((request) async {
      seen = request;
      return http.Response(
        jsonEncode([
          {'id': '研一', 'key': '研一', 'label': '研究生一年级', 'sortOrder': 5, 'enabled': true},
          {'id': '大一', 'key': '大一', 'sortOrder': 1, 'enabled': true},
        ]),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });
    final api = CourseApi(
      client: client,
      baseUrl: 'http://api.test/',
      tokenProvider: () async => null,
    );

    final levels = await api.listLevels();
    expect(seen.method, 'GET');
    expect(seen.url.toString(), 'http://api.test/levels');
    expect(levels.map((level) => level.key), ['大一', '研一']);
    expect(levels.last.display, '研究生一年级');
    expect(levels.first.display, '大一');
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
          'level': '大一',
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
      StudioCourse(
        id: '',
        title: '生产实习',
        name: 'prod',
        level: '大一',
        description: '真实课题',
      ),
    );
    expect(created.id, 'cour-1');
    expect(seen.method, 'POST');
    expect(seen.url.path, '/courses');
    expect(seen.headers['Authorization'], 'Bearer admin-token');
    expect(jsonDecode(seen.body)['name'], 'prod');
  });

  test('评分细则创建按 sectionId 选择课时级或环节级子路由', () async {
    final paths = <String>[];
    final client = MockClient((request) async {
      paths.add(request.url.path);
      return http.Response(
        jsonEncode({
          'id': 'cri-1',
          'lessonId': 'less-1',
          'sectionId': request.url.path.contains('/sections/') ? 'scen-1' : null,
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

    await api.createRubric(
      Rubric(id: '', lessonId: 'less-1', title: '标准', description: '判定'),
    );
    await api.createRubric(
      Rubric(
        id: '',
        lessonId: 'less-1',
        sectionId: 'scen-1',
        title: '标准2',
        description: '判定2',
      ),
    );
    expect(paths, ['/lessons/less-1/rubrics', '/sections/scen-1/rubrics']);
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
      const StudioLesson(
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

  test('课程教学层字段解析并在更新时原样带回', () async {
    late http.Request seen;
    final client = MockClient((request) async {
      if (request.method == 'PUT') {
        seen = request;
        return http.Response(
          request.body,
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      return http.Response(
        jsonEncode([
          {
            'id': 'cour-1',
            'title': '生产实习',
            'name': 'prod',
            'level': '大一',
            'description': '真实课题',
            'requirement': {
              'cards': [
                {'title': '现场问题', 'content': '业务方说不清需求'},
              ],
            },
            'intent': {
              'cards': [
                {'content': '从模糊中寻找方向'},
              ],
            },
          },
        ]),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });
    final api = CourseApi(
      client: client,
      baseUrl: 'http://api.test',
      tokenProvider: () async => 'admin-token',
    );

    final courses = await api.listCourses();
    final course = courses.single;
    expect(course.requirement.single.title, '现场问题');
    expect(course.intent.single.content, '从模糊中寻找方向');

    await api.updateCourse(course);
    final body = jsonDecode(seen.body) as Map<String, dynamic>;
    expect(body['requirement']['cards'][0]['title'], '现场问题');
    expect(body['intent']['cards'][0]['content'], '从模糊中寻找方向');
  });

  test('课时教学层字段解析并在更新时原样带回', () async {
    late http.Request seen;
    final client = MockClient((request) async {
      if (request.method == 'PUT') {
        seen = request;
        return http.Response(
          request.body,
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      return http.Response(
        jsonEncode([
          {
            'id': 'less-2',
            'courseId': 'cour-1',
            'title': '复用',
            'content': 'vibe-coding/lesson2/index.html',
            'requirement': {'content': '换个壳再做一遍'},
            'intent': {'content': '体会软件核心被复用'},
            'blueprint': {
              'scenes': ['打开 WorkBuddy'],
              'criteria': ['新版第一屏一致'],
              'constraints': ['不引入新依赖'],
            },
          },
        ]),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });
    final api = CourseApi(
      client: client,
      baseUrl: 'http://api.test',
      tokenProvider: () async => 'admin-token',
    );

    final lessons = await api.listLessons('cour-1');
    final lesson = lessons.single;
    expect(lesson.requirement?.content, '换个壳再做一遍');
    expect(lesson.intent?.content, '体会软件核心被复用');
    expect(lesson.blueprint?.constraints.single, '不引入新依赖');

    await api.updateLesson(lesson);
    final body = jsonDecode(seen.body) as Map<String, dynamic>;
    expect(body['blueprint']['scenes'], ['打开 WorkBuddy']);
    expect(body['intent']['content'], '体会软件核心被复用');
  });

  test('课程大纲：404 视为未设置（新路由回退旧路由），保存走 PUT /courses/{id}/outline', () async {
    final paths = <String>[];
    final client = MockClient((request) async {
      paths.add('${request.method} ${request.url.path}');
      if (request.method == 'GET') {
        return http.Response(jsonEncode({'error': 'blueprint not found'}), 404);
      }
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      return http.Response(
        jsonEncode({'id': 'cour-1', 'chapters': body['chapters']}),
        201,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });
    final api = CourseApi(
      client: client,
      baseUrl: 'http://api.test',
      tokenProvider: () async => 'admin-token',
    );

    expect(await api.getOutline('cour-1'), isNull);
    final saved = await api.saveOutline(
      'cour-1',
      const Outline(
        chapters: [
          OutlineChapter(name: '第一章', lessons: ['less-1']),
        ],
      ),
    );
    expect(saved.chapters.single.lessons, ['less-1']);
    expect(paths, [
      'GET /courses/cour-1/outline',
      'GET /courses/cour-1/blueprint',
      'PUT /courses/cour-1/outline',
    ]);
  });

  test('案例版本：清单、单个取回与写入路径', () async {
    final seen = <String>[];
    final client = MockClient((request) async {
      seen.add('${request.method} ${request.url.path}');
      final example = {
        'id': 'cour-1:storefront',
        'courseId': 'cour-1',
        'version': 'storefront',
        'label': '门店中心版',
        'workForm': '门店主页',
        'lessons': {
          'less-1': {
            'title': '做出城市地图',
            'fills': ['壳＝城市地图'],
          },
        },
      };
      if (request.method == 'GET' && request.url.path.endsWith('/cases')) {
        return http.Response(
          jsonEncode([example]),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      if (request.method == 'GET') {
        return http.Response(
          jsonEncode(example),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      return http.Response(
        jsonEncode(example),
        201,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });
    final api = CourseApi(
      client: client,
      baseUrl: 'http://api.test',
      tokenProvider: () async => 'admin-token',
    );

    final list = await api.listCases('cour-1');
    expect(list.single.version, 'storefront');
    final one = await api.getCase('cour-1', 'storefront');
    expect(one?.lessons['less-1']?.fills.single, '壳＝城市地图');
    await api.saveCase(
      'cour-1',
      'storefront',
      const Case(
        label: '门店中心版',
        workForm: '门店主页',
        lessons: {
          'less-1': CaseLesson(title: '做出城市地图', fills: ['壳＝城市地图']),
        },
      ),
    );
    expect(seen, [
      'GET /courses/cour-1/cases',
      'GET /courses/cour-1/cases/storefront',
      'PUT /courses/cour-1/cases/storefront',
    ]);
  });

  test('备课预览与教案：POST 带 example/scope，GET 带过滤查询', () async {
    late http.Request planCreate;
    late http.Request planList;
    late http.Request prompt;
    final client = MockClient((request) async {
      if (request.url.path.contains('/lesson-plans/preview/')) {
        prompt = request;
        return http.Response(
          jsonEncode({'system': 'sys', 'user': 'usr'}),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      if (request.method == 'POST') {
        planCreate = request;
        return http.Response(
          jsonEncode({
            'id': 'cour-1:storefront:all',
            'courseId': 'cour-1',
            'example': 'storefront',
            'scope': 'all',
            'lessons': [
              {
                'lessonId': 'less-1',
                'title': '做出城市地图',
                'scenes': ['打开 WorkBuddy'],
                'criteria': ['第一屏一致'],
                'checks': {'scenes': '1/1', 'criteria': '1/1'},
              },
            ],
          }),
          201,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      planList = request;
      return http.Response(jsonEncode([]), 200);
    });
    final api = CourseApi(
      client: client,
      baseUrl: 'http://api.test',
      tokenProvider: () async => 'admin-token',
    );

    final preview = await api.getPrepPreview(
      'cour-1',
      'storefront',
      'less-1',
    );
    expect(preview.user, 'usr');
    expect(
      prompt.url.path,
      '/courses/cour-1/lesson-plans/preview/storefront/less-1',
    );

    final plan = await api.createLessonPlan(
      'cour-1',
      example: 'storefront',
      scope: 'all',
    );
    expect(plan.lessons.single.checks.scenes, '1/1');
    expect(jsonDecode(planCreate.body), {
      'example': 'storefront',
      'scope': 'all',
    });
    expect(planCreate.headers['Authorization'], 'Bearer admin-token');

    await api.listLessonPlans('cour-1', example: 'storefront', scope: '第一章 为自己');
    expect(planList.url.path, '/courses/cour-1/lesson-plans');
    expect(planList.url.queryParameters, {
      'example': 'storefront',
      'scope': '第一章 为自己',
    });
  });

  test('课程与课时的上架字段解析并在更新时带回', () {
    final course = StudioCourse.fromJson({
      'id': 'cour-1',
      'title': '生产实习',
      'name': 'prod',
      'level': '大一',
      'description': '真实课题',
      'online': true,
    });
    expect(course.online, isTrue);
    expect(course.toJson()['online'], isTrue);

    final lesson = StudioLesson.fromJson({
      'title': '第一课',
      'id': 'less-1',
      'courseId': 'cour-1',
      'content': 'prod/l1/index.html',
      'status': 'published',
    });
    expect(lesson.status, 'published');
    expect(lesson.toJson()['status'], 'published');

    final draft = StudioLesson.fromJson({
      'title': '草稿课',
      'courseId': 'cour-1',
      'content': 'prod/l2/index.html',
    });
    expect(draft.status, 'draft');
  });

  test('兼容期读：新路由 404 时回退旧路由', () async {
    final paths = <String>[];
    final client = MockClient((request) async {
      paths.add('${request.method} ${request.url.path}');
      final p = request.url.path;
      if (p.contains('/sections') || p.contains('/rubrics') ||
          p.endsWith('/cases') || p.contains('/lesson-plans') ||
          p.endsWith('/outline')) {
        return http.Response(jsonEncode({'error': 'not found'}), 404);
      }
      if (p.endsWith('/scenes')) {
        return http.Response(
          jsonEncode([
            {
              'id': 'scen-1',
              'lessonId': 'less-1',
              'slug': 'open',
              'choices': [
                {'label': '继续', 'targetSceneId': 'scen-2'},
              ],
              'criteria': ['cri-1'],
            },
          ]),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      if (p.endsWith('/examples')) {
        return http.Response(
          jsonEncode([
            {
              'id': 'cour-1:storefront',
              'courseId': 'cour-1',
              'version': 'storefront',
              'label': '门店中心版',
              'workForm': '门店主页',
              'lessons': {},
            },
          ]),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      if (p.endsWith('/prompt/storefront/less-1')) {
        return http.Response(
          jsonEncode({'system': 'sys', 'user': 'usr'}),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      if (p.endsWith('/plans')) {
        return http.Response(jsonEncode([]), 200);
      }
      return http.Response(jsonEncode({'chapters': []}), 200,
          headers: {'content-type': 'application/json; charset=utf-8'});
    });
    final api = CourseApi(
      client: client,
      baseUrl: 'http://api.test',
      tokenProvider: () async => 'admin-token',
    );

    final sections = await api.listSections('less-1');
    expect(sections.single.choices.single.targetSectionId, 'scen-2');
    expect(sections.single.rubricIds, ['cri-1']);
    final cases = await api.listCases('cour-1');
    expect(cases.single.version, 'storefront');
    final preview = await api.getPrepPreview('cour-1', 'storefront', 'less-1');
    expect(preview.user, 'usr');
    expect(await api.listLessonPlans('cour-1'), isEmpty);
    expect(await api.getOutline('cour-1'), isNotNull);

    expect(paths, [
      'GET /lessons/less-1/sections',
      'GET /lessons/less-1/scenes',
      'GET /courses/cour-1/cases',
      'GET /courses/cour-1/examples',
      'GET /courses/cour-1/lesson-plans/preview/storefront/less-1',
      'GET /courses/cour-1/prompt/storefront/less-1',
      'GET /courses/cour-1/lesson-plans',
      'GET /courses/cour-1/plans',
      'GET /courses/cour-1/outline',
      'GET /courses/cour-1/blueprint',
    ]);
  });

  test('兼容期字段：旧字段解析出新模型（goal / outline / sectionId / rubricIds）', () {
    final course = StudioCourse.fromJson({
      'id': 'cour-1',
      'title': '课',
      'name': 'c',
      'level': '大一',
      'description': 'd',
      'requirement': {
        'cards': [
          {'content': '需求卡'},
        ],
      },
      'intent': {
        'cards': [
          {'content': '意图卡'},
        ],
      },
    });
    expect(course.goal.cards.map((c) => c.content), ['需求卡', '意图卡']);

    final lesson = StudioLesson.fromJson({
      'title': '课时',
      'courseId': 'cour-1',
      'content': 'c/l/index.html',
      'requirement': {'content': '课时需求'},
      'intent': {'content': '课时意图'},
      'blueprint': {
        'scenes': ['环节一'],
        'criteria': ['细则一'],
      },
    });
    expect(lesson.goal.cards.map((c) => c.content), ['课时需求', '课时意图']);
    expect(lesson.outline?.scenes, ['环节一']);

    final section = Section.fromJson({
      'id': 'scen-1',
      'lessonId': 'less-1',
      'slug': 'open',
      'choices': [
        {'label': '继续', 'targetSceneId': 'scen-2'},
      ],
      'criteria': ['cri-1'],
    });
    expect(section.choices.single.targetSectionId, 'scen-2');
    expect(section.rubricIds, ['cri-1']);

    final rubric = Rubric.fromJson({
      'id': 'cri-1',
      'lessonId': 'less-1',
      'sceneId': 'scen-1',
      'title': '细则',
      'description': '判定',
    });
    expect(rubric.sectionId, 'scen-1');
    expect(rubric.points, isNull);
  });
}
