import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quanttide_course/quanttide_course.dart' as qc;
import 'package:qtcloud_course_studio/models/studio_models.dart';
import 'package:qtcloud_course_studio/screens/studio_screen.dart';
import 'package:qtcloud_course_studio/services/course_api.dart';
import 'package:qtcloud_course_studio/theme/studio_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeCourseRepository implements CourseRepository {
  final levels = <CourseLevel>[
    const CourseLevel(key: '大一', sortOrder: 1),
    const CourseLevel(key: '大二', sortOrder: 2),
    const CourseLevel(key: '大三', sortOrder: 3),
    const CourseLevel(key: '大四', sortOrder: 4),
    const CourseLevel(key: '研一', label: '研究生一年级', sortOrder: 5),
    const CourseLevel(key: '研二', sortOrder: 6),
  ];
  final courses = <StudioCourse>[];
  final lessons = <StudioLesson>[];
  final scenes = <qc.Scene>[];
  final criteria = <qc.Criterion>[];
  CourseBlueprint? blueprint;
  final examples = <CourseExample>[];
  final plans = <Plan>[];
  bool failSceneSave = false;
  int _nextCourse = 2;
  int _nextLesson = 2;
  int _nextScene = 2;
  int _nextCriterion = 2;

  void seed() {
    courses.add(
      StudioCourse(
        id: 'cour-1',
        title: '生产实习',
        name: 'prod',
        level: '大一',
        description: '真实课题',
      ),
    );
    lessons.add(
      const StudioLesson(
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
  Future<List<CourseLevel>> listLevels() async => List.of(levels);

  @override
  Future<List<StudioCourse>> listCourses() async => List.of(courses);

  @override
  Future<StudioCourse> createCourse(StudioCourse course) async {
    final created = StudioCourse(
      id: 'cour-${_nextCourse++}',
      title: course.title,
      name: course.name,
      level: course.level,
      description: course.description,
      online: course.online,
      requirement: course.requirement,
      intent: course.intent,
    );
    courses.add(created);
    return created;
  }

  @override
  Future<StudioCourse> updateCourse(StudioCourse course) async {
    final index = courses.indexWhere((item) => item.id == course.id);
    courses[index] = course;
    return course;
  }

  @override
  Future<void> deleteCourse(String id) async {
    courses.removeWhere((item) => item.id == id);
  }

  @override
  Future<List<StudioLesson>> listAllLessons() async => List.of(lessons);

  @override
  Future<List<StudioLesson>> listLessons(String courseId) async =>
      lessons.where((item) => item.courseId == courseId).toList();

  @override
  Future<StudioLesson> createLesson(StudioLesson lesson) async {
    final created = StudioLesson(
      title: lesson.title,
      id: 'less-${_nextLesson++}',
      courseId: lesson.courseId,
      content: lesson.content,
      status: lesson.status,
      requirement: lesson.requirement,
      intent: lesson.intent,
      blueprint: lesson.blueprint,
    );
    lessons.add(created);
    return created;
  }

  @override
  Future<StudioLesson> updateLesson(StudioLesson lesson) async {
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

  @override
  Future<CourseBlueprint?> getCourseBlueprint(String courseId) async =>
      blueprint;

  @override
  Future<CourseBlueprint> saveCourseBlueprint(
    String courseId,
    CourseBlueprint blueprint,
  ) async {
    final saved = CourseBlueprint(id: courseId, chapters: blueprint.chapters);
    this.blueprint = saved;
    return saved;
  }

  @override
  Future<List<CourseExample>> listExamples(String courseId) async =>
      List.of(examples);

  @override
  Future<CourseExample?> getExample(String courseId, String version) async {
    for (final example in examples) {
      if (example.version == version) return example;
    }
    return null;
  }

  @override
  Future<CourseExample> saveExample(
    String courseId,
    String version,
    CourseExample example,
  ) async {
    final saved = CourseExample(
      id: '$courseId:$version',
      courseId: courseId,
      version: version,
      label: example.label,
      workForm: example.workForm,
      lessons: example.lessons,
    );
    final index = examples.indexWhere((item) => item.version == version);
    if (index >= 0) {
      examples[index] = saved;
    } else {
      examples.add(saved);
    }
    return saved;
  }

  @override
  Future<PromptPreview> getPromptPreview(
    String courseId,
    String example,
    String lessonId,
  ) async => PromptPreview(system: '系统提示词', user: '用户提示词 $example $lessonId');

  @override
  Future<List<Plan>> listPlans(
    String courseId, {
    String? example,
    String? scope,
  }) async => plans
      .where(
        (item) =>
            (example == null || example.isEmpty || item.example == example) &&
            (scope == null || scope.isEmpty || item.scope == scope),
      )
      .toList();

  @override
  Future<Plan> createPlan(
    String courseId, {
    required String example,
    required String scope,
  }) async {
    final lesson = lessons.firstWhere((item) => item.courseId == courseId);
    final plan = Plan(
      id: '$courseId:$example:$scope',
      courseId: courseId,
      example: example,
      scope: scope,
      lessons: [
        PlanLesson(
          lessonId: lesson.id ?? '',
          title: lesson.title,
          scenes: const ['生成场景'],
          criteria: const ['生成验收'],
          checks: const PlanChecks(scenes: '1/1', criteria: '1/1'),
        ),
      ],
    );
    final index = plans.indexWhere((item) => item.id == plan.id);
    if (index >= 0) {
      plans[index] = plan;
    } else {
      plans.add(plan);
    }
    return plan;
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

Future<void> openSceneView(WidgetTester tester, {int index = 0}) async {
  final viewButtons = find.text('查看');
  await tester.ensureVisible(viewButtons.at(index));
  await tester.pumpAndSettle();
  await tester.tap(viewButtons.at(index));
  await tester.pumpAndSettle();
}

Future<void> openSceneEditorFromView(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('scene-view-edit')));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('课程首页展示编辑式课程列表，进入课程详情与课时工作区', (tester) async {
    final repository = FakeCourseRepository()..seed();
    await pumpStudio(tester, repository);

    expect(find.text('课程'), findsOneWidget);
    expect(find.text('课程 / 01'), findsOneWidget);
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
    expect(find.text('场景 (1)'), findsOneWidget);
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
    expect(repository.courses.last.level, '大一');
    expect(find.text('课时目录'), findsOneWidget);
    expect(find.text('数据分析'), findsWidgets);
  });

  testWidgets('课程编辑的学年下拉来自后台字典，显示 label ?? key', (tester) async {
    final repository = FakeCourseRepository()..seed();
    await pumpStudio(tester, repository);

    await tester.tap(find.text('创建课程'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    expect(find.text('研究生一年级'), findsWidgets);
    await tester.tap(find.text('研究生一年级').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('course-title')), '高级微观');
    await tester.enterText(find.byKey(const ValueKey('course-name')), 'advanced-micro');
    await tester.tap(find.text('保存课程'));
    await tester.pumpAndSettle();

    expect(repository.courses.last.level, '研一');
    expect(find.text('学年 研究生一年级'), findsOneWidget);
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
    expect(find.text('场景 (0)'), findsOneWidget);
  });

  testWidgets('新建、展示、编辑与删除场景与验收标准', (tester) async {
    final repository = FakeCourseRepository()..seed();
    await pumpStudio(tester, repository);
    await selectCourseAndLesson(tester);

    // 新建场景：分区编辑器，标题在基本信息，正文在学习内容
    await tester.tap(find.text('新建场景'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('scene-title')), '新场景');
    await tester.tap(find.byKey(const ValueKey('scene-tab-1')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('scene-body')), '新正文');
    await tester.tap(find.text('保存场景'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(repository.scenes.length, 2);

    // 保存后进入场景展示页
    expect(find.byKey(const ValueKey('scene-view-title')), findsOneWidget);
    expect(find.text('新场景'), findsOneWidget);
    expect(find.text('新正文'), findsOneWidget);

    // 从展示页进入编辑
    await openSceneEditorFromView(tester);
    await tester.enterText(find.byKey(const ValueKey('scene-title')), '改后的场景');
    await tester.tap(find.text('保存场景'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(repository.scenes.any((s) => s.title == '改后的场景'), isTrue);
    expect(find.text('改后的场景'), findsOneWidget);

    // 返回课时工作区，新建验收标准
    await tester.tap(find.byKey(const ValueKey('scene-view-back')));
    await tester.pumpAndSettle();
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

    // 从场景展示页删除场景（带确认）
    await openSceneView(tester);
    await tester.tap(find.byKey(const ValueKey('scene-view-delete')));
    await tester.pumpAndSettle();
    expect(find.textContaining('「学习过程」'), findsOneWidget);
    await tester.tap(find.text('确认删除'));
    await tester.pumpAndSettle();
    expect(repository.scenes.length, 1);
    expect(find.text('场景 (1)'), findsOneWidget);
  });

  testWidgets('场景编辑器分五组字段，分区切换保留输入并验收关联多选', (tester) async {
    final repository = FakeCourseRepository()..seed();
    await pumpStudio(tester, repository);
    await selectCourseAndLesson(tester);

    await tester.tap(find.text('新建场景'));
    await tester.pumpAndSettle();
    for (final section in ['基本信息', '学习内容', '学习过程', '学习支持', '验收关联']) {
      expect(find.text(section), findsOneWidget);
    }
    expect(find.byKey(const ValueKey('scene-title')), findsOneWidget);
    expect(find.byKey(const ValueKey('scene-body')), findsNothing);
    expect(find.text('已关联 0 项'), findsNothing);

    await tester.enterText(find.byKey(const ValueKey('scene-title')), '分区场景');
    await tester.pumpAndSettle();
    expect(find.text('未保存修改'), findsOneWidget);

    // 学习内容
    await tester.tap(find.byKey(const ValueKey('scene-tab-1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('scene-body')), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('scene-body')), '分区正文');

    // 学习过程
    await tester.tap(find.byKey(const ValueKey('scene-tab-2')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('添加步骤'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, '步骤内容'), '第一步');

    // 验收关联
    await tester.tap(find.byKey(const ValueKey('scene-tab-4')));
    await tester.pumpAndSettle();
    expect(find.text('已关联 0 项'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('scene-criterion-cri-1')));
    await tester.pumpAndSettle();
    expect(find.text('已关联 1 项'), findsOneWidget);

    // 切回基本信息，输入未丢，统一一次保存
    await tester.tap(find.byKey(const ValueKey('scene-tab-0')));
    await tester.pumpAndSettle();
    final titleField = tester.widget<TextField>(
      find.byKey(const ValueKey('scene-title')),
    );
    expect(titleField.controller?.text, '分区场景');
    await tester.tap(find.text('保存场景'));
    await tester.pumpAndSettle();

    expect(repository.scenes.length, 2);
    final saved = repository.scenes.last;
    expect(saved.body, '分区正文');
    expect(saved.steps.single.content, '第一步');
    expect(saved.criteria, ['cri-1']);
  });

  testWidgets('场景有未保存修改时切换分区保留输入，取消先提示', (tester) async {
    final repository = FakeCourseRepository()..seed();
    await pumpStudio(tester, repository);
    await selectCourseAndLesson(tester);

    await openSceneView(tester);
    await openSceneEditorFromView(tester);
    await tester.enterText(find.byKey(const ValueKey('scene-title')), '草稿');
    await tester.pumpAndSettle();
    expect(find.text('未保存修改'), findsOneWidget);

    // 分区切换不是保存事务，不提示且保留输入
    await tester.tap(find.byKey(const ValueKey('scene-tab-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('scene-tab-0')));
    await tester.pumpAndSettle();
    final titleField = tester.widget<TextField>(
      find.byKey(const ValueKey('scene-title')),
    );
    expect(titleField.controller?.text, '草稿');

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
    // 回到场景展示页
    expect(find.byKey(const ValueKey('scene-view-title')), findsOneWidget);
    expect(repository.scenes.first.title, '开场');
  });

  testWidgets('场景保存失败保留输入并留在工作区', (tester) async {
    final repository = FakeCourseRepository()..seed();
    repository.failSceneSave = true;
    await pumpStudio(tester, repository);
    await selectCourseAndLesson(tester);

    await openSceneView(tester);
    await openSceneEditorFromView(tester);
    await tester.enterText(find.byKey(const ValueKey('scene-title')), '改不动');
    await tester.tap(find.text('保存场景'));
    await tester.pumpAndSettle();

    expect(find.textContaining('保存失败'), findsOneWidget);
    final titleField = tester.widget<TextField>(
      find.byKey(const ValueKey('scene-title')),
    );
    expect(titleField.controller?.text, '改不动');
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
    expect(find.textContaining('移动只改归属，不改标准 ID 与已有引用'), findsOneWidget);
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

    expect(find.text('场景 (1)'), findsOneWidget);
    await tester.tap(find.byTooltip('刷新'));
    await tester.pumpAndSettle();

    expect(find.text('场景 (1)'), findsOneWidget);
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
    expect(find.text('场景 (1)'), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('main-breadcrumb'))).data,
      '生产实习 / 第一课',
    );
  });

  testWidgets('窄窗 600px：课程首页、课程详情、课时工作区与场景编辑器均无溢出', (tester) async {
    final repository = FakeCourseRepository()..seed();
    await pumpStudio(tester, repository, size: const Size(600, 900));

    expect(find.text('课程'), findsOneWidget);
    await tester.tap(find.text('生产实习'));
    await tester.pumpAndSettle();
    expect(find.text('课时目录'), findsOneWidget);

    await tester.tap(find.text('第一课'));
    await tester.pumpAndSettle();
    expect(find.text('场景 (1)'), findsOneWidget);

    await tester.tap(find.text('新建场景'));
    await tester.pumpAndSettle();
    expect(find.text('基本信息'), findsOneWidget);

    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    await openSceneView(tester);
    expect(find.byKey(const ValueKey('scene-view-title')), findsOneWidget);
  });

  testWidgets('场景编辑器校验：标题为空、分支半填、救援方案未填完整均就地报错', (tester) async {
    final repository = FakeCourseRepository()..seed();
    await pumpStudio(tester, repository);
    await selectCourseAndLesson(tester);

    await tester.tap(find.text('新建场景'));
    await tester.pumpAndSettle();

    // 标题为空（校验失败自动留在基本信息分区）
    await tester.tap(find.text('保存场景'));
    await tester.pumpAndSettle();
    expect(find.text('场景标题不能为空'), findsOneWidget);
    expect(find.byKey(const ValueKey('scene-title')), findsOneWidget);

    // 分支只填一半（切到学习过程分区）
    await tester.enterText(find.byKey(const ValueKey('scene-title')), '测试场景');
    await tester.tap(find.byKey(const ValueKey('scene-tab-2')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('添加分支'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, '分支标签'), '继续');
    await tester.tap(find.text('保存场景'));
    await tester.pumpAndSettle();
    expect(find.text('分支选项的标签与跳转场景 ID 都要填写'), findsOneWidget);

    // 启用救援方案但未填完整（切到学习支持分区）
    await tester.enterText(
      find.widgetWithText(TextField, '跳转场景 ID'),
      'scene-1',
    );
    await tester.tap(find.byKey(const ValueKey('scene-tab-3')));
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

  testWidgets('课程需求与意图：展示卡片并在编辑课程时保存', (tester) async {
    final repository = FakeCourseRepository()..seed();
    repository.courses[0] = const StudioCourse(
      id: 'cour-1',
      title: '生产实习',
      name: 'prod',
      level: '大一',
      description: '真实课题',
      requirement: [TeachingCard(title: '现场问题', content: '需求正文')],
      intent: [TeachingCard(content: '意图正文')],
    );
    await pumpStudio(tester, repository);
    await tester.tap(find.text('生产实习'));
    await tester.pumpAndSettle();

    expect(find.text('课程需求'), findsOneWidget);
    expect(find.text('课程意图'), findsOneWidget);
    expect(find.text('现场问题'), findsOneWidget);
    expect(find.text('意图正文'), findsOneWidget);

    await tester.tap(find.text('编辑课程信息'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('requirement-card-0-content')),
      '更新后的需求',
    );
    await tester.ensureVisible(find.byKey(const ValueKey('intent-add-card')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('intent-add-card')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('intent-card-1-content')),
      '新增意图',
    );
    await tester.ensureVisible(find.text('保存课程'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('保存课程'));
    await tester.pumpAndSettle();

    expect(repository.courses.first.requirement.single.content, '更新后的需求');
    expect(repository.courses.first.intent.last.content, '新增意图');
  });

  testWidgets('课时教学层随课时保存，并可预览提示词', (tester) async {
    final repository = FakeCourseRepository()..seed();
    repository.examples.add(
      const CourseExample(
        id: 'cour-1:storefront',
        courseId: 'cour-1',
        version: 'storefront',
        label: '门店中心版',
        workForm: '门店主页',
      ),
    );
    await pumpStudio(tester, repository);
    await selectCourseAndLesson(tester);

    // 课时工作区默认展示态，不直接展示输入框
    expect(find.byKey(const ValueKey('lesson-title')), findsNothing);
    expect(find.text('教学层'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('lesson-edit-button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('lesson-title')), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('lesson-requirement-content')),
      '课时需求正文',
    );
    await tester.ensureVisible(
      find.byKey(const ValueKey('lesson-blueprint-scenes')),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('lesson-blueprint-scenes')),
      '场景A\n场景B',
    );
    await tester.ensureVisible(find.text('保存课时'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('保存课时'));
    await tester.pumpAndSettle();

    final saved = repository.lessons.first;
    expect(saved.requirement?.content, '课时需求正文');
    expect(saved.blueprint?.scenes, ['场景A', '场景B']);
    // 保存后回到展示态，教学层直接可见
    expect(find.byKey(const ValueKey('lesson-title')), findsNothing);
    expect(find.text('课时需求正文'), findsOneWidget);

    await tester.ensureVisible(
      find.byKey(const ValueKey('lesson-preview-prompt')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('lesson-preview-prompt')));
    await tester.pumpAndSettle();
    expect(find.text('提示词预览'), findsOneWidget);
    expect(find.text('用户提示词 storefront less-1'), findsOneWidget);
  });

  testWidgets('场景展示页完整呈现场景内容，并可从展示页进入编辑', (tester) async {
    final repository = FakeCourseRepository()..seed();
    repository.scenes[0] = const qc.Scene(
      id: 'scene-1',
      lessonId: 'less-1',
      title: '开场',
      slug: 'open',
      body: '场景正文',
      sortOrder: 1,
      steps: [qc.Step(order: 1, content: '第一步')],
      choices: [qc.Choice(label: '继续', targetSceneId: 'scene-2')],
      verifyTip: '确认完成',
      fallback: qc.Fallback(title: '卡住', description: '求助'),
      criteria: ['cri-1'],
    );
    repository.scenes.add(
      const qc.Scene(
        id: 'scene-2',
        lessonId: 'less-1',
        title: '第二幕',
        slug: 'second',
        sortOrder: 2,
      ),
    );
    await pumpStudio(tester, repository);
    await selectCourseAndLesson(tester);
    await openSceneView(tester);

    expect(find.text('基本信息'), findsOneWidget);
    expect(find.text('学习内容'), findsOneWidget);
    expect(find.text('学习过程'), findsOneWidget);
    expect(find.text('学习支持'), findsOneWidget);
    expect(find.text('验收关联'), findsOneWidget);
    expect(find.text('场景正文'), findsOneWidget);
    expect(find.text('第一步'), findsOneWidget);
    expect(find.text('继续'), findsOneWidget);
    expect(find.textContaining('第二幕'), findsWidgets);
    expect(find.text('确认完成'), findsOneWidget);
    expect(find.text('卡住'), findsOneWidget);
    expect(find.text('求助'), findsOneWidget);
    expect(find.text('完成第一课'), findsOneWidget);
    expect(find.text('做完场景'), findsOneWidget);

    await openSceneEditorFromView(tester);
    expect(find.text('编辑场景 / 开场'), findsOneWidget);
    expect(find.byKey(const ValueKey('scene-tab-0')), findsOneWidget);
  });

  testWidgets('课程蓝图、例子版本与计划组装走新接口', (tester) async {
    final repository = FakeCourseRepository()..seed();
    await pumpStudio(tester, repository);
    await tester.tap(find.text('生产实习'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const ValueKey('edit-blueprint')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('edit-blueprint')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('add-chapter')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('chapter-0-name')), '第一章');
    await tester.tap(find.byKey(const ValueKey('chapter-0-add-lesson')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('第一课（less-1）').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('保存蓝图'));
    await tester.pumpAndSettle();
    expect(repository.blueprint?.chapters.single.lessons, ['less-1']);

    await tester.ensureVisible(find.byKey(const ValueKey('add-example')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('add-example')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('example-version')),
      'storefront',
    );
    await tester.enterText(
      find.byKey(const ValueKey('example-label')),
      '门店中心版',
    );
    await tester.ensureVisible(
      find.byKey(const ValueKey('example-less-1-fills')),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('example-less-1-fills')),
      '壳＝城市地图',
    );
    await tester.tap(find.text('保存例子'));
    await tester.pumpAndSettle();
    expect(repository.examples.single.version, 'storefront');

    await tester.ensureVisible(find.byKey(const ValueKey('generate-plan')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('generate-plan')));
    await tester.pumpAndSettle();
    expect(repository.plans.single.scope, 'all');
    expect(find.textContaining('场景 1/1 · 验收标准 1/1'), findsOneWidget);
  });
}
