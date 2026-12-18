import 'package:flutter/material.dart';
import '../models/studio_models.dart';
import '../theme/studio_theme.dart';
import 'course_scheme_panel.dart';

/// 课程详情：先呈现课程标题区与基本信息，再呈现课时目录，而非直接展示输入框。
class CourseDetail extends StatelessWidget {
  const CourseDetail({
    super.key,
    required this.course,
    required this.courseIndex,
    required this.lessons,
    required this.onEditCourse,
    required this.onDeleteCourse,
    required this.onAddLesson,
    required this.onSelectLesson,
    required this.blueprint,
    required this.examples,
    required this.plans,
    required this.onEditBlueprint,
    required this.onAddExample,
    required this.onEditExample,
    required this.onCreatePlan,
  });

  final StudioCourse course;
  final int courseIndex;
  final List<StudioLesson> lessons;
  final VoidCallback onEditCourse;
  final VoidCallback onDeleteCourse;
  final VoidCallback onAddLesson;
  final ValueChanged<StudioLesson> onSelectLesson;
  final CourseBlueprint? blueprint;
  final List<CourseExample> examples;
  final List<Plan> plans;
  final VoidCallback onEditBlueprint;
  final VoidCallback onAddExample;
  final ValueChanged<CourseExample> onEditExample;
  final Future<void> Function(String example, String scope) onCreatePlan;

  @override
  Widget build(BuildContext context) {
    final description = course.description.trim();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 920),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _RegionHeader(label: '课程概览', description: '课程基本信息与课时目录'),
              const SizedBox(height: 12),
              // 课程标题区
              Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: StudioColors.surface,
                  border: Border.all(color: StudioColors.divider),
                  borderRadius: const BorderRadius.all(Radius.circular(4)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    StudioEyebrow('COURSE / ${formatIndex(courseIndex)}'),
                    const SizedBox(height: 10),
                    Text(
                      course.title,
                      style: const TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.6,
                        height: 1.2,
                        color: StudioColors.ink,
                      ),
                    ),
                    if (description.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(
                        description,
                        style: const TextStyle(
                          fontSize: 15,
                          height: 1.6,
                          color: StudioColors.muted,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 16,
                      runSpacing: 6,
                      children: [
                        _MetaItem(label: '路由', value: course.name),
                        _MetaItem(label: '所属段', value: course.level),
                        _MetaItem(label: '课时', value: '${lessons.length} 课时'),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        FilledButton(
                          onPressed: onEditCourse,
                          child: const Text('编辑课程信息'),
                        ),
                        StudioDangerOutlinedButton(
                          label: '删除课程',
                          onPressed: onDeleteCourse,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              // 课时目录区
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: StudioColors.surface,
                  border: Border.all(color: StudioColors.divider),
                  borderRadius: const BorderRadius.all(Radius.circular(4)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        const Text(
                          '课时目录',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: StudioColors.ink,
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: onAddLesson,
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text('新建课时'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (lessons.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: Text(
                          '这个课程还没有课时',
                          style: TextStyle(
                            fontSize: 14,
                            color: StudioColors.muted,
                          ),
                        ),
                      )
                    else
                      Container(
                        decoration: BoxDecoration(
                          border: Border.all(color: StudioColors.divider),
                          borderRadius: const BorderRadius.all(
                            Radius.circular(4),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (var i = 0; i < lessons.length; i++) ...[
                              if (i > 0) const Divider(),
                              _LessonCatalogRow(
                                index: i + 1,
                                lesson: lessons[i],
                                onTap: () => onSelectLesson(lessons[i]),
                              ),
                            ],
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              const _RegionHeader(
                label: '教学方案',
                description: '课程教学设计：需求与意图、课程蓝图、例子版本与计划组装',
              ),
              const SizedBox(height: 12),
              CourseSchemePanel(
                course: course,
                lessons: lessons,
                blueprint: blueprint,
                examples: examples,
                plans: plans,
                onEditBlueprint: onEditBlueprint,
                onAddExample: onAddExample,
                onEditExample: onEditExample,
                onCreatePlan: onCreatePlan,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RegionHeader extends StatelessWidget {
  const _RegionHeader({required this.label, required this.description});

  final String label;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
            color: StudioColors.ink,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          description,
          style: const TextStyle(fontSize: 13, color: StudioColors.muted),
        ),
      ],
    );
  }
}

class _MetaItem extends StatelessWidget {
  const _MetaItem({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '$label ',
            style: const TextStyle(fontSize: 13, color: StudioColors.muted),
          ),
          TextSpan(
            text: value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: StudioColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _LessonCatalogRow extends StatefulWidget {
  const _LessonCatalogRow({
    required this.index,
    required this.lesson,
    required this.onTap,
  });

  final int index;
  final StudioLesson lesson;
  final VoidCallback onTap;

  @override
  State<_LessonCatalogRow> createState() => _LessonCatalogRowState();
}

class _LessonCatalogRowState extends State<_LessonCatalogRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final lesson = widget.lesson;
    final subtitle = lesson.content.isEmpty
        ? (lesson.id ?? '')
        : lesson.content;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          color: _hovered ? StudioColors.softBlue : StudioColors.surface,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Row(
            children: [
              SizedBox(
                width: 36,
                child: Text(
                  formatIndex(widget.index),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: StudioColors.cobalt,
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      lesson.title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: StudioColors.ink,
                      ),
                    ),
                    if (subtitle.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: StudioColors.muted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                '→',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: StudioColors.cobalt,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
