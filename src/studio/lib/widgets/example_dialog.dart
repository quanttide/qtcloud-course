import 'package:flutter/material.dart';

import '../models/studio_models.dart';
import '../theme/studio_theme.dart';

/// 例子版本编辑对话框：版本、说明与各课时填空。
Future<CourseExample?> showExampleDialog(
  BuildContext context, {
  required List<StudioLesson> lessons,
  CourseExample? example,
}) {
  return showDialog<CourseExample>(
    context: context,
    builder: (_) => _ExampleDialog(lessons: lessons, example: example),
  );
}

class _LessonFillDraft {
  _LessonFillDraft({String title = '', List<String> fills = const []})
    : titleController = TextEditingController(text: title),
      fillsController = TextEditingController(text: fills.join('\n'));

  final TextEditingController titleController;
  final TextEditingController fillsController;

  List<String> get fills => fillsController.text
      .split('\n')
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty)
      .toList();

  ExampleLesson toLesson() =>
      ExampleLesson(title: titleController.text.trim(), fills: fills);

  void dispose() {
    titleController.dispose();
    fillsController.dispose();
  }
}

class _ExampleDialog extends StatefulWidget {
  const _ExampleDialog({required this.lessons, this.example});

  final List<StudioLesson> lessons;
  final CourseExample? example;

  @override
  State<_ExampleDialog> createState() => _ExampleDialogState();
}

class _ExampleDialogState extends State<_ExampleDialog> {
  late final TextEditingController _version;
  late final TextEditingController _label;
  late final TextEditingController _workForm;
  final Map<String, _LessonFillDraft> _drafts = {};
  String? _error;

  bool get _editing => widget.example != null;

  @override
  void initState() {
    super.initState();
    final example = widget.example;
    _version = TextEditingController(text: example?.version ?? '');
    _label = TextEditingController(text: example?.label ?? '');
    _workForm = TextEditingController(text: example?.workForm ?? '');
    for (final lesson in widget.lessons) {
      final id = lesson.id;
      if (id == null || id.isEmpty) continue;
      final fill = example?.lessons[id];
      _drafts[id] = _LessonFillDraft(
        title: fill?.title ?? '',
        fills: fill?.fills ?? const [],
      );
    }
    for (final entry
        in (example?.lessons ?? const <String, ExampleLesson>{}).entries) {
      _drafts.putIfAbsent(
        entry.key,
        () => _LessonFillDraft(
          title: entry.value.title,
          fills: entry.value.fills,
        ),
      );
    }
  }

  @override
  void dispose() {
    _version.dispose();
    _label.dispose();
    _workForm.dispose();
    for (final draft in _drafts.values) {
      draft.dispose();
    }
    super.dispose();
  }

  String _lessonTitle(String lessonId) {
    for (final lesson in widget.lessons) {
      if (lesson.id == lessonId) return lesson.title;
    }
    return lessonId;
  }

  void _submit() {
    final version = _version.text.trim();
    if (version.isEmpty) {
      setState(() => _error = '例子版本不能为空');
      return;
    }
    if (version.contains('/')) {
      setState(() => _error = '例子版本不能包含斜杠');
      return;
    }
    final lessons = <String, ExampleLesson>{};
    for (final entry in _drafts.entries) {
      final lesson = entry.value.toLesson();
      if (!lesson.isEmpty) lessons[entry.key] = lesson;
    }
    Navigator.pop(
      context,
      CourseExample(
        id: widget.example?.id ?? '',
        courseId: widget.example?.courseId ?? '',
        version: version,
        label: _label.text.trim(),
        workForm: _workForm.text.trim(),
        lessons: lessons,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_editing ? '编辑例子版本' : '新建例子版本'),
      content: SizedBox(
        width: 640,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.65,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  key: const ValueKey('example-version'),
                  controller: _version,
                  readOnly: _editing,
                  decoration: InputDecoration(
                    labelText: '例子版本',
                    helperText: _editing
                        ? '版本创建后不可修改'
                        : '计划输入的版本标识，如 storefront',
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  key: const ValueKey('example-label'),
                  controller: _label,
                  decoration: const InputDecoration(labelText: '显示名'),
                ),
                const SizedBox(height: 14),
                TextField(
                  key: const ValueKey('example-workform'),
                  controller: _workForm,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: '贯穿作品',
                    helperText: '整门课共用的作品名物，如「门店主页与城市地图」',
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  '课时填空',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: StudioColors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  '每个课时可填例子版标题与名物；名物每行一条。',
                  style: TextStyle(fontSize: 12.5, color: StudioColors.muted),
                ),
                const SizedBox(height: 12),
                for (final entry in _drafts.entries) ...[
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: StudioColors.paper,
                      border: Border.all(color: StudioColors.divider),
                      borderRadius: const BorderRadius.all(Radius.circular(4)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          '${_lessonTitle(entry.key)}（${entry.key}）',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: StudioColors.ink,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          key: ValueKey('example-${entry.key}-title'),
                          controller: entry.value.titleController,
                          decoration: const InputDecoration(
                            labelText: '例子版课时标题',
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          key: ValueKey('example-${entry.key}-fills'),
                          controller: entry.value.fillsController,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            labelText: '名物填空',
                            helperText: '每行一条，如「壳＝城市地图」',
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  StudioErrorText(_error!),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('取消'),
        ),
        FilledButton(onPressed: _submit, child: const Text('保存例子')),
      ],
    );
  }
}
