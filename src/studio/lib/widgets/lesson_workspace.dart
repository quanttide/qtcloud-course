import 'package:flutter/material.dart';
import 'package:quanttide_course/quanttide_course.dart' as qc;

import '../models/studio_models.dart';
import '../theme/studio_theme.dart';

/// 课时工作区：场景为主内容，课时信息与教学层为辅助信息（只读）。
///
/// 默认展示态；点击「编辑课时信息」进入编辑态，统一随「保存课时」提交。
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
    required this.onViewScene,
    required this.onDeleteScene,
    required this.onAddCriterion,
    required this.onEditCriterion,
    required this.onMoveCriterion,
    required this.onDeleteCriterion,
    required this.examples,
    required this.onPreviewPrompt,
  });

  final StudioLesson lesson;
  final int lessonIndex;
  final List<qc.Scene> scenes;
  final List<qc.Criterion> criteria;
  final Future<bool> Function(StudioLesson) onSaveLesson;
  final Future<void> Function() onDeleteLesson;
  final VoidCallback onAddScene;
  final ValueChanged<qc.Scene> onViewScene;
  final ValueChanged<qc.Scene> onDeleteScene;
  final VoidCallback onAddCriterion;
  final ValueChanged<qc.Criterion> onEditCriterion;
  final ValueChanged<qc.Criterion> onMoveCriterion;
  final ValueChanged<qc.Criterion> onDeleteCriterion;
  final List<CourseExample> examples;
  final ValueChanged<String> onPreviewPrompt;

  @override
  State<LessonWorkspace> createState() => _LessonWorkspaceState();
}

class _LessonWorkspaceState extends State<LessonWorkspace> {
  late final TextEditingController _title;
  late final TextEditingController _content;
  late final TextEditingController _requirementTitle;
  late final TextEditingController _requirementContent;
  late final TextEditingController _intentTitle;
  late final TextEditingController _intentContent;
  late final TextEditingController _blueprintScenes;
  late final TextEditingController _blueprintCriteria;
  late final TextEditingController _blueprintConstraints;
  String? _exampleVersion;
  bool _published = false;
  bool _editing = false;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController();
    _content = TextEditingController();
    _requirementTitle = TextEditingController();
    _requirementContent = TextEditingController();
    _intentTitle = TextEditingController();
    _intentContent = TextEditingController();
    _blueprintScenes = TextEditingController();
    _blueprintCriteria = TextEditingController();
    _blueprintConstraints = TextEditingController();
    _fillControllersFromLesson();
    _syncExampleVersion();
  }

  @override
  void didUpdateWidget(covariant LessonWorkspace oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncExampleVersion();
    if (oldWidget.lesson.id != widget.lesson.id ||
        (!_editing && oldWidget.lesson != widget.lesson)) {
      _fillControllersFromLesson();
      _error = null;
      if (oldWidget.lesson.id != widget.lesson.id) _editing = false;
    }
  }

  void _fillControllersFromLesson() {
    final lesson = widget.lesson;
    _title.text = lesson.title;
    _content.text = lesson.content;
    _published = lesson.status == 'published';
    _requirementTitle.text = lesson.requirement?.title ?? '';
    _requirementContent.text = lesson.requirement?.content ?? '';
    _intentTitle.text = lesson.intent?.title ?? '';
    _intentContent.text = lesson.intent?.content ?? '';
    final blueprint = lesson.blueprint;
    _blueprintScenes.text = (blueprint?.scenes ?? const []).join('\n');
    _blueprintCriteria.text = (blueprint?.criteria ?? const []).join('\n');
    _blueprintConstraints.text = (blueprint?.constraints ?? const []).join(
      '\n',
    );
  }

  void _syncExampleVersion() {
    final versions = widget.examples.map((e) => e.version).toList();
    if (_exampleVersion != null && versions.contains(_exampleVersion)) return;
    _exampleVersion = versions.isEmpty ? null : versions.first;
  }

  @override
  void dispose() {
    _title.dispose();
    _content.dispose();
    _requirementTitle.dispose();
    _requirementContent.dispose();
    _intentTitle.dispose();
    _intentContent.dispose();
    _blueprintScenes.dispose();
    _blueprintCriteria.dispose();
    _blueprintConstraints.dispose();
    super.dispose();
  }

  List<String> _lines(String raw) => raw
      .split('\n')
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty)
      .toList();

  TeachingCard? _singleCard(
    TextEditingController title,
    TextEditingController content,
  ) {
    final card = TeachingCard(
      title: title.text.trim(),
      content: content.text.trim(),
    );
    return card.isEmpty ? null : card;
  }

  void _startEditingLesson() {
    setState(() {
      _fillControllersFromLesson();
      _error = null;
      _editing = true;
    });
  }

  void _cancelEditingLesson() {
    setState(() => _editing = false);
  }

  Future<void> _save() async {
    final title = _title.text.trim();
    final content = _content.text.trim();
    if (title.isEmpty || content.isEmpty) {
      setState(() => _error = '课时标题与课件路径都要填写');
      return;
    }
    final blueprint = LessonBlueprint(
      scenes: _lines(_blueprintScenes.text),
      criteria: _lines(_blueprintCriteria.text),
      constraints: _lines(_blueprintConstraints.text),
    );
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final ok = await widget.onSaveLesson(
        StudioLesson(
          title: title,
          id: widget.lesson.id,
          courseId: widget.lesson.courseId,
          content: content,
          status: _published ? 'published' : 'draft',
          requirement: _singleCard(_requirementTitle, _requirementContent),
          intent: _singleCard(_intentTitle, _intentContent),
          blueprint: blueprint.isEmpty ? null : blueprint,
        ),
      );
      if (ok && mounted) setState(() => _editing = false);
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
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 1000;
        final padding = wide ? 32.0 : 20.0;
        return SingleChildScrollView(
          padding: EdgeInsets.all(padding),
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: wide ? 1180 : 920),
              child: _editing ? _buildEditor() : _buildDisplay(wide: wide),
            ),
          ),
        );
      },
    );
  }

  // ── 展示态 ──────────────────────────────────────────────────

  Widget _buildDisplay({required bool wide}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildLessonHeader(),
        const SizedBox(height: 24),
        if (wide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildScenesSection(),
                    const SizedBox(height: 24),
                    _buildCriteriaSection(),
                  ],
                ),
              ),
              const SizedBox(width: 24),
              SizedBox(
                width: 320,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildLessonInfoCard(),
                    const SizedBox(height: 20),
                    _buildTeachingCard(),
                  ],
                ),
              ),
            ],
          )
        else
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildScenesSection(),
              const SizedBox(height: 20),
              _buildCriteriaSection(),
              const SizedBox(height: 20),
              _buildLessonInfoCard(),
              const SizedBox(height: 20),
              _buildTeachingCard(),
            ],
          ),
      ],
    );
  }

  Widget _buildLessonHeader() {
    final lessonId = widget.lesson.id ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 6,
          children: [
            StudioEyebrow('课时 / ${formatIndex(widget.lessonIndex)}'),
            if (lessonId.isNotEmpty)
              Text(
                lessonId,
                style: const TextStyle(fontSize: 12, color: StudioColors.muted),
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
        const SizedBox(height: 14),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              key: const ValueKey('lesson-edit-button'),
              onPressed: _saving ? null : _startEditingLesson,
              icon: const Icon(Icons.edit_outlined, size: 18),
              label: const Text('编辑课时信息'),
            ),
            StudioDangerOutlinedButton(
              label: '删除课时',
              onPressed: _saving ? null : widget.onDeleteLesson,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildLessonInfoCard() {
    final content = widget.lesson.content.trim();
    return _SectionSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _SectionTitle('课时信息'),
          const SizedBox(height: 14),
          _InfoLine(label: '课件路径', value: content.isEmpty ? '—' : content),
          const SizedBox(height: 10),
          _InfoLine(
            label: '课时 ID',
            value: (widget.lesson.id ?? '').isEmpty ? '—' : widget.lesson.id!,
          ),
          const SizedBox(height: 10),
          _InfoLine(
            label: '课堂状态',
            value: widget.lesson.status == 'published' ? '已上架' : '未上架',
          ),
        ],
      ),
    );
  }

  Widget _buildTeachingCard() {
    final lesson = widget.lesson;
    final blueprint = lesson.blueprint;
    final hasBlueprint = blueprint != null && !blueprint.isEmpty;

    return _SectionSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _SectionTitle('教学层'),
          const SizedBox(height: 14),
          _TeachingCardView(label: '课时需求', card: lesson.requirement),
          const SizedBox(height: 14),
          _TeachingCardView(label: '课时意图', card: lesson.intent),
          const SizedBox(height: 14),
          const StudioEyebrow('课时蓝图'),
          const SizedBox(height: 6),
          if (!hasBlueprint)
            const _MutedText('还没有填写课时蓝图')
          else ...[
            _BlueprintLines(label: '场景骨架', lines: blueprint.scenes),
            _BlueprintLines(label: '验收文案', lines: blueprint.criteria),
            if (blueprint.constraints.isNotEmpty)
              _BlueprintLines(label: '约束', lines: blueprint.constraints),
          ],
          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 14),
          if (widget.examples.isEmpty)
            const _MutedText('先在课程详情创建例子版本，才能预览提示词。')
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DropdownButtonFormField<String>(
                  key: ValueKey('prompt-example-${_exampleVersion ?? ''}'),
                  initialValue: _exampleVersion,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: '提示词预览：例子版本'),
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
                  onChanged: (value) => setState(() => _exampleVersion = value),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  key: const ValueKey('lesson-preview-prompt'),
                  onPressed: _exampleVersion == null
                      ? null
                      : () => widget.onPreviewPrompt(_exampleVersion!),
                  icon: const Icon(Icons.preview_outlined, size: 18),
                  label: const Text('预览提示词'),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildScenesSection() {
    return _SectionSurface(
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
                '场景 (${widget.scenes.length})',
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
                    borderRadius: BorderRadius.all(Radius.circular(4)),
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
                style: TextStyle(fontSize: 14, color: StudioColors.muted),
              ),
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
                  for (var i = 0; i < widget.scenes.length; i++) ...[
                    if (i > 0) const Divider(),
                    _SceneChapterRow(
                      index: i + 1,
                      scene: widget.scenes[i],
                      onView: () => widget.onViewScene(widget.scenes[i]),
                      onDelete: () => widget.onDeleteScene(widget.scenes[i]),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCriteriaSection() {
    return _SectionSurface(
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
                style: TextStyle(fontSize: 14, color: StudioColors.muted),
              ),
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
                  for (var i = 0; i < widget.criteria.length; i++) ...[
                    if (i > 0) const Divider(),
                    _CriterionRow(
                      criterion: widget.criteria[i],
                      scopeLabel: widget.criteria[i].sceneId == null
                          ? '课时级'
                          : _sceneLabel(widget.criteria[i].sceneId!),
                      onMove: () => widget.onMoveCriterion(widget.criteria[i]),
                      onEdit: () => widget.onEditCriterion(widget.criteria[i]),
                      onDelete: () =>
                          widget.onDeleteCriterion(widget.criteria[i]),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  // ── 编辑态（课时信息 + 教学层，统一保存） ────────────────────────

  Widget _buildEditor() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const StudioEyebrow('课时 / 编辑'),
        const SizedBox(height: 8),
        const Text(
          '编辑课时信息',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.4,
            color: StudioColors.ink,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          '课时信息与教学层随「保存课时」统一提交。',
          style: TextStyle(fontSize: 13, color: StudioColors.muted),
        ),
        const SizedBox(height: 20),
        _SectionSurface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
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
              const SizedBox(height: 12),
              Material(
                type: MaterialType.transparency,
                child: SwitchListTile(
                  key: const ValueKey('lesson-status'),
                  contentPadding: EdgeInsets.zero,
                  title: const Text('上架课堂'),
                  subtitle: const Text('开启后课时下发到课堂（status: published）'),
                  value: _published,
                  onChanged: (value) => setState(() => _published = value),
                ),
              ),
              const SizedBox(height: 12),
              const _SectionTitle('教学层'),
              const SizedBox(height: 4),
              const _MutedText('课时需求、课时意图与课时蓝图随课时保存，供计划组装使用。'),
              const SizedBox(height: 14),
              TextField(
                key: const ValueKey('lesson-requirement-title'),
                controller: _requirementTitle,
                decoration: const InputDecoration(labelText: '课时需求标题'),
              ),
              const SizedBox(height: 10),
              TextField(
                key: const ValueKey('lesson-requirement-content'),
                controller: _requirementContent,
                maxLines: 3,
                decoration: const InputDecoration(labelText: '课时需求'),
              ),
              const SizedBox(height: 14),
              TextField(
                key: const ValueKey('lesson-intent-title'),
                controller: _intentTitle,
                decoration: const InputDecoration(labelText: '课时意图标题'),
              ),
              const SizedBox(height: 10),
              TextField(
                key: const ValueKey('lesson-intent-content'),
                controller: _intentContent,
                maxLines: 3,
                decoration: const InputDecoration(labelText: '课时意图'),
              ),
              const SizedBox(height: 14),
              TextField(
                key: const ValueKey('lesson-blueprint-scenes'),
                controller: _blueprintScenes,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: '课时蓝图：场景骨架',
                  helperText: '每行一条；槽位写「（××随例子）」',
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                key: const ValueKey('lesson-blueprint-criteria'),
                controller: _blueprintCriteria,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: '课时蓝图：验收文案',
                  helperText: '每行一条',
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                key: const ValueKey('lesson-blueprint-constraints'),
                controller: _blueprintConstraints,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: '课时蓝图：约束',
                  helperText: '每行一条，可留空',
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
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
                  TextButton(
                    onPressed: _saving ? null : _cancelEditingLesson,
                    child: const Text('取消'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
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

class _MutedText extends StatelessWidget {
  const _MutedText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(fontSize: 13.5, color: StudioColors.muted),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: StudioColors.muted),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13.5,
            height: 1.5,
            color: StudioColors.ink,
          ),
        ),
      ],
    );
  }
}

class _TeachingCardView extends StatelessWidget {
  const _TeachingCardView({required this.label, this.card});

  final String label;
  final TeachingCard? card;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        StudioEyebrow(label),
        const SizedBox(height: 6),
        if (card == null || card!.isEmpty)
          const _MutedText('还没有填写')
        else ...[
          if (card!.title.trim().isNotEmpty) ...[
            Text(
              card!.title,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: StudioColors.ink,
              ),
            ),
            const SizedBox(height: 3),
          ],
          Text(
            card!.content,
            style: const TextStyle(
              fontSize: 13.5,
              height: 1.55,
              color: StudioColors.ink,
            ),
          ),
        ],
      ],
    );
  }
}

class _BlueprintLines extends StatelessWidget {
  const _BlueprintLines({required this.label, required this.lines});

  final String label;
  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: StudioColors.muted),
          ),
          const SizedBox(height: 2),
          if (lines.isEmpty)
            const _MutedText('—')
          else
            for (final line in lines)
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text(
                  '· $line',
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: StudioColors.ink,
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

class _SceneChapterRow extends StatefulWidget {
  const _SceneChapterRow({
    required this.index,
    required this.scene,
    required this.onView,
    required this.onDelete,
  });

  final int index;
  final qc.Scene scene;
  final VoidCallback onView;
  final VoidCallback onDelete;

  @override
  State<_SceneChapterRow> createState() => _SceneChapterRowState();
}

class _SceneChapterRowState extends State<_SceneChapterRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final scene = widget.scene;
    final title = scene.title?.trim().isNotEmpty == true
        ? scene.title!
        : '(未命名场景)';
    final body = scene.body?.trim() ?? '';

    final summaryParts = <String>[
      '步骤 ${scene.steps.length}',
      '分支 ${scene.choices.length}',
      if (scene.criteria.isNotEmpty) '验收标准 ${scene.criteria.join(', ')}',
      if (scene.videoUrl != null && scene.videoUrl!.isNotEmpty) '含视频',
      if (scene.fallback != null) '含救援方案',
    ];

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onView,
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
                              onPressed: widget.onView,
                              child: const Text('查看'),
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
