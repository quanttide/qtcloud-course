import 'package:flutter/material.dart';

import '../models/studio_models.dart';
import '../theme/studio_theme.dart';
import 'card_list_editor.dart';

/// 课程表单：新建课程 / 编辑课程信息（含课程需求与课程意图卡片）。
class CourseEditor extends StatefulWidget {
  const CourseEditor({
    super.key,
    this.course,
    this.courseIndex,
    this.levels = const [],
    required this.onSave,
    this.onCancel,
  });

  final StudioCourse? course;
  final int? courseIndex;
  final List<CourseLevel> levels;
  final Future<void> Function(StudioCourse) onSave;
  final VoidCallback? onCancel;

  @override
  State<CourseEditor> createState() => _CourseEditorState();
}

class _CourseEditorState extends State<CourseEditor> {
  late final TextEditingController _title;
  late final TextEditingController _name;
  late final TextEditingController _description;
  late String _level;
  late bool _online;
  final List<CardDraft> _requirement = [];
  final List<CardDraft> _intent = [];
  bool _saving = false;
  String? _error;

  bool get _editing => widget.course != null;

  @override
  void initState() {
    super.initState();
    final course = widget.course;
    _title = TextEditingController(text: course?.title ?? '');
    _name = TextEditingController(text: course?.name ?? '');
    _description = TextEditingController(text: course?.description ?? '');
    _level = course?.level ?? (widget.levels.isNotEmpty ? widget.levels.first.key : '');
    _online = course?.online ?? false;
    for (final card in course?.requirement ?? const <TeachingCard>[]) {
      _requirement.add(CardDraft(title: card.title, content: card.content));
    }
    for (final card in course?.intent ?? const <TeachingCard>[]) {
      _intent.add(CardDraft(title: card.title, content: card.content));
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _name.dispose();
    _description.dispose();
    for (final draft in _requirement) {
      draft.dispose();
    }
    for (final draft in _intent) {
      draft.dispose();
    }
    super.dispose();
  }

  void _addDraft(List<CardDraft> drafts) {
    setState(() => drafts.add(CardDraft()));
  }

  void _removeDraft(List<CardDraft> drafts, int index) {
    setState(() {
      drafts.removeAt(index).dispose();
    });
  }

  List<TeachingCard> _collect(List<CardDraft> drafts) => drafts
      .map((draft) => draft.toCard())
      .where((card) => !card.isEmpty)
      .toList();

  Future<void> _save() async {
    final title = _title.text.trim();
    final name = _name.text.trim();
    if (title.isEmpty || name.isEmpty) {
      setState(() => _error = '课程标题与路由短名都要填写');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onSave(
        StudioCourse(
          id: widget.course?.id ?? '',
          title: title,
          name: name,
          level: _level,
          description: _description.text.trim(),
          online: _online,
          requirement: _collect(_requirement),
          intent: _collect(_intent),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final eyebrow = _editing
        ? '课程 / ${formatIndex(widget.courseIndex ?? 1)} · 编辑'
        : '新建课程';
    final levelLabels = <String, String>{
      for (final level in widget.levels)
        if (level.enabled) level.key: level.display,
    };
    if (_level.isNotEmpty && !levelLabels.containsKey(_level)) {
      levelLabels[_level] = levelDisplay(widget.levels, _level);
    }
    if (_level.isEmpty) {
      levelLabels[''] = '未指定学年';
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: StudioColors.surface,
              border: Border.all(color: StudioColors.divider),
              borderRadius: const BorderRadius.all(Radius.circular(4)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                StudioEyebrow(eyebrow),
                const SizedBox(height: 8),
                Text(
                  _editing ? '编辑课程信息' : '新建课程',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4,
                    color: StudioColors.ink,
                  ),
                ),
                const SizedBox(height: 24),
                TextField(
                  key: const ValueKey('course-title'),
                  controller: _title,
                  decoration: const InputDecoration(labelText: '课程标题'),
                ),
                const SizedBox(height: 16),
                TextField(
                  key: const ValueKey('course-name'),
                  controller: _name,
                  decoration: const InputDecoration(
                    labelText: '路由短名',
                    helperText: '学员站地址 /courses/<name>，建议与标题分开',
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _level,
                  decoration: const InputDecoration(labelText: '学年'),
                  items: [
                    for (final entry in levelLabels.entries)
                      DropdownMenuItem(value: entry.key, child: Text(entry.value)),
                  ],
                  onChanged: (value) => setState(() => _level = value ?? ''),
                ),
                const SizedBox(height: 16),
                TextField(
                  key: const ValueKey('course-description'),
                  controller: _description,
                  maxLines: 4,
                  decoration: const InputDecoration(labelText: '课程介绍'),
                ),
                const SizedBox(height: 12),
                Material(
                  type: MaterialType.transparency,
                  child: SwitchListTile(
                    key: const ValueKey('course-online'),
                    contentPadding: EdgeInsets.zero,
                    title: const Text('上架课堂'),
                    subtitle: const Text('开启后课程下发到课堂（online: true）'),
                    value: _online,
                    onChanged: (value) => setState(() => _online = value),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  '课程需求',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: StudioColors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  '课程要解决的真实问题，按卡片组织。',
                  style: TextStyle(fontSize: 13, color: StudioColors.muted),
                ),
                const SizedBox(height: 12),
                CardListEditor(
                  prefix: 'requirement',
                  drafts: _requirement,
                  emptyHint: '还没有需求卡片',
                  onAdd: () => _addDraft(_requirement),
                  onRemove: (index) => _removeDraft(_requirement, index),
                ),
                const SizedBox(height: 20),
                const Text(
                  '课程意图',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: StudioColors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  '课程希望带来的转变，作为计划组装的判断依据。',
                  style: TextStyle(fontSize: 13, color: StudioColors.muted),
                ),
                const SizedBox(height: 12),
                CardListEditor(
                  prefix: 'intent',
                  drafts: _intent,
                  emptyHint: '还没有意图卡片',
                  onAdd: () => _addDraft(_intent),
                  onRemove: (index) => _removeDraft(_intent, index),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  StudioErrorText(_error!),
                ],
                const SizedBox(height: 24),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    FilledButton(
                      onPressed: _saving ? null : _save,
                      child: const Text('保存课程'),
                    ),
                    if (widget.onCancel != null)
                      TextButton(
                        onPressed: _saving ? null : widget.onCancel,
                        child: Text(_editing ? '取消' : '取消新建'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
