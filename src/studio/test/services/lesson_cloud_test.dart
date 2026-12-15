import 'package:flutter_test/flutter_test.dart';
import 'package:qtcloud_course_studio/services/lesson_cloud.dart';

const _index = {
  'title': '关键格 · 用 AI 生成你的第一张图',
  'description': '把原文交给 AI 当老师。',
  'scenes': [
    {
      'title': '提供背景',
      'description': '复制课件里的指令连同原文一起发给 AI。',
      'exception': {'title': 'AI 直接给结论', 'description': '补一句先别给结论。'},
    },
    {'title': '制作提示词', 'description': '把情境变成生图提示词。'},
  ],
  'acceptance': {
    'criteria': ['用自选原文生成一张关键格图片', '拿到一套可复用的提示词结构模板'],
    'method': 'real-world',
    'on_fail': '按 exception 救援后重做对应场景',
  },
};

void main() {
  test('index.json 映射为课程云 LessonContent / Scene / Criterion', () {
    final lesson = parseLessonCloud(
      _index,
      lessonId: 'vibe-creating-lesson2-key-panel',
      courseId: 'vibe-creating',
    );
    expect(lesson.content.id, 'vibe-creating-lesson2-key-panel');
    expect(lesson.content.courseId, 'vibe-creating');
    expect(lesson.content.title, '关键格 · 用 AI 生成你的第一张图');
    expect(lesson.content.method, 'real-world');
    expect(lesson.content.onFail, '按 exception 救援后重做对应场景');

    expect(lesson.scenes, hasLength(2));
    final first = lesson.scenes.first;
    expect(first.slug, 'vibe-creating-lesson2-key-panel-s1');
    expect(first.title, '提供背景');
    expect(first.body, contains('复制课件'));
    expect(first.sortOrder, 1);
    expect(first.fallback?.title, 'AI 直接给结论');
    expect(lesson.scenes[1].fallback, isNull);

    expect(lesson.criteria, hasLength(2));
    expect(lesson.content.criteria, [
      'vibe-creating-lesson2-key-panel-c1',
      'vibe-creating-lesson2-key-panel-c2',
    ]);
    expect(lesson.criteria.first.title, '用自选原文生成一张关键格图片');
  });

  test('缺标题或 scenes 抛 FormatException', () {
    expect(
      () => parseLessonCloud({'scenes': []}, lessonId: 'l'),
      throwsFormatException,
    );
    expect(
      () => parseLessonCloud({'title': '课时'}, lessonId: 'l'),
      throwsFormatException,
    );
  });
}
