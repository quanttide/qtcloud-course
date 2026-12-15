import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quanttide_course/quanttide_course.dart' as qc;
import 'package:qtcloud_course_studio/screens/studio_screen.dart';
import 'package:qtcloud_course_studio/services/course_api.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeCourseRepository implements CourseRepository {
  final courses = <qc.Course>[];
  final lessons = <qc.Lesson>[];
  final scenes = <qc.Scene>[];
  final criteria = <qc.Criterion>[];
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
  FakeCourseRepository repository,
) async {
  tester.view.physicalSize = const Size(1440, 1000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  await tester.pumpWidget(
    MaterialApp(home: StudioScreen(repository: repository)),
  );
  await tester.pumpAndSettle();
}

Future<void> selectCourseAndLesson(WidgetTester tester) async {
  await tester.tap(find.text('生产实习'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('第一课'));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('展示课程、课时、场景与验收标准四类资源', (tester) async {
    final repository = FakeCourseRepository()..seed();
    await pumpStudio(tester, repository);

    expect(find.text('生产实习'), findsOneWidget);
    await selectCourseAndLesson(tester);

    expect(find.text('场景 (1)'), findsOneWidget);
    expect(find.text('验收标准 (1)'), findsOneWidget);
    expect(find.text('开场'), findsOneWidget);
    expect(find.text('完成第一课'), findsOneWidget);
  });

  testWidgets('新建课程并写回服务端', (tester) async {
    final repository = FakeCourseRepository()..seed();
    await pumpStudio(tester, repository);

    await tester.tap(find.text('新建课程'));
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
    expect(find.text('数据分析'), findsWidgets);
  });

  testWidgets('编辑课程字段并保存', (tester) async {
    final repository = FakeCourseRepository()..seed();
    await pumpStudio(tester, repository);

    await tester.tap(find.text('生产实习'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('course-title')),
      '生产实习（改）',
    );
    await tester.tap(find.text('保存课程'));
    await tester.pumpAndSettle();

    expect(repository.courses.first.title, '生产实习（改）');
  });

  testWidgets('新建课时并自动选中', (tester) async {
    final repository = FakeCourseRepository()..seed();
    await pumpStudio(tester, repository);

    await tester.tap(find.text('生产实习'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('新建课时'));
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
    expect(find.text('编辑课时'), findsOneWidget);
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
    expect(repository.scenes.length, 2);
    expect(find.text('新场景'), findsOneWidget);

    // 编辑场景
    await tester.tap(find.text('编辑场景').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('scene-title')), '改后的场景');
    await tester.tap(find.text('保存场景'));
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
    await tester.ensureVisible(find.text('删除场景').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('删除场景').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('确认删除'));
    await tester.pumpAndSettle();
    expect(repository.scenes.length, 1);
  });
}
