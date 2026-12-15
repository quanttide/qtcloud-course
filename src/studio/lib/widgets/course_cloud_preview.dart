/// 课程云结构预览：按 `quanttide_course` 标准库的
/// `LessonContent / Scene / Criterion` 渲染，与学员端课程云模型同源。
library;

import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:quanttide_course/quanttide_course.dart' as qc;

import '../services/lesson_cloud.dart';

class CourseCloudPreview extends StatelessWidget {
  final CourseCloudLesson lesson;

  const CourseCloudPreview({super.key, required this.lesson});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final content = lesson.content;
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
      children: [
        Text(
          content.title,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        if (content.description != null) ...[
          const SizedBox(height: 8),
          Text(content.description!, style: theme.textTheme.bodyMedium),
        ],
        const SizedBox(height: 16),
        Text(
          '课程云场景 · ${lesson.scenes.length}',
          style: theme.textTheme.labelMedium?.copyWith(
            color: theme.colorScheme.primary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        for (var i = 0; i < lesson.scenes.length; i++) ...[
          _SceneCard(scene: lesson.scenes[i], index: i + 1),
          const SizedBox(height: 12),
        ],
        Text(
          '课时验收',
          style: theme.textTheme.labelMedium?.copyWith(
            color: theme.colorScheme.primary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        if (lesson.criteria.isEmpty)
          const Text('没有单独的验收标准')
        else
          for (final criterion in lesson.criteria)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text('• ${criterion.title}'),
            ),
        if (content.method != null) ...[
          const SizedBox(height: 8),
          Text('判定方式：${content.method}'),
        ],
        if (content.onFail != null) ...[
          const SizedBox(height: 4),
          Text('没过怎么办：${content.onFail}'),
        ],
      ],
    );
  }
}

class _SceneCard extends StatelessWidget {
  final qc.Scene scene;
  final int index;

  const _SceneCard({required this.scene, required this.index});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final body = scene.body;
    final fallback = scene.fallback;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: theme.dividerColor),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '第 $index 步 · ${scene.title ?? ''}',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          if (body != null && body.isNotEmpty) ...[
            const SizedBox(height: 8),
            MarkdownBody(
              data: body,
              styleSheet: MarkdownStyleSheet.fromTheme(theme),
            ),
          ],
          if (fallback != null) ...[
            const SizedBox(height: 8),
            Text(
              '卡住了 · ${fallback.title}：${fallback.description}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
