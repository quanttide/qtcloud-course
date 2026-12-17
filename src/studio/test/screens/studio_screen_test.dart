import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quanttide_course/quanttide_course.dart' as qc;
import 'package:qtcloud_course_studio/screens/studio_screen.dart';
import 'package:qtcloud_course_studio/services/course_api.dart';
import 'package:qtcloud_course_studio/theme/studio_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeCourseRepository implements CourseRepository {
  final courses = <qc.Course>[];
  final lessons = <qc.Lesson>[];
  final scenes = <qc.Scene>[];
  final criteria = <qc.Criterion>[];
  bool failSceneSave = false;
  int _nextCourse = 2;
  int _nextLesson = 2;
  int _nextScene = 2;
  int _nextCriterion = 2;

  void seed() {
    courses.add(
      qc.Course(
        id: 'cour-1',
        title: '生产实习',
        name: 'prod',
        level: '职业',
        description: '真实课题',
      ),
    );
    lessons.add(
      const qc.Lesson(
        title: '第一课',
        id: 'less-1',
        courseId: 'cour-1',
        content: 'prod/l1/index.html',
      ),
    );
    scenes.add(
      const qc.Scene(
        id: 'scene-1',
        lessonId: 'less-1',
        title: '开场',
        slug: 'open',
        body: '正文',
        choices: [],
        sortOrder: 1,
      ),
    );
    criteria.add(
      const qc.Criterion(
        id: 'cri-1',
        lessonId: 'less-1',
        title: '完成第一课',
        description: '做完场景',
      ),
    );
  }

  @override
  Future<List<qc.Course>> listCourses() async => List.of(courses);

  @override
  Future<qc.Course> createCourse(qc.Course course) async {
    final created = qc.Course(
      id: 'cour-${_nextCourse++}',
      title: course.title,
      name: course.name,
      level: course.level,
      description: course.description,
    );
    courses.add(created);
    return created;
  }

  @override
  Future<qc.Course> updateCourse(qc.Course course) async {
    final index = courses.indexWhere((item) => item.id == course.id);
    courses[index] = course;
    return course;
  }

  @override
  Future<void> deleteCourse(String id) async {
    courses.removeWhere((item) => item.id == id);
  }

  @override
  Future<List<qc.Lesson>> listAllLessons() async => List.of(lessons);

  @override
  Future<List<qc.Lesson>> listLessons(String courseId) async =>
      lessons.where((item) => item.courseId == courseId).toList();

  @override
  Future<qc.Lesson> createLesson(qc.Lesson lesson) async {
    final created = qc.Lesson(
      title: lesson.title,
      id: 'less-${_nextLesson++}',
      courseId: lesson.courseId,
      content: lesson.content,
    );
    lessons.add(created);
    return created;
  }

  @override
  Future<qc.Lesson> updateLesson(qc.Lesson lesson) async {
    final index = lessons.indexWhere((item) => item.id == lesson.id);
    lessons[index] = lesson;
    return lesson;
  }

  @override
  Future<void> deleteLesson(String id) async {
    lessons.removeWhere((item) => item.id == id);
  }

  @override
  Future<List<qc.Scene>> listScenes(String lessonId) async =>
      scenes.where((item) => item.lessonId == lessonId).toList();

  @override
  Future<qc.Scene> createScene(qc.Scene scene) async {
    final id = 'scene-${_nextScene++}';
    final created = qc.Scene(
      id: id,
      lessonId: scene.lessonId,
      title: scene.title,
      slug: scene.slug.isEmpty ? 'slug-$id' : scene.slug,
      videoUrl: scene.videoUrl,
      body: scene.body,
      sortOrder: scene.sortOrder,
      steps: scene.steps,
      verifyTip: scene.verifyTip,
      fallback: scene.fallback,
      choices: scene.choices,
      criteria: scene.criteria,
    );
    scenes.add(created);
    return created;
  }

  @override
  Future<qc.Scene> updateScene(qc.Scene scene) async {
    if (failSceneSave) throw Exception('保存失败，接口 500');
    final index = scenes.indexWhere((item) => item.id == scene.id);
    scenes[index] = scene;
    return scene;
  }

  @override
  Future<void> deleteScene(String id) async {
    scenes.removeWhere((item) => item.id == id);
  }

  @override
  Future<List<qc.Criterion>> listCriteria(String lessonId) async =>
      criteria.where((item) => item.lessonId == lessonId).toList();

  @override
  Future<qc.Criterion> createCriterion(qc.Criterion criterion) async {
    final created = qc.Criterion(
      id: 'cri-${_nextCriterion++}',
      lessonId: criterion.lessonId,
      sceneId: criterion.sceneId,
      title: criterion.title,
      description: criterion.description,
    );
    criteria.add(created);
    return created;
  }

  @override
  Future<qc.Criterion> updateCriterion(qc.Criterion criterion) async {
    final index = criteria.indexWhere((item) => item.id == criterion.id);
    criteria[index] = criterion;
    return criterion;
  }

  @override
  Future<void> deleteCriterion(String id) async {
    criteria.removeWhere((item) => item.id == id);
  }
}

Future<void> pumpStudio(
  WidgetTester tester,
  FakeCourseRepository repository, {
  Size size = const Size(1440, 1000),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  await tester.pumpWidget(
    MaterialApp(
      theme: buildStudioTheme(),
      home: StudioScreen(repository: repository),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> selectCourseAndLesson(WidgetTester tester) async {
  await tester.tap(find.text('生产实习'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('第一课').first);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('课程首页展示编辑式课程列表，进入课程详情与课时工作区', (tester) async {
    final repository = FakeCourseRepository()..seed();
    await pumpStudio(tester, repository);

    expect(find.text('WORKSPACE / COURSES'), findsOneWidget);
    expect(find.text('COURSE / 01'), findsOneWidget);
    expect(find.text('生产实习'), findsOneWidget);
    expect(find.text('1 课时 →'), findsOneWidget);

    // 进入课程详情：先呈现标题区与课时目录，而非直接展示输入框
    await tester.tap(find.text('生产实习'));
    await tester.pumpAndSettle();
    expect(find.text('课时目录'), findsOneWidget);
    expect(find.text('编辑课程信息'), findsOneWidget);
    expect(find.byKey(const ValueKey('course-title')), findsNothing);

    // 进入课时工作区：从右侧课时目录点击进入，三段式展示
    await tester.tap(find.text('第一课').last);
    await tester.pumpAndSettle();
    expect(find.text('学习场景 (1)'), findsOneWidget);
    expect(find.text('验收标准 (1)'), findsOneWidget);
    expect(find.text('开场'), findsOneWidget);
    expect(find.text('完成第一课'), findsOneWidget);
  });

  testWidgets('课程首页搜索过滤与空态', (tester) async {
    final repository = FakeCourseRepository()..seed();
    await pumpStudio(tester, repository);

    await tester.enterText(find.byKey(const ValueKey('course-search')), '不存在');
    await tester.pumpAndSettle();
    expect(find.text('没有匹配的课程'), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('course-search')), 'prod');
    await tester.pumpAndSettle();
    expect(find.text('生产实习'), findsOneWidget);
  });

  testWidgets('新建课程并写回服务端，进入新课程详情', (tester) async {
    final repository = FakeCourseRepository()..seed();
    await pumpStudio(tester, repository);

    await tester.tap(find.text('创建课程'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('course-title')), '数据分析');
    await tester.enterText(
      find.byKey(const ValueKey('course-name')),
      'data-analysis',
    );
    await tester.enterText(
      find.byKey(const ValueKey('course-description')),
      '数据处理',
    );
    await tester.tap(find.text('保存课程'));
    await tester.pumpAndSettle();

    expect(repository.courses.any((c) => c.title == '数据分析'), isTrue);
    expect(find.text('课时目录'), findsOneWidget);
    expect(find.text('数据分析'), findsWidgets);
  });

  testWidgets('课程详情点击编辑课程信息后修改并保存，回到展示态', (tester) async {
    final repository = FakeCourseRepository()..seed();
    await pumpStudio(tester, repository);

    await tester.tap(find.text('生产实习'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('编辑课程信息'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('course-title')),
      '生产实习（改）',
    );
    await tester.tap(find.text('保存课程'));
    await tester.pumpAndSettle();

    expect(repository.courses.first.title, '生产实习（改）');
    expect(find.text('课时目录'), findsOneWidget);
  });

  testWidgets('新建课时并自动进入课时工作区', (tester) async {
    final repository = FakeCourseRepository()..seed();
    await pumpStudio(tester, repository);

    await tester.tap(find.text('生产实习'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('新建课时').last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('new-lesson-title')),
      '第二课',
    );
    await tester.enterText(
      find.byKey(const ValueKey('new-lesson-content')),
      'prod/l2/index.html',
    );
    await tester.tap(find.text('保存课时'));
    await tester.pumpAndSettle();

    expect(repository.lessons.length, 2);
    expect(find.text('第二课'), findsWidgets);
    expect(find.text('学习场景 (0)'), findsOneWidget);
  });

  testWidgets('新建、编辑与删除场景与验收标准', (tester) async {
    final repository = FakeCourseRepository()..seed();
    await pumpStudio(tester, repository);
    await selectCourseAndLesson(tester);

    // 新建场景
    await tester.tap(find.text('新建场景'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('scene-title')), '新场景');
    await tester.enterText(find.byKey(const ValueKey('scene-body')), '新正文');
    await tester.tap(find.text('保存场景'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(repository.scenes.length, 2);
    expect(find.text('新场景'), findsOneWidget);

    // 编辑场景
    await tester.ensureVisible(find.text('编辑').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('编辑').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('scene-title')), '改后的场景');
    await tester.tap(find.text('保存场景'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(repository.scenes.any((s) => s.title == '改后的场景'), isTrue);

    // 新建验收标准
    await tester.ensureVisible(find.text('新建验收标准'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('新建验收标准'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('criterion-title')),
      '新标准',
    );
    await tester.enterText(
      find.byKey(const ValueKey('criterion-description')),
      '新判定规则',
    );
    await tester.tap(find.text('保存验收标准'));
    await tester.pumpAndSettle();
    expect(repository.criteria.length, 2);
    expect(find.text('新标准'), findsOneWidget);

    // 删除场景（带确认）
    await tester.ensureVisible(find.text('删除').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('删除').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('确认删除'));
    await tester.pumpAndSettle();
    expect(repository.scenes.length, 1);
  });

  testWidgets('场景编辑器分五组字段，验收关联用多选', (tester) async {
    final repository = FakeCourseRepository()..seed();
    await pumpStudio(tester, repository);
    await selectCourseAndLesson(tester);

    await tester.tap(find.text('新建场景'));
    await tester.pumpAndSettle();
    for (final section in ['基本信息', '学习内容', '学习过程', '学习支持', '验收关联']) {
      expect(find.text(section), findsOneWidget);
    }
    expect(find.text('已关联 0 项'), findsOneWidget);

    await tester.ensureVisible(
      find.byKey(const ValueKey('scene-criterion-cri-1')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('scene-criterion-cri-1')));
    await tester.pumpAndSettle();
    expect(find.text('已关联 1 项'), findsOneWidget);
  });

  testWidgets('场景有未保存修改时切换/取消先提示', (tester) async {
    final repository = FakeCourseRepository()..seed();
    await pumpStudio(tester, repository);
    await selectCourseAndLesson(tester);

    await tester.tap(find.text('编辑').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('scene-title')), '草稿');
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();

    expect(find.text('有未保存的修改'), findsOneWidget);
    await tester.tap(find.text('留在此处'));
    await tester.pumpAndSettle();
    expect(find.text('编辑场景 / 开场'), findsOneWidget);

    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('丢弃修改继续'));
    await tester.pumpAndSettle();
    expect(find.text('学习场景 (1)'), findsOneWidget);
    expect(repository.scenes.first.title, '开场');
  });

  testWidgets('场景保存失败保留输入并留在工作区', (tester) async {
    final repository = FakeCourseRepository()..seed();
    repository.failSceneSave = true;
    await pumpStudio(tester, repository);
    await selectCourseAndLesson(tester);

    await tester.tap(find.text('编辑').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('scene-title')), '改不动');
    await tester.tap(find.text('保存场景'));
    await tester.pumpAndSettle();

    expect(find.textContaining('保存失败'), findsOneWidget);
    expect(find.text('改不动'), findsOneWidget);
    expect(find.text('保存场景'), findsOneWidget);
  });

  testWidgets('验收标准移动归属只改归属', (tester) async {
    final repository = FakeCourseRepository()..seed();
    await pumpStudio(tester, repository);
    await selectCourseAndLesson(tester);

    await tester.ensureVisible(find.text('移动归属'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('移动归属'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('criterion-move-target')));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('场景：开场').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('保存归属'));
    await tester.pumpAndSettle();

    final moved = repository.criteria.first;
    expect(moved.sceneId, 'scene-1');
    expect(moved.id, 'cri-1');
  });

  testWidgets('删除课程确认写明级联影响，确认后返回课程首页', (tester) async {
    final repository = FakeCourseRepository()..seed();
    await pumpStudio(tester, repository);

    await tester.tap(find.text('生产实习'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('删除课程'));
    await tester.pumpAndSettle();

    expect(find.textContaining('将连同该课程下的全部课时'), findsOneWidget);
    expect(find.textContaining('删除后不可恢复'), findsOneWidget);
    await tester.tap(find.text('确认删除'));
    await tester.pumpAndSettle();

    expect(repository.courses, isEmpty);
    expect(find.text('还没有课程'), findsOneWidget);
  });

  testWidgets('顶栏刷新保留当前课程与课时位置', (tester) async {
    final repository = FakeCourseRepository()..seed();
    await pumpStudio(tester, repository);
    await selectCourseAndLesson(tester);

    expect(find.text('学习场景 (1)'), findsOneWidget);
    await tester.tap(find.byTooltip('刷新'));
    await tester.pumpAndSettle();

    expect(find.text('学习场景 (1)'), findsOneWidget);
    expect(find.text('开场'), findsOneWidget);
  });

  testWidgets('窄窗：课程内左栏折叠为抽屉，选课时自动关闭且主区可见当前位置', (tester) async {
    final repository = FakeCourseRepository()..seed();
    await pumpStudio(tester, repository, size: const Size(900, 900));

    // 课程首页不显示抽屉入口，直接展示课程列表
    expect(find.byTooltip('打开导航'), findsNothing);
    expect(find.text('创建课程'), findsOneWidget);

    await tester.tap(find.text('生产实习'));
    await tester.pumpAndSettle();

    // 进入课程后左栏折叠为抽屉，顶栏出现打开导航入口（主区课时目录保留 1 个新建课时）
    expect(find.byTooltip('打开导航'), findsOneWidget);
    expect(find.text('新建课时'), findsOneWidget);

    await tester.tap(find.byTooltip('打开导航'));
    await tester.pumpAndSettle();
    expect(find.text('新建课时'), findsNWidgets(2));
    await tester.tap(find.text('第一课').last);
    await tester.pumpAndSettle();

    // 抽屉关闭，主区进入课时工作区且标题处能看到当前课程与课时
    expect(find.text('新建课时'), findsNothing);
    expect(find.text('学习场景 (1)'), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('main-breadcrumb'))).data,
      '生产实习 / 第一课',
    );
  });

  testWidgets('窄窗 600px：课程首页、课程详情、课时工作区与场景编辑器均无溢出', (tester) async {
    final repository = FakeCourseRepository()..seed();
    await pumpStudio(tester, repository, size: const Size(600, 900));

    expect(find.text('课程工作室'), findsOneWidget);
    await tester.tap(find.text('生产实习'));
    await tester.pumpAndSettle();
    expect(find.text('课时目录'), findsOneWidget);

    await tester.tap(find.text('第一课'));
    await tester.pumpAndSettle();
    expect(find.text('学习场景 (1)'), findsOneWidget);

    await tester.tap(find.text('新建场景'));
    await tester.pumpAndSettle();
    expect(find.text('基本信息'), findsOneWidget);
  });

  testWidgets('场景编辑器校验：标题为空、分支半填、救援方案未填完整均就地报错', (tester) async {
    final repository = FakeCourseRepository()..seed();
    await pumpStudio(tester, repository);
    await selectCourseAndLesson(tester);

    await tester.tap(find.text('新建场景'));
    await tester.pumpAndSettle();

    // 标题为空
    await tester.tap(find.text('保存场景'));
    await tester.pumpAndSettle();
    expect(find.text('场景标题不能为空'), findsOneWidget);

    // 分支只填一半
    await tester.enterText(find.byKey(const ValueKey('scene-title')), '测试场景');
    await tester.ensureVisible(find.text('添加分支'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('添加分支'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, '分支标签'), '继续');
    await tester.tap(find.text('保存场景'));
    await tester.pumpAndSettle();
    expect(find.text('分支选项的标签与跳转场景 ID 都要填写'), findsOneWidget);

    // 启用救援方案但未填完整
    await tester.enterText(
      find.widgetWithText(TextField, '跳转场景 ID'),
      'scene-1',
    );
    await tester.ensureVisible(find.text('启用救援方案'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('启用救援方案'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('保存场景'));
    await tester.pumpAndSettle();
    expect(find.text('启用救援方案时，卡住的情形与处置办法都要填写'), findsOneWidget);
  });

  testWidgets('登录页展示居中卡片与空字段校验', (tester) async {
    final repository = FakeCourseRepository()..seed();
    await pumpStudio(tester, repository);

    await tester.tap(find.text('管理员登录'));
    await tester.pumpAndSettle();

    expect(find.text('量潮课程云 Studio'), findsOneWidget);
    expect(find.text('修改课程内容需要管理员账号；只读浏览不需要登录。'), findsOneWidget);
    await tester.tap(find.text('登录'));
    await tester.pumpAndSettle();
    expect(find.text('请输入账号与密码'), findsOneWidget);
  });
}
