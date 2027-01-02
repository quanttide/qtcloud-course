import 'package:flutter/material.dart';

import '../models/studio_models.dart';

import '../theme/studio_theme.dart';

/// 新建 / 编辑评分细则对话框。
///
/// 新建时可选课时级或挂在某个环节下；编辑时沿用原归属（provider 更新接口保留原归属）。
Future<Rubric?> showCriterionDialog(
  BuildContext context, {
  required String lessonId,
  required List<Section> scenes,
  Rubric? criterion,
}) {
  return showDialog<Rubric>(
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
  final List<Section> scenes;
  final Rubric? criterion;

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
    _scope = criterion?.sectionId ?? '';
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
    final sectionId = _editing ? widget.criterion!.sectionId : _scope;
    Navigator.pop(
      context,
      Rubric(
        id: widget.criterion?.id ?? '',
        lessonId: widget.lessonId,
        sectionId: sectionId != null && sectionId.isNotEmpty ? sectionId : null,
        title: title,
        description: description,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_editing) {
      return AlertDialog(
        title: const Text('编辑评分细则'),
        content: SizedBox(
          width: 480,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                key: const ValueKey('criterion-title'),
                controller: _title,
                decoration: const InputDecoration(labelText: '标准名称'),
              ),
              const SizedBox(height: 14),
              TextField(
                key: const ValueKey('criterion-description'),
                controller: _description,
                maxLines: 3,
                decoration: const InputDecoration(labelText: '判定规则'),
              ),
              const SizedBox(height: 12),
              Text(
                widget.criterion!.sectionId == null
                    ? '归属：课时级'
                    : '归属：环节 ${widget.criterion!.sectionId}',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: StudioColors.muted,
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                StudioErrorText(_error!),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          FilledButton(onPressed: _submit, child: const Text('保存评分细则')),
        ],
      );
    }

    return AlertDialog(
      title: const Text('新建评分细则'),
      content: SizedBox(
        width: 480,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              key: const ValueKey('criterion-title'),
              controller: _title,
              decoration: const InputDecoration(labelText: '标准名称'),
            ),
            const SizedBox(height: 14),
            TextField(
              key: const ValueKey('criterion-description'),
              controller: _description,
              maxLines: 3,
              decoration: const InputDecoration(labelText: '判定规则'),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _scope,
              decoration: const InputDecoration(labelText: '评分细则范围'),
              items: [
                const DropdownMenuItem(value: '', child: Text('课时级（整节课）')),
                for (final scene in widget.scenes)
                  DropdownMenuItem(
                    value: scene.id,
                    child: Text('环节：${scene.title ?? scene.slug}（${scene.id}）'),
                  ),
              ],
              onChanged: (value) => setState(() => _scope = value ?? ''),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              StudioErrorText(_error!),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('取消'),
        ),
        FilledButton(onPressed: _submit, child: const Text('保存评分细则')),
      ],
    );
  }
}

/// 移动评分细则归属：在课时级与某个环节之间移动，只改归属（sectionId），不改 ID 与已有引用。
/// 返回 `''` 表示移到课时级，返回环节 ID 表示移到该环节，`null` 表示取消。
Future<String?> showCriterionMoveDialog(
  BuildContext context, {
  required Rubric criterion,
  required List<Section> scenes,
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _CriterionMoveDialog(criterion: criterion, scenes: scenes),
  );
}

class _CriterionMoveDialog extends StatefulWidget {
  const _CriterionMoveDialog({required this.criterion, required this.scenes});

  final Rubric criterion;
  final List<Section> scenes;

  @override
  State<_CriterionMoveDialog> createState() => _CriterionMoveDialogState();
}

class _CriterionMoveDialogState extends State<_CriterionMoveDialog> {
  late String _target;

  @override
  void initState() {
    super.initState();
    _target = widget.criterion.sectionId ?? '';
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('移动评分细则归属'),
      content: SizedBox(
        width: 480,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.criterion.title,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: StudioColors.ink,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              '归属表示标准挂在课时还是某个环节下；关联表示各环节对该标准的引用。\n移动只改归属，不改标准 ID 与已有引用。',
              style: TextStyle(fontSize: 13, color: StudioColors.muted),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              key: const ValueKey('criterion-move-target'),
              initialValue: _target,
              decoration: const InputDecoration(labelText: '新归属'),
              items: [
                const DropdownMenuItem(value: '', child: Text('课时级（整节课）')),
                for (final scene in widget.scenes)
                  DropdownMenuItem(
                    value: scene.id,
                    child: Text('环节：${scene.title ?? scene.slug}（${scene.id}）'),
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
