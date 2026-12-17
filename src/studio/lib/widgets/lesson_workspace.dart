import 'package:flutter/material.dart';
import 'package:quanttide_course/quanttide_course.dart' as qc;

import '../theme/studio_theme.dart';

/// 课时工作区：三段式组织（课时信息 / 学习场景 / 验收标准）。
class LessonWorkspace extends StatefulWidget {
  const LessonWorkspace({
    super.key,
    required this.lesson,
    required this.lessonIndex,
    required this.scenes,
    required this.criteria,
    required this.onSaveLesson,
    required this.onDeleteLesson,
    required this.onAddScene,
    required this.onEditScene,
    required this.onDeleteScene,
    required this.onAddCriterion,
    required this.onEditCriterion,
    required this.onMoveCriterion,
    required this.onDeleteCriterion,
  });

  final qc.Lesson lesson;
  final int lessonIndex;
  final List<qc.Scene> scenes;
  final List<qc.Criterion> criteria;
  final Future<void> Function(qc.Lesson) onSaveLesson;
  final Future<void> Function() onDeleteLesson;
  final VoidCallback onAddScene;
  final ValueChanged<qc.Scene> onEditScene;
  final ValueChanged<qc.Scene> onDeleteScene;
  final VoidCallback onAddCriterion;
  final ValueChanged<qc.Criterion> onEditCriterion;
  final ValueChanged<qc.Criterion> onMoveCriterion;
  final ValueChanged<qc.Criterion> onDeleteCriterion;

  @override
  State<LessonWorkspace> createState() => _LessonWorkspaceState();
}

class _LessonWorkspaceState extends State<LessonWorkspace> {
  late final TextEditingController _title;
  late final TextEditingController _content;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.lesson.title);
    _content = TextEditingController(text: widget.lesson.content);
  }

  @override
  void didUpdateWidget(covariant LessonWorkspace oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.lesson.id != widget.lesson.id) {
      _title.text = widget.lesson.title;
      _content.text = widget.lesson.content;
      _error = null;
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _content.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final title = _title.text.trim();
    final content = _content.text.trim();
    if (title.isEmpty || content.isEmpty) {
      setState(() => _error = '课时标题与课件路径都要填写');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onSaveLesson(
        qc.Lesson(
          title: title,
          id: widget.lesson.id,
          courseId: widget.lesson.courseId,
          content: content,
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _sceneLabel(String sceneId) {
    for (final scene in widget.scenes) {
      if (scene.id == sceneId) {
        return '场景：${scene.title ?? scene.slug}';
      }
    }
    return '场景：$sceneId';
  }

  @override
  Widget build(BuildContext context) {
    final lessonId = widget.lesson.id ?? '';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 920),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 一、课时信息
              _SectionSurface(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 12,
                      runSpacing: 6,
                      children: [
                        StudioEyebrow(
                          'LESSON / ${formatIndex(widget.lessonIndex)}',
                        ),
                        if (lessonId.isNotEmpty)
                          Text(
                            lessonId,
                            style: const TextStyle(
                              fontSize: 12,
                              color: StudioColors.muted,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      widget.lesson.title,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.4,
                        color: StudioColors.ink,
                      ),
                    ),
                    const SizedBox(height: 18),
                    TextField(
                      key: const ValueKey('lesson-title'),
                      controller: _title,
                      decoration: const InputDecoration(labelText: '课时标题'),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      key: const ValueKey('lesson-content'),
                      controller: _content,
                      decoration: const InputDecoration(
                        labelText: '课件路径',
                        helperText:
                            '相对课程仓 profile 目录，如 prod/lesson1-story/index.html',
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 10),
                      StudioErrorText(_error!),
                    ],
                    const SizedBox(height: 18),
                    Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        FilledButton(
                          onPressed: _saving ? null : _save,
                          child: const Text('保存课时'),
                        ),
                        StudioDangerOutlinedButton(
                          label: '删除课时',
                          onPressed: _saving ? null : widget.onDeleteLesson,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // 二、学习场景（按序号编排的内容章节）
              _SectionSurface(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        Text(
                          '学习场景 (${widget.scenes.length})',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: StudioColors.ink,
                          ),
                        ),
                        FilledButton.tonalIcon(
                          onPressed: widget.onAddScene,
                          style: FilledButton.styleFrom(
                            backgroundColor: StudioColors.softBlue,
                            foregroundColor: StudioColors.cobalt,
                            elevation: 0,
                            shape: const RoundedRectangleBorder(
                              borderRadius: BorderRadius.all(
                                Radius.circular(4),
                              ),
                            ),
                          ),
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text('新建场景'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (widget.scenes.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 20),
                        child: Text(
                          '这个课时还没有场景',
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
                            for (var i = 0; i < widget.scenes.length; i++) ...[
                              if (i > 0) const Divider(),
                              _SceneChapterRow(
                                index: i + 1,
                                scene: widget.scenes[i],
                                onEdit: () =>
                                    widget.onEditScene(widget.scenes[i]),
                                onDelete: () =>
                                    widget.onDeleteScene(widget.scenes[i]),
                              ),
                            ],
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // 三、验收标准
              _SectionSurface(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        Text(
                          '验收标准 (${widget.criteria.length})',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: StudioColors.ink,
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: widget.onAddCriterion,
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text('新建验收标准'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (widget.criteria.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 20),
                        child: Text(
                          '这个课时还没有验收标准',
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
                            for (
                              var i = 0;
                              i < widget.criteria.length;
                              i++
                            ) ...[
                              if (i > 0) const Divider(),
                              _CriterionRow(
                                criterion: widget.criteria[i],
                                scopeLabel: widget.criteria[i].sceneId == null
                                    ? '课时级'
                                    : _sceneLabel(widget.criteria[i].sceneId!),
                                onMove: () =>
                                    widget.onMoveCriterion(widget.criteria[i]),
                                onEdit: () =>
                                    widget.onEditCriterion(widget.criteria[i]),
                                onDelete: () => widget.onDeleteCriterion(
                                  widget.criteria[i],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionSurface extends StatelessWidget {
  const _SectionSurface({required this.child});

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

class _SceneChapterRow extends StatefulWidget {
  const _SceneChapterRow({
    required this.index,
    required this.scene,
    required this.onEdit,
    required this.onDelete,
  });

  final int index;
  final qc.Scene scene;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  State<_SceneChapterRow> createState() => _SceneChapterRowState();
}

class _SceneChapterRowState extends State<_SceneChapterRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final scene = widget.scene;
    final title = scene.title ?? '(未命名场景)';
    final body = scene.body?.trim() ?? '';

    final summaryParts = <String>[
      '步骤 ${scene.steps.length}',
      '分支 ${scene.choices.length}',
      if (scene.criteria.isNotEmpty) '验收引用 ${scene.criteria.join(', ')}',
      if (scene.videoUrl != null && scene.videoUrl!.isNotEmpty) '含视频',
      if (scene.fallback != null) '含救援方案',
    ];

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onEdit,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          color: _hovered ? StudioColors.softBlue : StudioColors.surface,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 40,
                child: Text(
                  formatIndex(scene.sortOrder ?? widget.index),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: StudioColors.cobalt,
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 12,
                      runSpacing: 4,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: StudioColors.ink,
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            TextButton(
                              onPressed: widget.onEdit,
                              child: const Text('编辑'),
                            ),
                            TextButton(
                              onPressed: widget.onDelete,
                              style: TextButton.styleFrom(
                                foregroundColor: StudioColors.danger,
                              ),
                              child: const Text('删除'),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${scene.id} · ${scene.slug}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: StudioColors.muted,
                      ),
                    ),
                    if (body.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        body,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          height: 1.55,
                          color: StudioColors.ink,
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Text(
                      summaryParts.join(' · '),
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
        ),
      ),
    );
  }
}

class _CriterionRow extends StatelessWidget {
  const _CriterionRow({
    required this.criterion,
    required this.scopeLabel,
    required this.onMove,
    required this.onEdit,
    required this.onDelete,
  });

  final qc.Criterion criterion;
  final String scopeLabel;
  final VoidCallback onMove;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                criterion.title,
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: StudioColors.ink,
                ),
              ),
              StudioTag(scopeLabel),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            criterion.description,
            style: const TextStyle(
              fontSize: 14,
              height: 1.55,
              color: StudioColors.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            criterion.id,
            style: const TextStyle(fontSize: 12, color: StudioColors.muted),
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerRight,
            child: Wrap(
              spacing: 4,
              children: [
                TextButton(onPressed: onMove, child: const Text('移动归属')),
                TextButton(onPressed: onEdit, child: const Text('编辑')),
                TextButton(
                  onPressed: onDelete,
                  style: TextButton.styleFrom(
                    foregroundColor: StudioColors.danger,
                  ),
                  child: const Text('删除'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
