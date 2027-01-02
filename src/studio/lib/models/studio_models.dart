/// 课程云 Studio 本地模型：课程 / 课时教学层字段与备课实体。
///
/// 术语按 2026-12-31 定案：需求 + 意图 → 目标（goal）；课程蓝图 → 课程大纲（outline）；
/// 课时蓝图 → 课时大纲（lessonOutline）；场景 → 环节（section）；验收标准 → 评分细则（rubric，带 points）；
/// 例子 → 案例（case）；计划 → 教案（lessonPlan）；组装 → 备课；提示词预览 → 备课预览。
/// 兼容期（studio 0.2.1）新旧字段双读、写新字段，收口版删旧名。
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

/// 目标：卡片列表。收编原课程 / 课时的需求（requirement）与意图（intent）。
class Goal {
  const Goal({this.cards = const []});

  final List<TeachingCard> cards;

  bool get isEmpty => cards.every((card) => card.isEmpty);

  factory Goal.fromJson(Map<String, dynamic> json) =>
      Goal(cards: _cardsFrom(json));

  Map<String, dynamic>? toJson() => _cardsPayload(cards);
}

/// 课程目标：读 `goal`，缺省由旧 `requirement` + `intent` 汇总。
Goal _courseGoalFrom(Map<String, dynamic> json) {
  if (json['goal'] is Map) return Goal.fromJson(_map(json['goal']));
  return Goal(
    cards: [..._cardsFrom(json['requirement']), ..._cardsFrom(json['intent'])],
  );
}

/// 课时目标：读 `goal`，缺省由旧 `requirement` / `intent` 各一张卡片汇总。
Goal _lessonGoalFrom(Map<String, dynamic> json) {
  if (json['goal'] is Map) return Goal.fromJson(_map(json['goal']));
  final cards = <TeachingCard>[];
  if (json['requirement'] is Map) {
    cards.add(TeachingCard.fromJson(_map(json['requirement'])));
  }
  if (json['intent'] is Map) {
    cards.add(TeachingCard.fromJson(_map(json['intent'])));
  }
  return Goal(cards: cards);
}

List<Map<String, dynamic>> _cardPayloads(List<TeachingCard> cards) =>
    cards
        .where((card) => !card.isEmpty)
        .map((card) => card.toJson())
        .toList();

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
    this.goal = const Goal(),
  });

  final String id;
  final String title;
  final String name;
  final String level;
  final String description;
  final bool online;
  final List<TeachingCard> requirement;
  final List<TeachingCard> intent;

  /// 目标（新名）：读写走 `goal`；兼容期与 requirement / intent 双写。
  final Goal goal;

  factory StudioCourse.fromJson(Map<String, dynamic> json) => StudioCourse(
    id: (json['id'] as String?) ?? '',
    title: (json['title'] as String?) ?? '',
    name: (json['name'] as String?) ?? '',
    level: (json['level'] as String?) ?? '',
    description: (json['description'] as String?) ?? '',
    online: json['online'] as bool? ?? false,
    requirement: _cardsFrom(json['requirement']),
    intent: _cardsFrom(json['intent']),
    goal: _courseGoalFrom(json),
  );

  Map<String, dynamic> toJson() {
    final goalCards = [
      ...requirement.where((card) => !card.isEmpty),
      ...intent.where((card) => !card.isEmpty),
    ];
    return {
      'id': id,
      'title': title,
      'name': name,
      'level': level,
      'description': description,
      'online': online,
      if (goalCards.isNotEmpty) 'goal': {'cards': _cardPayloads(goalCards)},
      'requirement': ?_cardsPayload(requirement),
      'intent': ?_cardsPayload(intent),
    };
  }
}

/// 课时大纲：环节骨架、评分细则文案与承接约束（含「（××随案例）」槽位）。
/// 原课时蓝图（LessonBlueprint），兼容期保留旧名别名。
class LessonOutline {
  const LessonOutline({
    this.scenes = const [],
    this.criteria = const [],
    this.constraints = const [],
  });

  final List<String> scenes;
  final List<String> criteria;
  final List<String> constraints;

  bool get isEmpty => scenes.isEmpty && criteria.isEmpty && constraints.isEmpty;

  factory LessonOutline.fromJson(Map<String, dynamic> json) => LessonOutline(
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

/// LessonBlueprint 是 LessonOutline 的旧名别名（已弃用，收口后删）。
typedef LessonBlueprint = LessonOutline;

/// 课时实体：基础字段 + 课时需求、课时意图与课时大纲。
class StudioLesson {
  const StudioLesson({
    required this.title,
    required this.courseId,
    required this.content,
    this.id,
    this.status = 'draft',
    this.requirement,
    this.intent,
    this.goal = const Goal(),
    this.outline,
  });

  final String title;
  final String? id;
  final String courseId;
  final String content;
  final String status;
  final TeachingCard? requirement;
  final TeachingCard? intent;

  /// 目标（新名）：读写走 `goal`；兼容期与 requirement / intent 双写。
  final Goal goal;

  /// 课时大纲（新名，原课时蓝图）：读 `outline` 回退 `blueprint`，两个键都写。
  final LessonOutline? outline;

  /// 旧名别名：与 [outline] 同值。
  LessonOutline? get blueprint => outline;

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
    goal: _lessonGoalFrom(json),
    outline: json['outline'] is Map
        ? LessonOutline.fromJson(_map(json['outline']))
        : (json['blueprint'] is Map
              ? LessonOutline.fromJson(_map(json['blueprint']))
              : null),
  );

  Map<String, dynamic> toJson() {
    final goalCards = [
      if (requirement != null && !requirement!.isEmpty) requirement!,
      if (intent != null && !intent!.isEmpty) intent!,
    ];
    return {
      'title': title,
      if (id != null) 'id': id,
      'courseId': courseId,
      'content': content,
      'status': status,
      if (goalCards.isNotEmpty) 'goal': {'cards': _cardPayloads(goalCards)},
      if (requirement != null && !requirement!.isEmpty)
        'requirement': requirement!.toJson(),
      if (intent != null && !intent!.isEmpty) 'intent': intent!.toJson(),
      if (outline != null && !outline!.isEmpty) 'outline': outline!.toJson(),
      if (outline != null && !outline!.isEmpty) 'blueprint': outline!.toJson(),
    };
  }
}

/// 课程大纲里的一章：章名与章内课时 ID 顺序。原课程蓝图的一章。
class OutlineChapter {
  const OutlineChapter({this.name = '', this.lessons = const []});

  final String name;
  final List<String> lessons;

  factory OutlineChapter.fromJson(Map<String, dynamic> json) => OutlineChapter(
    name: (json['name'] as String?) ?? '',
    lessons: _stringList(json['lessons']),
  );

  Map<String, dynamic> toJson() => {'name': name, 'lessons': lessons};
}

/// BlueprintChapter 是 OutlineChapter 的旧名别名（已弃用，收口后删）。
typedef BlueprintChapter = OutlineChapter;

/// 课程大纲：主键即 courseId。原课程蓝图。
class Outline {
  const Outline({this.id = '', this.chapters = const []});

  final String id;
  final List<OutlineChapter> chapters;

  factory Outline.fromJson(Map<String, dynamic> json) => Outline(
    id: (json['id'] as String?) ?? '',
    chapters:
        (json['chapters'] as List?)
            ?.whereType<Map>()
            .map(
              (item) => OutlineChapter.fromJson(item.cast<String, dynamic>()),
            )
            .toList() ??
        const [],
  );

  Map<String, dynamic> toJson() => {
    'chapters': chapters.map((chapter) => chapter.toJson()).toList(),
  };
}

/// CourseBlueprint 是 Outline 的旧名别名（已弃用，收口后删）。
typedef CourseBlueprint = Outline;

/// 案例层一个课时的填空：课时标题与名物列表。原 CaseLesson。
class CaseLesson {
  const CaseLesson({this.title = '', this.fills = const []});

  final String title;
  final List<String> fills;

  bool get isEmpty => title.trim().isEmpty && fills.isEmpty;

  factory CaseLesson.fromJson(Map<String, dynamic> json) => CaseLesson(
    title: (json['title'] as String?) ?? '',
    fills: _stringList(json['fills']),
  );

  Map<String, dynamic> toJson() => {
    if (title.trim().isNotEmpty) 'title': title.trim(),
    'fills': fills,
  };
}

/// ExampleLesson 是 CaseLesson 的旧名别名（已弃用，收口后删）。
typedef ExampleLesson = CaseLesson;

/// 案例版本：贯穿作品的名物填空，按版本归档。原 Case。
class Case {
  const Case({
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
  final Map<String, CaseLesson> lessons;

  factory Case.fromJson(Map<String, dynamic> json) {
    final rawLessons = _map(json['lessons']);
    return Case(
      id: (json['id'] as String?) ?? '',
      courseId: (json['courseId'] as String?) ?? '',
      version: (json['version'] as String?) ?? '',
      label: (json['label'] as String?) ?? '',
      workForm: (json['workForm'] as String?) ?? '',
      lessons: {
        for (final entry in rawLessons.entries)
          entry.key: CaseLesson.fromJson(_map(entry.value)),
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

/// CourseExample 是 Case 的旧名别名（已弃用，收口后删）。
typedef CourseExample = Case;

/// 备课预览：只读查看 system / user 提示词，不调用大模型。
class PromptPreview {
  const PromptPreview({this.system = '', this.user = ''});

  final String system;
  final String user;

  factory PromptPreview.fromJson(Map<String, dynamic> json) => PromptPreview(
    system: (json['system'] as String?) ?? '',
    user: (json['user'] as String?) ?? '',
  );
}

/// 教案的结构守恒核对：输出条数 / 大纲条数。
class PlanChecks {
  const PlanChecks({this.scenes = '', this.criteria = ''});

  final String scenes;
  final String criteria;

  factory PlanChecks.fromJson(Map<String, dynamic> json) => PlanChecks(
    scenes: (json['scenes'] as String?) ?? '',
    criteria: (json['criteria'] as String?) ?? '',
  );
}

/// 教案里的一个课时：大纲与案例备课出的正式文本。原计划里的一个课时。
class LessonPlanLesson {
  const LessonPlanLesson({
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

  factory LessonPlanLesson.fromJson(Map<String, dynamic> json) =>
      LessonPlanLesson(
    lessonId: (json['lessonId'] as String?) ?? '',
    title: (json['title'] as String?) ?? '',
    scenes: _stringList(json['scenes']),
    criteria: _stringList(json['criteria']),
    checks: PlanChecks.fromJson(_map(json['checks'])),
  );
}

/// PlanLesson 是 LessonPlanLesson 的旧名别名（已弃用，收口后删）。
typedef PlanLesson = LessonPlanLesson;

/// 教案：某课程在某案例版本、某范围下备课出的正式文本。原计划。
class LessonPlan {
  const LessonPlan({
    this.id = '',
    this.courseId = '',
    this.example = '',
    this.scope = '',
    this.lessons = const [],
  });

  final String id;
  final String courseId;
  /// 案例版本（接口 JSON 键沿用 `example`，收口版改 `case`）。
  final String example;
  final String scope;
  final List<LessonPlanLesson> lessons;

  factory LessonPlan.fromJson(Map<String, dynamic> json) => LessonPlan(
    id: (json['id'] as String?) ?? '',
    courseId: (json['courseId'] as String?) ?? '',
    example: (json['example'] as String?) ?? '',
    scope: (json['scope'] as String?) ?? '',
    lessons:
        (json['lessons'] as List?)
            ?.whereType<Map>()
            .map(
              (item) =>
                  LessonPlanLesson.fromJson(item.cast<String, dynamic>()),
            )
            .toList() ??
        const [],
  );
}

/// Plan 是 LessonPlan 的旧名别名（已弃用，收口后删）。
typedef Plan = LessonPlan;

/// 环节里的一个操作步骤。
class SectionStep {
  const SectionStep({required this.order, required this.content});

  final int order;
  final String content;

  factory SectionStep.fromJson(Map<String, dynamic> json) => SectionStep(
    order: (json['order'] as num?)?.toInt() ?? 0,
    content: (json['content'] as String?) ?? '',
  );

  Map<String, dynamic> toJson() => {'order': order, 'content': content};
}

/// 环节做不下去时的救援方案：什么情况、怎么救。
class SectionFallback {
  const SectionFallback({this.title = '', this.description = ''});

  final String title;
  final String description;

  factory SectionFallback.fromJson(Map<String, dynamic> json) =>
      SectionFallback(
        title: (json['title'] as String?) ?? '',
        description: (json['description'] as String?) ?? '',
      );

  Map<String, dynamic> toJson() => {'title': title, 'description': description};
}

/// 环节的分支选项：用户选择后跳转到目标环节。
/// 新名 [targetSectionId]；兼容期读 `targetSectionId` 回退 `targetSceneId`，两个键都写。
class SectionChoice {
  const SectionChoice({this.label = '', this.targetSectionId = ''});

  final String label;
  final String targetSectionId;

  factory SectionChoice.fromJson(Map<String, dynamic> json) => SectionChoice(
    label: (json['label'] as String?) ?? '',
    targetSectionId:
        (json['targetSectionId'] as String?) ??
        (json['targetSceneId'] as String?) ??
        '',
  );

  Map<String, dynamic> toJson() => {
    'label': label,
    'targetSectionId': targetSectionId,
    'targetSceneId': targetSectionId,
  };
}

/// 环节（原场景 Scene）：课时里的一段内容。
/// 两种填充同构：视频环节填 videoUrl + steps，图文环节填 body；
/// 两种都给 verifyTip（怎么确认做完）与 fallback（做不下去怎么救）。
/// 评分细则引用新名 [rubricIds]，兼容期读 rubricIds 回退 criteria。
class Section {
  const Section({
    required this.id,
    required this.lessonId,
    required this.slug,
    this.title,
    this.videoUrl,
    this.body,
    this.sortOrder,
    this.steps = const [],
    this.verifyTip,
    this.fallback,
    this.choices = const [],
    this.rubricIds = const [],
  });

  final String id;
  final String lessonId;
  final String? title;
  final String slug;
  final String? videoUrl;
  final String? body;
  final int? sortOrder;
  final List<SectionStep> steps;
  final String? verifyTip;
  final SectionFallback? fallback;
  final List<SectionChoice> choices;
  final List<String> rubricIds;

  factory Section.fromJson(Map<String, dynamic> json) => Section(
    id: (json['id'] as String?) ?? '',
    lessonId: (json['lessonId'] as String?) ?? '',
    title: json['title'] as String?,
    slug: (json['slug'] as String?) ?? '',
    videoUrl: json['videoUrl'] as String?,
    body: json['body'] as String?,
    sortOrder: (json['sortOrder'] as num?)?.toInt(),
    steps:
        (json['steps'] as List?)
            ?.whereType<Map>()
            .map(
              (item) => SectionStep.fromJson(item.cast<String, dynamic>()),
            )
            .toList() ??
        const [],
    verifyTip: json['verifyTip'] as String?,
    fallback: json['fallback'] is Map
        ? SectionFallback.fromJson(_map(json['fallback']))
        : null,
    choices:
        (json['choices'] as List?)
            ?.whereType<Map>()
            .map(
              (item) => SectionChoice.fromJson(item.cast<String, dynamic>()),
            )
            .toList() ??
        const [],
    rubricIds: json['rubricIds'] is List
        ? _stringList(json['rubricIds'])
        : _stringList(json['criteria']),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'lessonId': lessonId,
    if (title != null) 'title': title,
    'slug': slug,
    if (videoUrl != null) 'videoUrl': videoUrl,
    if (body != null) 'body': body,
    if (sortOrder != null) 'sortOrder': sortOrder,
    'steps': steps.map((step) => step.toJson()).toList(),
    if (verifyTip != null) 'verifyTip': verifyTip,
    if (fallback != null) 'fallback': fallback!.toJson(),
    'choices': choices.map((choice) => choice.toJson()).toList(),
    'rubricIds': rubricIds,
    'criteria': rubricIds,
  };
}

/// 评分细则（原验收标准 Criterion）：课时研发阶段定义的原子单元。
/// 两级归属：[sectionId] 为空即课时级（总评），否则是环节级（分项）。
/// [points] 是分值，缺省保留、不强制（null 表示未设分值）。
class Rubric {
  const Rubric({
    required this.id,
    required this.lessonId,
    this.sectionId,
    required this.title,
    required this.description,
    this.points,
  });

  final String id;
  final String lessonId;
  final String? sectionId;
  final String title;
  final String description;
  final int? points;

  factory Rubric.fromJson(Map<String, dynamic> json) => Rubric(
    id: (json['id'] as String?) ?? '',
    lessonId: (json['lessonId'] as String?) ?? '',
    sectionId:
        (json['sectionId'] as String?) ??
        (json['sceneId'] as String?),
    title: (json['title'] as String?) ?? '',
    description: (json['description'] as String?) ?? '',
    points: (json['points'] as num?)?.toInt(),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'lessonId': lessonId,
    if (sectionId != null) 'sectionId': sectionId,
    'title': title,
    'description': description,
    if (points != null) 'points': points,
  };
}
