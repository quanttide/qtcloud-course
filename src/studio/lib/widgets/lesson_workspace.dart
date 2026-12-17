import 'package:flutter/material.dart';
import 'package:quanttide_course/quanttide_course.dart' as qc;

/// 课时编辑工作区：课时字段 + 场景列表 + 验收标准列表。
class LessonWorkspace extends StatefulWidget {
  const LessonWorkspace({
    super.key,
    required this.lesson,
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
    required this.onBackToCourse,
  });

  final qc.Lesson lesson;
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
  final VoidCallback onBackToCourse;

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
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              TextButton.icon(
                onPressed: widget.onBackToCourse,
                icon: const Icon(Icons.arrow_back, size: 18),
                label: const Text('返回课程'),
              ),
              const Spacer(),
              Text(widget.lesson.id ?? '', style: theme.textTheme.bodySmall),
            ],
          ),
          const SizedBox(height: 8),
          Text('编辑课时', style: theme.textTheme.headlineSmall),
          const SizedBox(height: 16),
          TextField(
            key: const ValueKey('lesson-title'),
            controller: _title,
            decoration: const InputDecoration(
              labelText: '课时标题',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey('lesson-content'),
            controller: _content,
            decoration: const InputDecoration(
              labelText: '课件路径',
              helperText: '相对课程仓 profile 目录，如 prod/lesson1-story/index.html',
              border: OutlineInputBorder(),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
          ],
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: _saving ? null : _save,
                icon: const Icon(Icons.save_outlined),
                label: const Text('保存课时'),
              ),
              OutlinedButton.icon(
                onPressed: _saving ? null : widget.onDeleteLesson,
                icon: const Icon(Icons.delete_outline),
                label: const Text('删除课时'),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const Divider(),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                '场景 (${widget.scenes.length})',
                style: theme.textTheme.titleMedium,
              ),
              const Spacer(),
              FilledButton.tonalIcon(
                onPressed: widget.onAddScene,
                icon: const Icon(Icons.add),
                label: const Text('新建场景'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (widget.scenes.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text('这个课时还没有场景', style: theme.textTheme.bodyMedium),
            )
          else
            for (final scene in widget.scenes) ...[
              Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              scene.title ?? '(未命名场景)',
                              style: theme.textTheme.titleMedium,
                            ),
                          ),
                          Chip(label: Text('序号 ${scene.sortOrder ?? '-'}')),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${scene.id} · ${scene.slug}',
                        style: theme.textTheme.bodySmall,
                      ),
                      if (scene.body != null && scene.body!.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          scene.body!,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 12,
                        runSpacing: 4,
                        children: [
                          if (scene.videoUrl != null &&
                              scene.videoUrl!.isNotEmpty)
                            Text('视频：${scene.videoUrl}'),
                          if (scene.verifyTip != null &&
                              scene.verifyTip!.isNotEmpty)
                            Text('验证：${scene.verifyTip}'),
                          if (scene.fallback != null)
                            Text('救援：${scene.fallback!.title}'),
                          Text('步骤 ${scene.steps.length}'),
                          Text('分支 ${scene.choices.length}'),
                          if (scene.criteria.isNotEmpty)
                            Text('验收引用：${scene.criteria.join(', ')}'),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(
                            onPressed: () => widget.onEditScene(scene),
                            child: const Text('编辑场景'),
                          ),
                          TextButton(
                            onPressed: () => widget.onDeleteScene(scene),
                            child: const Text('删除场景'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          const SizedBox(height: 24),
          const Divider(),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                '验收标准 (${widget.criteria.length})',
                style: theme.textTheme.titleMedium,
              ),
              const Spacer(),
              FilledButton.tonalIcon(
                onPressed: widget.onAddCriterion,
                icon: const Icon(Icons.add),
                label: const Text('新建验收标准'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (widget.criteria.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text('这个课时还没有验收标准', style: theme.textTheme.bodyMedium),
            )
          else
            for (final criterion in widget.criteria) ...[
              Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              criterion.title,
                              style: theme.textTheme.titleMedium,
                            ),
                          ),
                          Chip(
                            label: Text(
                              criterion.sceneId == null
                                  ? '课时级'
                                  : _sceneLabel(criterion.sceneId!),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(criterion.description),
                      const SizedBox(height: 4),
                      Text(criterion.id, style: theme.textTheme.bodySmall),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(
                            onPressed: () => widget.onMoveCriterion(criterion),
                            child: const Text('移动归属'),
                          ),
                          TextButton(
                            onPressed: () => widget.onEditCriterion(criterion),
                            child: const Text('编辑验收标准'),
                          ),
                          TextButton(
                            onPressed: () =>
                                widget.onDeleteCriterion(criterion),
                            child: const Text('删除验收标准'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
        ],
      ),
    );
  }
}
