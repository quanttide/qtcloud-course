import 'package:flutter/material.dart';

import '../models/studio_models.dart';
import '../theme/studio_theme.dart';

/// 课程需求、课程意图、课程大纲、案例版本与备课。
class CourseSchemePanel extends StatefulWidget {
  const CourseSchemePanel({
    super.key,
    required this.course,
    required this.lessons,
    required this.blueprint,
    required this.examples,
    required this.plans,
    required this.onEditBlueprint,
    required this.onAddExample,
    required this.onEditExample,
    required this.onCreatePlan,
  });

  final StudioCourse course;
  final List<StudioLesson> lessons;
  final Outline? blueprint;
  final List<Case> examples;
  final List<LessonPlan> plans;
  final VoidCallback onEditBlueprint;
  final VoidCallback onAddExample;
  final ValueChanged<Case> onEditExample;
  final Future<void> Function(String example, String scope) onCreatePlan;

  @override
  State<CourseSchemePanel> createState() => _CourseSchemePanelState();
}

class _CourseSchemePanelState extends State<CourseSchemePanel> {
  String? _exampleVersion;
  String _scope = 'all';
  bool _generating = false;

  @override
  void initState() {
    super.initState();
    _syncSelections();
  }

  @override
  void didUpdateWidget(covariant CourseSchemePanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncSelections();
  }

  void _syncSelections() {
    final versions = widget.examples.map((e) => e.version).toList();
    if (_exampleVersion == null || !versions.contains(_exampleVersion)) {
      _exampleVersion = versions.isEmpty ? null : versions.first;
    }
    final scopes = _scopeOptions().map((option) => option.$1).toList();
    if (!scopes.contains(_scope)) {
      _scope = scopes.first;
    }
  }

  String _lessonTitle(String lessonId) {
    for (final lesson in widget.lessons) {
      if (lesson.id == lessonId) return lesson.title;
    }
    return lessonId;
  }

  List<(String, String)> _scopeOptions() {
    final blueprint = widget.blueprint;
    if (blueprint == null) return const [('all', '整门课程（all）')];
    final options = <(String, String)>[('all', '整门课程（all）')];
    final seenLessons = <String>{};
    for (final chapter in blueprint.chapters) {
      if (chapter.name.isNotEmpty) {
        options.add((chapter.name, '章：${chapter.name}'));
      }
      for (final lessonId in chapter.lessons) {
        if (!seenLessons.add(lessonId)) continue;
        options.add((lessonId, '课时：${_lessonTitle(lessonId)}（$lessonId）'));
      }
    }
    return options;
  }

  Future<void> _generate() async {
    final example = _exampleVersion;
    if (example == null) return;
    setState(() => _generating = true);
    try {
      await widget.onCreatePlan(example, _scope);
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final course = widget.course;
    final blueprint = widget.blueprint;
    final scopes = _scopeOptions();
    final canGenerate =
        !_generating &&
        _exampleVersion != null &&
        blueprint != null &&
        scopes.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SchemeSection(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _CardGroup(
                label: '课程需求',
                cards: course.requirement,
                emptyHint: '尚未填写课程需求，可在「编辑课程信息」中补充。',
              ),
              const SizedBox(height: 18),
              _CardGroup(
                label: '课程意图',
                cards: course.intent,
                emptyHint: '尚未填写课程意图，可在「编辑课程信息」中补充。',
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        _SchemeSection(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 8,
                children: [
                  const _SectionTitle('课程大纲'),
                  OutlinedButton.icon(
                    key: const ValueKey('edit-blueprint'),
                    onPressed: widget.onEditBlueprint,
                    icon: const Icon(Icons.add, size: 18),
                    label: Text(blueprint == null ? '新建大纲' : '编辑大纲'),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (blueprint == null || blueprint.chapters.isEmpty)
                const Text(
                  '还没有课程大纲。大纲按章组织课时，供备课使用。',
                  style: TextStyle(fontSize: 14, color: StudioColors.muted),
                )
              else
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: StudioColors.divider),
                    borderRadius: const BorderRadius.all(Radius.circular(4)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < blueprint.chapters.length; i++) ...[
                        if (i > 0) const Divider(),
                        _ChapterRow(
                          index: i + 1,
                          chapter: blueprint.chapters[i],
                          lessonTitle: _lessonTitle,
                        ),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        _SchemeSection(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 8,
                children: [
                  const _SectionTitle('案例版本'),
                  OutlinedButton.icon(
                    key: const ValueKey('add-example'),
                    onPressed: widget.onAddExample,
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('新建案例'),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (widget.examples.isEmpty)
                const Text(
                  '还没有案例版本。案例是备课的输入，换案例只改这一层。',
                  style: TextStyle(fontSize: 14, color: StudioColors.muted),
                )
              else
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: StudioColors.divider),
                    borderRadius: const BorderRadius.all(Radius.circular(4)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < widget.examples.length; i++) ...[
                        if (i > 0) const Divider(),
                        _ExampleRow(
                          example: widget.examples[i],
                          onEdit: () =>
                              widget.onEditExample(widget.examples[i]),
                        ),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        _SchemeSection(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _SectionTitle('备课'),
              const SizedBox(height: 6),
              const Text(
                '大纲给结构与评分细则文案，案例填名物，备课出正式教案文本。教案是生成结果，不会改写课时、环节与评分细则；大纲或案例修改后需重新生成。',
                style: TextStyle(fontSize: 13, color: StudioColors.muted),
              ),
              const SizedBox(height: 14),
              if (blueprint == null || _exampleVersion == null) ...[
                const Text(
                  '需要先有课程大纲与案例版本，才能生成教案。',
                  style: TextStyle(fontSize: 14, color: StudioColors.muted),
                ),
              ] else
                Wrap(
                  spacing: 12,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SizedBox(
                      width: 220,
                      child: DropdownButtonFormField<String>(
                        key: ValueKey('plan-example-${_exampleVersion ?? ''}'),
                        initialValue: _exampleVersion,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: '案例版本'),
                        items: [
                          for (final example in widget.examples)
                            DropdownMenuItem(
                              value: example.version,
                              child: Text(
                                example.label.isEmpty
                                    ? example.version
                                    : '${example.label}（${example.version}）',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (value) =>
                            setState(() => _exampleVersion = value),
                      ),
                    ),
                    SizedBox(
                      width: 280,
                      child: DropdownButtonFormField<String>(
                        key: ValueKey('plan-scope-$_scope'),
                        initialValue: _scope,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: '备课范围'),
                        items: [
                          for (final option in scopes)
                            DropdownMenuItem(
                              value: option.$1,
                              child: Text(
                                option.$2,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (value) =>
                            setState(() => _scope = value ?? 'all'),
                      ),
                    ),
                    FilledButton.icon(
                      key: const ValueKey('generate-plan'),
                      onPressed: canGenerate ? _generate : null,
                      icon: _generating
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.auto_awesome, size: 18),
                      label: Text(_generating ? '生成中…' : '生成教案'),
                    ),
                  ],
                ),
              const SizedBox(height: 16),
              if (widget.plans.isEmpty)
                const Text(
                  '还没有已生成的教案。',
                  style: TextStyle(fontSize: 14, color: StudioColors.muted),
                )
              else
                for (final plan in widget.plans) ...[
                  _PlanCard(plan: plan, lessonTitle: _lessonTitle),
                  if (plan != widget.plans.last) const SizedBox(height: 12),
                ],
            ],
          ),
        ),
      ],
    );
  }
}

class _SchemeSection extends StatelessWidget {
  const _SchemeSection({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: StudioColors.surface,
        border: Border.all(color: StudioColors.divider),
        borderRadius: const BorderRadius.all(Radius.circular(4)),
      ),
      child: child,
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: StudioColors.ink,
      ),
    );
  }
}

class _CardGroup extends StatelessWidget {
  const _CardGroup({
    required this.label,
    required this.cards,
    required this.emptyHint,
  });

  final String label;
  final List<TeachingCard> cards;
  final String emptyHint;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StudioEyebrow(label),
        const SizedBox(height: 8),
        if (cards.isEmpty)
          Text(
            emptyHint,
            style: const TextStyle(fontSize: 14, color: StudioColors.muted),
          )
        else
          for (final card in cards) ...[
            Container(
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: StudioColors.paper,
                border: Border.all(color: StudioColors.divider),
                borderRadius: const BorderRadius.all(Radius.circular(4)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (card.title.trim().isNotEmpty) ...[
                    Text(
                      card.title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: StudioColors.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                  ],
                  Text(
                    card.content,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.55,
                      color: StudioColors.ink,
                    ),
                  ),
                ],
              ),
            ),
          ],
      ],
    );
  }
}

class _ChapterRow extends StatelessWidget {
  const _ChapterRow({
    required this.index,
    required this.chapter,
    required this.lessonTitle,
  });

  final int index;
  final OutlineChapter chapter;
  final String Function(String) lessonTitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 32,
            child: Text(
              formatIndex(index),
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
                  chapter.name.isEmpty ? '（未命名章）' : chapter.name,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: StudioColors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                if (chapter.lessons.isEmpty)
                  const Text(
                    '这一章还没有挂载课时',
                    style: TextStyle(fontSize: 12.5, color: StudioColors.muted),
                  )
                else
                  Text(
                    chapter.lessons
                        .map((id) => '${lessonTitle(id)}（$id）')
                        .join(' · '),
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: StudioColors.muted,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ExampleRow extends StatelessWidget {
  const _ExampleRow({required this.example, required this.onEdit});

  final Case example;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final title = example.label.isEmpty ? example.version : example.label;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 12, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$title  ·  ${example.version}',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: StudioColors.ink,
                  ),
                ),
                if (example.workForm.trim().isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    example.workForm,
                    style: const TextStyle(
                      fontSize: 13,
                      color: StudioColors.muted,
                    ),
                  ),
                ],
                const SizedBox(height: 3),
                Text(
                  '课时填空 ${example.lessons.values.where((l) => !l.isEmpty).length} 条',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: StudioColors.muted,
                  ),
                ),
              ],
            ),
          ),
          TextButton(onPressed: onEdit, child: const Text('编辑')),
        ],
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({required this.plan, required this.lessonTitle});

  final LessonPlan plan;
  final String Function(String) lessonTitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: StudioColors.paper,
        border: Border.all(color: StudioColors.divider),
        borderRadius: const BorderRadius.all(Radius.circular(4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '案例 ${plan.example} · 范围 ${plan.scope}',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: StudioColors.ink,
            ),
          ),
          const SizedBox(height: 10),
          if (plan.lessons.isEmpty)
            const Text(
              '这个教案没有课时',
              style: TextStyle(fontSize: 13, color: StudioColors.muted),
            )
          else
            for (final lesson in plan.lessons) ...[
              Text(
                lesson.title.isEmpty
                    ? lessonTitle(lesson.lessonId)
                    : lesson.title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: StudioColors.ink,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '环节 ${lesson.checks.scenes} · 评分细则 ${lesson.checks.criteria}',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: StudioColors.muted,
                ),
              ),
              if (lesson.scenes.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  '环节：${lesson.scenes.join(' / ')}',
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: StudioColors.ink,
                  ),
                ),
              ],
              if (lesson.criteria.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  '评分细则：${lesson.criteria.join(' / ')}',
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: StudioColors.ink,
                  ),
                ),
              ],
              if (lesson != plan.lessons.last) const SizedBox(height: 12),
            ],
        ],
      ),
    );
  }
}
