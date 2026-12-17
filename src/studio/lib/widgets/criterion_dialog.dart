import 'package:flutter/material.dart';
import 'package:quanttide_course/quanttide_course.dart' as qc;

/// 新建 / 编辑验收标准对话框。
///
/// 新建时可选课时级或挂在某个场景下；编辑时沿用原归属（provider 更新接口保留原归属）。
Future<qc.Criterion?> showCriterionDialog(
  BuildContext context, {
  required String lessonId,
  required List<qc.Scene> scenes,
  qc.Criterion? criterion,
}) {
  return showDialog<qc.Criterion>(
    context: context,
    builder: (_) => _CriterionDialog(
      lessonId: lessonId,
      scenes: scenes,
      criterion: criterion,
    ),
  );
}

class _CriterionDialog extends StatefulWidget {
  const _CriterionDialog({
    required this.lessonId,
    required this.scenes,
    this.criterion,
  });

  final String lessonId;
  final List<qc.Scene> scenes;
  final qc.Criterion? criterion;

  @override
  State<_CriterionDialog> createState() => _CriterionDialogState();
}

class _CriterionDialogState extends State<_CriterionDialog> {
  late final TextEditingController _title;
  late final TextEditingController _description;
  String _scope = '';
  String? _error;

  bool get _editing => widget.criterion != null;

  @override
  void initState() {
    super.initState();
    final criterion = widget.criterion;
    _title = TextEditingController(text: criterion?.title ?? '');
    _description = TextEditingController(text: criterion?.description ?? '');
    _scope = criterion?.sceneId ?? '';
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  void _submit() {
    final title = _title.text.trim();
    final description = _description.text.trim();
    if (title.isEmpty || description.isEmpty) {
      setState(() => _error = '标准名称与判定规则都要填写');
      return;
    }
    final sceneId = _editing ? widget.criterion!.sceneId : _scope;
    Navigator.pop(
      context,
      qc.Criterion(
        id: widget.criterion?.id ?? '',
        lessonId: widget.lessonId,
        sceneId: sceneId != null && sceneId.isNotEmpty ? sceneId : null,
        title: title,
        description: description,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_editing) {
      return AlertDialog(
        title: const Text('编辑验收标准'),
        content: SizedBox(
          width: 480,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                key: const ValueKey('criterion-title'),
                controller: _title,
                decoration: const InputDecoration(
                  labelText: '标准名称',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const ValueKey('criterion-description'),
                controller: _description,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: '判定规则',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  widget.criterion!.sceneId == null
                      ? '归属：课时级'
                      : '归属：场景 ${widget.criterion!.sceneId}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          FilledButton(onPressed: _submit, child: const Text('保存验收标准')),
        ],
      );
    }

    return AlertDialog(
      title: const Text('新建验收标准'),
      content: SizedBox(
        width: 480,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const ValueKey('criterion-title'),
              controller: _title,
              decoration: const InputDecoration(
                labelText: '标准名称',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('criterion-description'),
              controller: _description,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: '判定规则',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _scope,
              decoration: const InputDecoration(
                labelText: '验收范围',
                border: OutlineInputBorder(),
              ),
              items: [
                const DropdownMenuItem(value: '', child: Text('课时级（整节课）')),
                for (final scene in widget.scenes)
                  DropdownMenuItem(
                    value: scene.id,
                    child: Text('场景：${scene.title ?? scene.slug}（${scene.id}）'),
                  ),
              ],
              onChanged: (value) => setState(() => _scope = value ?? ''),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('取消'),
        ),
        FilledButton(onPressed: _submit, child: const Text('保存验收标准')),
      ],
    );
  }
}

/// 移动验收标准归属：在课时级与某个场景之间移动，只改归属（sceneId），不改 ID 与已有引用。
/// 返回 `''` 表示移到课时级，返回场景 ID 表示移到该场景，`null` 表示取消。
Future<String?> showCriterionMoveDialog(
  BuildContext context, {
  required qc.Criterion criterion,
  required List<qc.Scene> scenes,
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _CriterionMoveDialog(criterion: criterion, scenes: scenes),
  );
}

class _CriterionMoveDialog extends StatefulWidget {
  const _CriterionMoveDialog({required this.criterion, required this.scenes});

  final qc.Criterion criterion;
  final List<qc.Scene> scenes;

  @override
  State<_CriterionMoveDialog> createState() => _CriterionMoveDialogState();
}

class _CriterionMoveDialogState extends State<_CriterionMoveDialog> {
  late String _target;

  @override
  void initState() {
    super.initState();
    _target = widget.criterion.sceneId ?? '';
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('移动验收标准归属'),
      content: SizedBox(
        width: 480,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.criterion.title,
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 4),
            Text(
              '移动只改归属，不改标准 ID 与已有引用。',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              key: const ValueKey('criterion-move-target'),
              initialValue: _target,
              decoration: const InputDecoration(
                labelText: '新归属',
                border: OutlineInputBorder(),
              ),
              items: [
                const DropdownMenuItem(value: '', child: Text('课时级（整节课）')),
                for (final scene in widget.scenes)
                  DropdownMenuItem(
                    value: scene.id,
                    child: Text('场景：${scene.title ?? scene.slug}（${scene.id}）'),
                  ),
              ],
              onChanged: (value) => setState(() => _target = value ?? ''),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('取消'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _target),
          child: const Text('保存归属'),
        ),
      ],
    );
  }
}
