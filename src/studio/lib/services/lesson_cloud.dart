/// 课程云课时结构：把 profile 课时的 `index.json` 映射成 `quanttide_course`
/// 标准库的 `LessonContent / Scene / Criterion`，供 Studio 以课程云形态预览。
library;

import 'package:quanttide_course/quanttide_course.dart' as qc;

/// 一个课时的课程云形态：课时内容 + 场景 + 验收标准。
class CourseCloudLesson {
  final qc.LessonContent content;
  final List<qc.Scene> scenes;
  final List<qc.Criterion> criteria;

  const CourseCloudLesson({
    required this.content,
    required this.scenes,
    required this.criteria,
  });
}

/// 解析 profile 课时的 `index.json`。
///
/// 映射对齐 provider `cmd/seed` 的 `seedProfile`：
/// - `scenes[].description` → `Scene.body`，`scenes[].exception` → `Scene.fallback`；
/// - `acceptance.criteria` → 课时级 `Criterion`，ID 同时挂到 `LessonContent.criteria`；
/// - `acceptance.method` / `acceptance.on_fail` → `LessonContent.method` / `onFail`。
CourseCloudLesson parseLessonCloud(
  Object? data, {
  required String lessonId,
  String courseId = '',
}) {
  if (data is! Map) {
    throw const FormatException('课时 index.json 格式不对');
  }
  final title = data['title'];
  if (title is! String || title.trim().isEmpty) {
    throw const FormatException('课时 index.json 缺少标题');
  }
  final rawScenes = data['scenes'];
  if (rawScenes is! List) {
    throw const FormatException('课时 index.json 缺少 scenes');
  }

  final scenes = <qc.Scene>[];
  for (var i = 0; i < rawScenes.length; i++) {
    final item = rawScenes[i];
    if (item is! Map) {
      throw FormatException('scenes[$i] 格式不对');
    }
    final sceneTitle = item['title'];
    if (sceneTitle is! String || sceneTitle.trim().isEmpty) {
      throw FormatException('scenes[$i] 缺少 title');
    }
    final slug = '$lessonId-s${i + 1}';
    qc.Fallback? fallback;
    final exception = item['exception'];
    if (exception is Map) {
      fallback = qc.Fallback(
        title: exception['title'] as String? ?? '',
        description: exception['description'] as String? ?? '',
      );
    }
    scenes.add(
      qc.Scene(
        id: slug,
        lessonId: lessonId,
        title: sceneTitle,
        slug: slug,
        body: item['description'] as String?,
        sortOrder: i + 1,
        fallback: fallback,
        choices: const [],
      ),
    );
  }

  final acceptance = data['acceptance'];
  final acceptanceMap =
      acceptance is Map ? acceptance : const <String, dynamic>{};
  final rawCriteria = acceptanceMap['criteria'];
  final criteria = <qc.Criterion>[];
  if (rawCriteria is List) {
    for (var i = 0; i < rawCriteria.length; i++) {
      final text = rawCriteria[i];
      if (text is! String || text.trim().isEmpty) {
        throw FormatException('acceptance.criteria[$i] 必须是非空字符串');
      }
      criteria.add(
        qc.Criterion(
          id: '$lessonId-c${i + 1}',
          lessonId: lessonId,
          title: text,
          description: text,
        ),
      );
    }
  }

  final content = qc.LessonContent(
    id: lessonId,
    courseId: courseId,
    title: title,
    description: data['description'] as String?,
    method: acceptanceMap['method'] as String?,
    onFail: acceptanceMap['on_fail'] as String?,
    criteria: criteria.map((item) => item.id).toList(),
  );

  return CourseCloudLesson(
    content: content,
    scenes: scenes,
    criteria: criteria,
  );
}
