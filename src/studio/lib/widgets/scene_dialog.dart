import 'package:flutter/material.dart';
import 'package:quanttide_course/quanttide_course.dart' as qc;

/// 新建 / 编辑场景对话框：覆盖 Scene 的全部可编辑字段。
Future<qc.Scene?> showSceneDialog(
  BuildContext context, {
  required String lessonId,
  qc.Scene? scene,
}) {
  return showDialog<qc.Scene>(
    context: context,
    builder: (_) => _SceneDialog(lessonId: lessonId, scene: scene),
  );
}

class _StepFields {
  _StepFields({String? order, String? content})
    : order = TextEditingController(text: order ?? ''),
      content = TextEditingController(text: content ?? '');

  final TextEditingController order;
  final TextEditingController content;

  void dispose() {
    order.dispose();
    content.dispose();
  }
}

class _ChoiceFields {
  _ChoiceFields({String? label, String? target})
    : label = TextEditingController(text: label ?? ''),
      target = TextEditingController(text: target ?? '');

  final TextEditingController label;
  final TextEditingController target;

  void dispose() {
    label.dispose();
    target.dispose();
  }
}

class _SceneDialog extends StatefulWidget {
  const _SceneDialog({required this.lessonId, this.scene});

  final String lessonId;
  final qc.Scene? scene;

  @override
  State<_SceneDialog> createState() => _SceneDialogState();
}

class _SceneDialogState extends State<_SceneDialog> {
  late final TextEditingController _title;
  late final TextEditingController _slug;
  late final TextEditingController _body;
  late final TextEditingController _videoUrl;
  late final TextEditingController _verifyTip;
  late final TextEditingController _sortOrder;
  late final TextEditingController _criteria;
  late final TextEditingController _fallbackTitle;
  late final TextEditingController _fallbackDescription;
  late bool _hasFallback;
  final List<_StepFields> _steps = [];
  final List<_ChoiceFields> _choices = [];
  String? _error;

  bool get _editing => widget.scene != null;

  @override
  void initState() {
    super.initState();
    final scene = widget.scene;
    _title = TextEditingController(text: scene?.title ?? '');
    _slug = TextEditingController(text: scene?.slug ?? '');
    _body = TextEditingController(text: scene?.body ?? '');
    _videoUrl = TextEditingController(text: scene?.videoUrl ?? '');
    _verifyTip = TextEditingController(text: scene?.verifyTip ?? '');
    _sortOrder = TextEditingController(
      text: scene?.sortOrder?.toString() ?? '1',
    );
    _criteria = TextEditingController(text: scene?.criteria.join(', ') ?? '');
    _hasFallback = scene?.fallback != null;
    _fallbackTitle = TextEditingController(text: scene?.fallback?.title ?? '');
    _fallbackDescription = TextEditingController(
      text: scene?.fallback?.description ?? '',
    );
    for (final step in scene?.steps ?? const <qc.Step>[]) {
      _steps.add(
        _StepFields(order: step.order.toString(), content: step.content),
      );
    }
    for (final choice in scene?.choices ?? const <qc.Choice>[]) {
      _choices.add(
        _ChoiceFields(label: choice.label, target: choice.targetSceneId),
      );
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _slug.dispose();
    _body.dispose();
    _videoUrl.dispose();
    _verifyTip.dispose();
    _sortOrder.dispose();
    _criteria.dispose();
    _fallbackTitle.dispose();
    _fallbackDescription.dispose();
    for (final step in _steps) {
      step.dispose();
    }
    for (final choice in _choices) {
      choice.dispose();
    }
    super.dispose();
  }

  String? _nonEmpty(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  void _addStep() {
    setState(() {
      _steps.add(_StepFields(order: '${_steps.length + 1}'));
    });
  }

  void _removeStep(int index) {
    setState(() {
      _steps.removeAt(index).dispose();
    });
  }

  void _addChoice() {
    setState(() {
      _choices.add(_ChoiceFields());
    });
  }

  void _removeChoice(int index) {
    setState(() {
      _choices.removeAt(index).dispose();
    });
  }

  void _submit() {
    final title = _title.text.trim();
    if (title.isEmpty) {
      setState(() => _error = '场景标题不能为空');
      return;
    }
    var slug = _slug.text.trim();
    if (slug.isEmpty) {
      if (_editing) {
        slug = widget.scene!.slug;
      }
    }
    final steps = <qc.Step>[];
    for (var i = 0; i < _steps.length; i++) {
      final content = _steps[i].content.text.trim();
      if (content.isEmpty) continue;
      final order = int.tryParse(_steps[i].order.text.trim()) ?? i + 1;
      steps.add(qc.Step(order: order, content: content));
    }
    final choices = <qc.Choice>[];
    for (final choice in _choices) {
      final label = choice.label.text.trim();
      final target = choice.target.text.trim();
      if (label.isEmpty && target.isEmpty) continue;
      if (label.isEmpty || target.isEmpty) {
        setState(() => _error = '分支选项的标签与跳转场景 ID 都要填写');
        return;
      }
      choices.add(qc.Choice(label: label, targetSceneId: target));
    }
    qc.Fallback? fallback;
    if (_hasFallback) {
      final fallbackTitle = _fallbackTitle.text.trim();
      final fallbackDescription = _fallbackDescription.text.trim();
      if (fallbackTitle.isEmpty || fallbackDescription.isEmpty) {
        setState(() => _error = '启用救援方案时，卡住的情形与处置办法都要填写');
        return;
      }
      fallback = qc.Fallback(
        title: fallbackTitle,
        description: fallbackDescription,
      );
    }
    final criteria = _criteria.text
        .split(RegExp(r'[,\uFF0C\n]'))
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList();
    final sortOrder = int.tryParse(_sortOrder.text.trim()) ?? 1;

    Navigator.pop(
      context,
      qc.Scene(
        id: widget.scene?.id ?? '',
        lessonId: widget.lessonId,
        title: title,
        slug: slug,
        videoUrl: _nonEmpty(_videoUrl.text),
        body: _nonEmpty(_body.text),
        steps: steps,
        verifyTip: _nonEmpty(_verifyTip.text),
        fallback: fallback,
        choices: choices,
        sortOrder: sortOrder,
        criteria: criteria,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_editing ? '编辑场景' : '新建场景'),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                key: const ValueKey('scene-title'),
                controller: _title,
                decoration: const InputDecoration(
                  labelText: '场景标题',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _slug,
                decoration: InputDecoration(
                  labelText: '场景 slug',
                  hintText: _editing ? null : '留空时由服务端按标题生成',
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const ValueKey('scene-body'),
                controller: _body,
                maxLines: 5,
                decoration: const InputDecoration(
                  labelText: '场景正文（Markdown）',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _videoUrl,
                decoration: const InputDecoration(
                  labelText: '视频地址（图文场景留空）',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _verifyTip,
                decoration: const InputDecoration(
                  labelText: '验证方式',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const ValueKey('scene-sort-order'),
                controller: _sortOrder,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: '排序号',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _criteria,
                decoration: const InputDecoration(
                  labelText: '引用验收标准 ID（逗号分隔）',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _hasFallback,
                onChanged: (value) =>
                    setState(() => _hasFallback = value ?? false),
                title: const Text('启用救援方案'),
                controlAffinity: ListTileControlAffinity.leading,
              ),
              if (_hasFallback) ...[
                TextField(
                  controller: _fallbackTitle,
                  decoration: const InputDecoration(
                    labelText: '卡住的情形',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _fallbackDescription,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: '处置办法',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  '步骤',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              for (var i = 0; i < _steps.length; i++) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    SizedBox(
                      width: 72,
                      child: TextField(
                        controller: _steps[i].order,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: '序号',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _steps[i].content,
                        decoration: const InputDecoration(
                          labelText: '步骤内容',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: '删除步骤',
                      onPressed: () => _removeStep(i),
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                  ],
                ),
              ],
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _addStep,
                  icon: const Icon(Icons.add),
                  label: const Text('添加步骤'),
                ),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  '分支选项',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              for (var i = 0; i < _choices.length; i++) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _choices[i].label,
                        decoration: const InputDecoration(
                          labelText: '分支标签',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _choices[i].target,
                        decoration: const InputDecoration(
                          labelText: '跳转场景 ID',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: '删除分支',
                      onPressed: () => _removeChoice(i),
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                  ],
                ),
              ],
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _addChoice,
                  icon: const Icon(Icons.add),
                  label: const Text('添加分支'),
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
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('取消'),
        ),
        FilledButton(onPressed: _submit, child: const Text('保存场景')),
      ],
    );
  }
}
