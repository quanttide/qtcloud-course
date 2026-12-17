import 'package:flutter/material.dart';
import 'package:quanttide_course/quanttide_course.dart' as qc;

import 'confirm.dart';

/// 课程表单：新建 / 编辑课程。
class CourseEditor extends StatefulWidget {
  const CourseEditor({
    super.key,
    this.course,
    required this.onSave,
    this.onDelete,
    this.onCancel,
  });

  final qc.Course? course;
  final Future<void> Function(qc.Course) onSave;
  final Future<void> Function()? onDelete;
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

  Future<void> _delete() async {
    final onDelete = widget.onDelete;
    if (onDelete == null) return;
    if (!await confirmDelete(
      context,
      '课程',
      impact: '将连同该课程下的全部课时、场景与验收标准一并删除。',
    )) {
      return;
    }
    setState(() => _saving = true);
    try {
      await onDelete();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _editing ? '编辑课程' : '新建课程',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 16),
          TextField(
            key: const ValueKey('course-title'),
            controller: _title,
            decoration: const InputDecoration(
              labelText: '课程标题',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey('course-name'),
            controller: _name,
            decoration: const InputDecoration(
              labelText: '路由短名',
              helperText: '站内地址 /courses/<name>，与显示名分开',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _level,
            decoration: const InputDecoration(
              labelText: '所属段',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final level in qc.levels)
                DropdownMenuItem(value: level, child: Text(level)),
            ],
            onChanged: (value) =>
                setState(() => _level = value ?? qc.levels.first),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey('course-description'),
            controller: _description,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: '课程介绍',
              border: OutlineInputBorder(),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: _saving ? null : _save,
                icon: const Icon(Icons.save_outlined),
                label: const Text('保存课程'),
              ),
              if (_editing)
                OutlinedButton.icon(
                  onPressed: _saving ? null : _delete,
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('删除课程'),
                ),
              if (!_editing && widget.onCancel != null)
                TextButton(
                  onPressed: _saving ? null : widget.onCancel,
                  child: const Text('取消新建'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
