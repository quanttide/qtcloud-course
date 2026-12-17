import 'package:flutter/material.dart';
import 'package:quanttide_course/quanttide_course.dart' as qc;

import '../theme/studio_theme.dart';

/// 课程表单：新建课程 / 编辑课程信息。
class CourseEditor extends StatefulWidget {
  const CourseEditor({
    super.key,
    this.course,
    this.courseIndex,
    required this.onSave,
    this.onCancel,
  });

  final qc.Course? course;
  final int? courseIndex;
  final Future<void> Function(qc.Course) onSave;
  final VoidCallback? onCancel;

  @override
  State<CourseEditor> createState() => _CourseEditorState();
}

class _CourseEditorState extends State<CourseEditor> {
  late final TextEditingController _title;
  late final TextEditingController _name;
  late final TextEditingController _description;
  late String _level;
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
    _level = course?.level ?? qc.levels.first;
  }

  @override
  void dispose() {
    _title.dispose();
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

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
        qc.Course(
          id: widget.course?.id ?? '',
          title: title,
          name: name,
          level: _level,
          description: _description.text.trim(),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final eyebrow = _editing
        ? 'COURSE / ${formatIndex(widget.courseIndex ?? 1)} · EDIT'
        : 'WORKSPACE / NEW COURSE';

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
                  decoration: const InputDecoration(labelText: '所属段'),
                  items: [
                    for (final level in qc.levels)
                      DropdownMenuItem(value: level, child: Text(level)),
                  ],
                  onChanged: (value) =>
                      setState(() => _level = value ?? qc.levels.first),
                ),
                const SizedBox(height: 16),
                TextField(
                  key: const ValueKey('course-description'),
                  controller: _description,
                  maxLines: 4,
                  decoration: const InputDecoration(labelText: '课程介绍'),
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
