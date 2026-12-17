import 'package:flutter/material.dart';
import 'package:quanttide_course/quanttide_course.dart' as qc;

/// 场景编辑工作区：右区整幅承载一个场景的编辑，分五组字段，操作栏固定在底部。
///
/// 同时只编辑一个场景；`onSave` 返回 false 时保留输入并留在工作区。
class SceneEditor extends StatefulWidget {
  const SceneEditor({
    super.key,
    required this.lessonId,
    required this.criteria,
    required this.onSave,
    required this.onCancel,
    this.scene,
    this.onDirtyChanged,
  });

  final String lessonId;
  final qc.Scene? scene;
  final List<qc.Criterion> criteria;
  final Future<bool> Function(qc.Scene draft) onSave;
  final VoidCallback onCancel;
  final ValueChanged<bool>? onDirtyChanged;

  @override
  State<SceneEditor> createState() => SceneEditorState();
}

class SceneEditorState extends State<SceneEditor> {
  late final TextEditingController _title;
  late final TextEditingController _slug;
  late final TextEditingController _body;
  late final TextEditingController _videoUrl;
  late final TextEditingController _verifyTip;
  late final TextEditingController _sortOrder;
  late final TextEditingController _fallbackTitle;
  late final TextEditingController _fallbackDescription;
  late bool _hasFallback;
  late final Set<String> _linked;
  final List<_StepFields> _steps = [];
  final List<_ChoiceFields> _choices = [];
  bool _dirty = false;
  bool _saving = false;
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
    _hasFallback = scene?.fallback != null;
    _fallbackTitle = TextEditingController(text: scene?.fallback?.title ?? '');
    _fallbackDescription = TextEditingController(
      text: scene?.fallback?.description ?? '',
    );
    _linked = {...?scene?.criteria};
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

  void _markDirty() {
    if (_dirty) return;
    _dirty = true;
    widget.onDirtyChanged?.call(true);
  }

  /// 任何字段改动都经此处：标脏并刷新计数。
  void _edit(VoidCallback change) {
    setState(() {
      change();
      _markDirty();
    });
  }

  String? _nonEmpty(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  void _addStep() {
    _edit(() => _steps.add(_StepFields(order: '${_steps.length + 1}')));
  }

  void _removeStep(int index) {
    _edit(() => _steps.removeAt(index).dispose());
  }

  void _addChoice() {
    _edit(() => _choices.add(_ChoiceFields()));
  }

  void _removeChoice(int index) {
    _edit(() => _choices.removeAt(index).dispose());
  }

  /// 校验并组装草稿；不合法时给出错误文案。
  qc.Scene? _buildDraft() {
    final title = _title.text.trim();
    if (title.isEmpty) {
      setState(() => _error = '场景标题不能为空');
      return null;
    }
    var slug = _slug.text.trim();
    if (slug.isEmpty && _editing) {
      slug = widget.scene!.slug;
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
        return null;
      }
      choices.add(qc.Choice(label: label, targetSceneId: target));
    }
    qc.Fallback? fallback;
    if (_hasFallback) {
      final fallbackTitle = _fallbackTitle.text.trim();
      final fallbackDescription = _fallbackDescription.text.trim();
      if (fallbackTitle.isEmpty || fallbackDescription.isEmpty) {
        setState(() => _error = '启用救援方案时，卡住的情形与处置办法都要填写');
        return null;
      }
      fallback = qc.Fallback(
        title: fallbackTitle,
        description: fallbackDescription,
      );
    }
    return qc.Scene(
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
      sortOrder: int.tryParse(_sortOrder.text.trim()) ?? 1,
      criteria: _linked.toList(),
    );
  }

  /// 保存：校验 → 调 [SceneEditor.onSave]；失败时保留输入并留在工作区。
  Future<bool> submit() async {
    final draft = _buildDraft();
    if (draft == null) return false;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final ok = await widget.onSave(draft);
      if (ok) {
        _dirty = false;
        widget.onDirtyChanged?.call(false);
      }
      return ok;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _editing ? '编辑场景' : '新建场景',
                  style: theme.textTheme.headlineSmall,
                ),
                const SizedBox(height: 16),
                _sectionTitle(theme, '基本信息'),
                TextField(
                  key: const ValueKey('scene-title'),
                  controller: _title,
                  onChanged: (_) => _markDirty(),
                  decoration: const InputDecoration(
                    labelText: '场景标题',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _slug,
                  onChanged: (_) => _markDirty(),
                  decoration: InputDecoration(
                    labelText: '场景 slug',
                    hintText: _editing ? null : '留空时由服务端按标题生成',
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const ValueKey('scene-sort-order'),
                  controller: _sortOrder,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => _markDirty(),
                  decoration: const InputDecoration(
                    labelText: '排序号',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 20),
                _sectionTitle(theme, '学习内容'),
                TextField(
                  key: const ValueKey('scene-body'),
                  controller: _body,
                  maxLines: 5,
                  onChanged: (_) => _markDirty(),
                  decoration: const InputDecoration(
                    labelText: '场景正文（Markdown）',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _videoUrl,
                  onChanged: (_) => _markDirty(),
                  decoration: const InputDecoration(
                    labelText: '视频地址（图文场景留空）',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 20),
                _sectionTitle(theme, '学习过程'),
                for (var i = 0; i < _steps.length; i++) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      SizedBox(
                        width: 72,
                        child: TextField(
                          controller: _steps[i].order,
                          keyboardType: TextInputType.number,
                          onChanged: (_) => _markDirty(),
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
                          onChanged: (_) => _markDirty(),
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
                for (var i = 0; i < _choices.length; i++) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _choices[i].label,
                          onChanged: (_) => _markDirty(),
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
                          onChanged: (_) => _markDirty(),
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
                const SizedBox(height: 20),
                _sectionTitle(theme, '学习支持'),
                TextField(
                  controller: _verifyTip,
                  onChanged: (_) => _markDirty(),
                  decoration: const InputDecoration(
                    labelText: '验证方式',
                    border: OutlineInputBorder(),
                  ),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _hasFallback,
                  onChanged: (value) =>
                      _edit(() => _hasFallback = value ?? false),
                  title: const Text('启用救援方案'),
                  controlAffinity: ListTileControlAffinity.leading,
                ),
                if (_hasFallback) ...[
                  TextField(
                    controller: _fallbackTitle,
                    onChanged: (_) => _markDirty(),
                    decoration: const InputDecoration(
                      labelText: '卡住的情形',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _fallbackDescription,
                    maxLines: 2,
                    onChanged: (_) => _markDirty(),
                    decoration: const InputDecoration(
                      labelText: '处置办法',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                const SizedBox(height: 12),
                _sectionTitle(theme, '验收关联'),
                Text(
                  '已关联 ${_linked.length} 项',
                  style: theme.textTheme.bodySmall,
                ),
                if (widget.criteria.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      '这个课时还没有验收标准',
                      style: theme.textTheme.bodyMedium,
                    ),
                  )
                else
                  for (final criterion in widget.criteria)
                    CheckboxListTile(
                      key: ValueKey('scene-criterion-${criterion.id}'),
                      contentPadding: EdgeInsets.zero,
                      value: _linked.contains(criterion.id),
                      onChanged: (checked) => _edit(() {
                        if (checked == true) {
                          _linked.add(criterion.id);
                        } else {
                          _linked.remove(criterion.id);
                        }
                      }),
                      title: Text(criterion.title),
                      subtitle: Text(criterion.description),
                      controlAffinity: ListTileControlAffinity.leading,
                    ),
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
                ],
              ],
            ),
          ),
        ),
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: _saving ? null : widget.onCancel,
                child: const Text('取消'),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: _saving ? null : submit,
                child: const Text('保存场景'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _sectionTitle(ThemeData theme, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(text, style: theme.textTheme.titleSmall),
    );
  }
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
