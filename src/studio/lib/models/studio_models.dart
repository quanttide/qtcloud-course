/// 课程云 Studio 本地模型：在共享 toolkit 的 Course / Lesson 之上补全
/// Provider v0.2.3 的教学层字段（需求、意图、课时蓝图）与方案组装实体
/// （课程蓝图、例子版本、提示词预览、计划）。
///
/// 教学层字段随课程 / 课时实体读写，不在独立端点；更新时必须原样带回，
/// 否则 Provider 会按整条实体覆盖、把已有教学层字段清空。
library;

List<String> _stringList(Object? raw) =>
    (raw as List?)
        ?.whereType<Object>()
        .map((item) => item.toString())
        .toList() ??
    const [];

Map<String, dynamic> _map(Object? raw) =>
    raw is Map ? raw.cast<String, dynamic>() : const <String, dynamic>{};

/// 学年字典项：后台可维护的课程层级，`key` 唯一不可改，展示文案取 `label ?? key`。
class CourseLevel {
  const CourseLevel({
    required this.key,
    this.label = '',
    this.sortOrder = 0,
    this.enabled = true,
  });

  final String key;
  final String label;
  final int sortOrder;
  final bool enabled;

  String get display => label.trim().isEmpty ? key : label.trim();

  factory CourseLevel.fromJson(Map<String, dynamic> json) => CourseLevel(
    key: (json['key'] as String?) ?? '',
    label: (json['label'] as String?) ?? '',
    sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
    enabled: (json['enabled'] as bool?) ?? true,
  );
}

/// 学年展示文案：`label ?? key`；空值展示未指定学年。
String levelDisplay(List<CourseLevel> levels, String key) {
  final normalized = key.trim();
  if (normalized.isEmpty) return '未指定学年';
  for (final level in levels) {
    if (level.key == normalized) return level.display;
  }
  return normalized;
}

/// 需求或意图的一张卡片：标题 + 正文。
class TeachingCard {
  const TeachingCard({this.title = '', this.content = ''});

  final String title;
  final String content;

  bool get isEmpty => title.trim().isEmpty && content.trim().isEmpty;

  factory TeachingCard.fromJson(Map<String, dynamic> json) => TeachingCard(
    title: (json['title'] as String?) ?? '',
    content: (json['content'] as String?) ?? '',
  );

  Map<String, dynamic> toJson() => {
    if (title.trim().isNotEmpty) 'title': title.trim(),
    'content': content.trim(),
  };
}

List<TeachingCard> _cardsFrom(Object? raw) {
  final cards = _map(raw)['cards'];
  if (cards is! List) return const [];
  return cards
      .whereType<Map>()
      .map((item) => TeachingCard.fromJson(item.cast<String, dynamic>()))
      .toList();
}

Map<String, dynamic>? _cardsPayload(List<TeachingCard> cards) {
  final filled = cards.where((card) => !card.isEmpty).toList();
  if (filled.isEmpty) return null;
  return {'cards': filled.map((card) => card.toJson()).toList()};
}

/// 课程实体：基础字段 + 课程需求 / 课程意图卡片列表。
class StudioCourse {
  const StudioCourse({
    required this.id,
    required this.title,
    required this.name,
    required this.level,
    required this.description,
    this.online = false,
    this.requirement = const [],
    this.intent = const [],
  });

  final String id;
  final String title;
  final String name;
  final String level;
  final String description;
  final bool online;
  final List<TeachingCard> requirement;
  final List<TeachingCard> intent;

  factory StudioCourse.fromJson(Map<String, dynamic> json) => StudioCourse(
    id: (json['id'] as String?) ?? '',
    title: (json['title'] as String?) ?? '',
    name: (json['name'] as String?) ?? '',
    level: (json['level'] as String?) ?? '',
    description: (json['description'] as String?) ?? '',
    online: json['online'] as bool? ?? false,
    requirement: _cardsFrom(json['requirement']),
    intent: _cardsFrom(json['intent']),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'name': name,
    'level': level,
    'description': description,
    'online': online,
    'requirement': ?_cardsPayload(requirement),
    'intent': ?_cardsPayload(intent),
  };
}

/// 课时蓝图：场景骨架、验收文案与承接约束（含「（××随例子）」槽位）。
class LessonBlueprint {
  const LessonBlueprint({
    this.scenes = const [],
    this.criteria = const [],
    this.constraints = const [],
  });

  final List<String> scenes;
  final List<String> criteria;
  final List<String> constraints;

  bool get isEmpty => scenes.isEmpty && criteria.isEmpty && constraints.isEmpty;

  factory LessonBlueprint.fromJson(Map<String, dynamic> json) =>
      LessonBlueprint(
        scenes: _stringList(json['scenes']),
        criteria: _stringList(json['criteria']),
        constraints: _stringList(json['constraints']),
      );

  Map<String, dynamic> toJson() => {
    'scenes': scenes,
    'criteria': criteria,
    if (constraints.isNotEmpty) 'constraints': constraints,
  };
}

/// 课时实体：基础字段 + 课时需求、课时意图与课时蓝图。
class StudioLesson {
  const StudioLesson({
    required this.title,
    required this.courseId,
    required this.content,
    this.id,
    this.status = 'draft',
    this.requirement,
    this.intent,
    this.blueprint,
  });

  final String title;
  final String? id;
  final String courseId;
  final String content;
  final String status;
  final TeachingCard? requirement;
  final TeachingCard? intent;
  final LessonBlueprint? blueprint;

  factory StudioLesson.fromJson(Map<String, dynamic> json) => StudioLesson(
    title: (json['title'] as String?) ?? '',
    id: json['id'] as String?,
    courseId: (json['courseId'] as String?) ?? '',
    content: (json['content'] as String?) ?? '',
    status: ((json['status'] as String?) ?? '').isEmpty
        ? 'draft'
        : json['status'] as String,
    requirement: json['requirement'] is Map
        ? TeachingCard.fromJson(_map(json['requirement']))
        : null,
    intent: json['intent'] is Map
        ? TeachingCard.fromJson(_map(json['intent']))
        : null,
    blueprint: json['blueprint'] is Map
        ? LessonBlueprint.fromJson(_map(json['blueprint']))
        : null,
  );

  Map<String, dynamic> toJson() => {
    'title': title,
    if (id != null) 'id': id,
    'courseId': courseId,
    'content': content,
    'status': status,
    if (requirement != null && !requirement!.isEmpty)
      'requirement': requirement!.toJson(),
    if (intent != null && !intent!.isEmpty) 'intent': intent!.toJson(),
    if (blueprint != null && !blueprint!.isEmpty)
      'blueprint': blueprint!.toJson(),
  };
}

/// 课程蓝图里的一章：章名与章内课时 ID 顺序。
class BlueprintChapter {
  const BlueprintChapter({this.name = '', this.lessons = const []});

  final String name;
  final List<String> lessons;

  factory BlueprintChapter.fromJson(Map<String, dynamic> json) =>
      BlueprintChapter(
        name: (json['name'] as String?) ?? '',
        lessons: _stringList(json['lessons']),
      );

  Map<String, dynamic> toJson() => {'name': name, 'lessons': lessons};
}

/// 课程蓝图：主键即 courseId。
class CourseBlueprint {
  const CourseBlueprint({this.id = '', this.chapters = const []});

  final String id;
  final List<BlueprintChapter> chapters;

  factory CourseBlueprint.fromJson(Map<String, dynamic> json) =>
      CourseBlueprint(
        id: (json['id'] as String?) ?? '',
        chapters:
            (json['chapters'] as List?)
                ?.whereType<Map>()
                .map(
                  (item) =>
                      BlueprintChapter.fromJson(item.cast<String, dynamic>()),
                )
                .toList() ??
            const [],
      );

  Map<String, dynamic> toJson() => {
    'chapters': chapters.map((chapter) => chapter.toJson()).toList(),
  };
}

/// 例子层一个课时的填空：课时标题与名物列表。
class ExampleLesson {
  const ExampleLesson({this.title = '', this.fills = const []});

  final String title;
  final List<String> fills;

  bool get isEmpty => title.trim().isEmpty && fills.isEmpty;

  factory ExampleLesson.fromJson(Map<String, dynamic> json) => ExampleLesson(
    title: (json['title'] as String?) ?? '',
    fills: _stringList(json['fills']),
  );

  Map<String, dynamic> toJson() => {
    if (title.trim().isNotEmpty) 'title': title.trim(),
    'fills': fills,
  };
}

/// 例子版本：贯穿作品的名物填空，按版本归档。
class CourseExample {
  const CourseExample({
    this.id = '',
    this.courseId = '',
    this.version = '',
    this.label = '',
    this.workForm = '',
    this.lessons = const {},
  });

  final String id;
  final String courseId;
  final String version;
  final String label;
  final String workForm;
  final Map<String, ExampleLesson> lessons;

  factory CourseExample.fromJson(Map<String, dynamic> json) {
    final rawLessons = _map(json['lessons']);
    return CourseExample(
      id: (json['id'] as String?) ?? '',
      courseId: (json['courseId'] as String?) ?? '',
      version: (json['version'] as String?) ?? '',
      label: (json['label'] as String?) ?? '',
      workForm: (json['workForm'] as String?) ?? '',
      lessons: {
        for (final entry in rawLessons.entries)
          entry.key: ExampleLesson.fromJson(_map(entry.value)),
      },
    );
  }

  Map<String, dynamic> toJson() => {
    'label': label,
    'workForm': workForm,
    'lessons': {
      for (final entry in lessons.entries)
        if (!entry.value.isEmpty) entry.key: entry.value.toJson(),
    },
  };
}

/// 组装提示词预览：不调用大模型。
class PromptPreview {
  const PromptPreview({this.system = '', this.user = ''});

  final String system;
  final String user;

  factory PromptPreview.fromJson(Map<String, dynamic> json) => PromptPreview(
    system: (json['system'] as String?) ?? '',
    user: (json['user'] as String?) ?? '',
  );
}

/// 计划的结构守恒核对：输出条数 / 蓝图条数。
class PlanChecks {
  const PlanChecks({this.scenes = '', this.criteria = ''});

  final String scenes;
  final String criteria;

  factory PlanChecks.fromJson(Map<String, dynamic> json) => PlanChecks(
    scenes: (json['scenes'] as String?) ?? '',
    criteria: (json['criteria'] as String?) ?? '',
  );
}

/// 计划里的一个课时：蓝图与例子组装出的正式文本。
class PlanLesson {
  const PlanLesson({
    required this.lessonId,
    this.title = '',
    this.scenes = const [],
    this.criteria = const [],
    this.checks = const PlanChecks(),
  });

  final String lessonId;
  final String title;
  final List<String> scenes;
  final List<String> criteria;
  final PlanChecks checks;

  factory PlanLesson.fromJson(Map<String, dynamic> json) => PlanLesson(
    lessonId: (json['lessonId'] as String?) ?? '',
    title: (json['title'] as String?) ?? '',
    scenes: _stringList(json['scenes']),
    criteria: _stringList(json['criteria']),
    checks: PlanChecks.fromJson(_map(json['checks'])),
  );
}

/// 计划：某课程在某例子版本、某范围下组装出的正式文本。
class Plan {
  const Plan({
    this.id = '',
    this.courseId = '',
    this.example = '',
    this.scope = '',
    this.lessons = const [],
  });

  final String id;
  final String courseId;
  final String example;
  final String scope;
  final List<PlanLesson> lessons;

  factory Plan.fromJson(Map<String, dynamic> json) => Plan(
    id: (json['id'] as String?) ?? '',
    courseId: (json['courseId'] as String?) ?? '',
    example: (json['example'] as String?) ?? '',
    scope: (json['scope'] as String?) ?? '',
    lessons:
        (json['lessons'] as List?)
            ?.whereType<Map>()
            .map((item) => PlanLesson.fromJson(item.cast<String, dynamic>()))
            .toList() ??
        const [],
  );
}
