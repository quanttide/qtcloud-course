import 'package:flutter/material.dart';
import 'package:quanttide_course/quanttide_course.dart' as qc;

import '../theme/studio_theme.dart';

/// 场景编辑器：独立设计语言，保留五组字段与保存语义，操作栏固定在底部。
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
    final headerTitle = _editing
        ? '编辑场景 / ${widget.scene?.title ?? widget.scene?.slug ?? ''}'
        : '新建场景';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(32, 28, 32, 32),
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 920),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    StudioEyebrow(_editing ? 'SCENE / EDIT' : 'SCENE / NEW'),
                    const SizedBox(height: 8),
                    Text(
                      headerTitle,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.4,
                        color: StudioColors.ink,
                      ),
                    ),
                    const SizedBox(height: 20),

                    // 一、基本信息（紧凑元信息）
                    _EditorSection(
                      title: '基本信息',
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final compact = constraints.maxWidth < 560;
                          final titleField = TextField(
                            key: const ValueKey('scene-title'),
                            controller: _title,
                            onChanged: (_) => _markDirty(),
                            decoration: const InputDecoration(
                              labelText: '场景标题',
                            ),
                          );
                          final slugField = TextField(
                            controller: _slug,
                            onChanged: (_) => _markDirty(),
                            decoration: InputDecoration(
                              labelText: '场景 slug',
                              hintText: _editing ? null : '留空时由服务端按标题生成',
                            ),
                          );
                          final orderField = TextField(
                            key: const ValueKey('scene-sort-order'),
                            controller: _sortOrder,
                            keyboardType: TextInputType.number,
                            onChanged: (_) => _markDirty(),
                            decoration: const InputDecoration(labelText: '排序号'),
                          );

                          if (compact) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                titleField,
                                const SizedBox(height: 12),
                                slugField,
                                const SizedBox(height: 12),
                                orderField,
                              ],
                            );
                          }
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(flex: 3, child: titleField),
                              const SizedBox(width: 12),
                              Expanded(flex: 2, child: slugField),
                              const SizedBox(width: 12),
                              SizedBox(width: 96, child: orderField),
                            ],
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 16),

                    // 二、学习内容（大面积 Markdown 编辑区）
                    _EditorSection(
                      title: '学习内容',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextField(
                            key: const ValueKey('scene-body'),
                            controller: _body,
                            minLines: 8,
                            maxLines: 14,
                            onChanged: (_) => _markDirty(),
                            style: const TextStyle(fontSize: 14, height: 1.6),
                            decoration: const InputDecoration(
                              labelText: '场景正文（Markdown）',
                              alignLabelWithHint: true,
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextField(
                            controller: _videoUrl,
                            onChanged: (_) => _markDirty(),
                            decoration: const InputDecoration(
                              labelText: '视频地址（图文场景留空）',
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // 三、学习过程（编号步骤 + 流程分支）
                    _EditorSection(
                      title: '学习过程',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            '学习步骤',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: StudioColors.muted,
                            ),
                          ),
                          const SizedBox(height: 8),
                          for (var i = 0; i < _steps.length; i++) ...[
                            _buildStepRow(i),
                            const SizedBox(height: 8),
                          ],
                          Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton.icon(
                              onPressed: _addStep,
                              icon: const Icon(Icons.add, size: 18),
                              label: const Text('添加步骤'),
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Divider(),
                          const SizedBox(height: 14),
                          const Text(
                            '分支流程',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: StudioColors.muted,
                            ),
                          ),
                          const SizedBox(height: 8),
                          for (var i = 0; i < _choices.length; i++) ...[
                            _buildChoiceRow(i),
                            const SizedBox(height: 8),
                          ],
                          Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton.icon(
                              onPressed: _addChoice,
                              icon: const Icon(Icons.add, size: 18),
                              label: const Text('添加分支'),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // 四、学习支持（验证与救援并列）
                    _EditorSection(
                      title: '学习支持',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextField(
                            controller: _verifyTip,
                            onChanged: (_) => _markDirty(),
                            decoration: const InputDecoration(
                              labelText: '验证方式',
                              helperText: '学员端显示为「做完怎么确认」',
                            ),
                          ),
                          const SizedBox(height: 10),
                          CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            value: _hasFallback,
                            onChanged: (value) =>
                                _edit(() => _hasFallback = value ?? false),
                            title: const Text(
                              '启用救援方案',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: StudioColors.ink,
                              ),
                            ),
                            controlAffinity: ListTileControlAffinity.leading,
                          ),
                          if (_hasFallback)
                            LayoutBuilder(
                              builder: (context, constraints) {
                                final fallbackTitle = TextField(
                                  controller: _fallbackTitle,
                                  onChanged: (_) => _markDirty(),
                                  decoration: const InputDecoration(
                                    labelText: '卡住的情形',
                                  ),
                                );
                                final fallbackDesc = TextField(
                                  controller: _fallbackDescription,
                                  maxLines: 2,
                                  onChanged: (_) => _markDirty(),
                                  decoration: const InputDecoration(
                                    labelText: '处置办法',
                                  ),
                                );
                                if (constraints.maxWidth < 560) {
                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      fallbackTitle,
                                      const SizedBox(height: 12),
                                      fallbackDesc,
                                    ],
                                  );
                                }
                                return Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(child: fallbackTitle),
                                    const SizedBox(width: 12),
                                    Expanded(child: fallbackDesc),
                                  ],
                                );
                              },
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // 五、验收关联（标准选择器）
                    _EditorSection(
                      title: '验收关联',
                      trailing: Text(
                        '已关联 ${_linked.length} 项',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: StudioColors.cobalt,
                        ),
                      ),
                      child: widget.criteria.isEmpty
                          ? const Padding(
                              padding: EdgeInsets.symmetric(vertical: 8),
                              child: Text(
                                '这个课时还没有验收标准',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: StudioColors.muted,
                                ),
                              ),
                            )
                          : Column(
                              children: [
                                for (
                                  var i = 0;
                                  i < widget.criteria.length;
                                  i++
                                ) ...[
                                  if (i > 0) const Divider(),
                                  CheckboxListTile(
                                    key: ValueKey(
                                      'scene-criterion-${widget.criteria[i].id}',
                                    ),
                                    contentPadding: EdgeInsets.zero,
                                    value: _linked.contains(
                                      widget.criteria[i].id,
                                    ),
                                    onChanged: (checked) => _edit(() {
                                      if (checked == true) {
                                        _linked.add(widget.criteria[i].id);
                                      } else {
                                        _linked.remove(widget.criteria[i].id);
                                      }
                                    }),
                                    title: Text(
                                      widget.criteria[i].title,
                                      style: const TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w600,
                                        color: StudioColors.ink,
                                      ),
                                    ),
                                    subtitle: Text(
                                      widget.criteria[i].description,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: StudioColors.muted,
                                      ),
                                    ),
                                    controlAffinity:
                                        ListTileControlAffinity.leading,
                                  ),
                                ],
                              ],
                            ),
                    ),

                    if (_error != null) ...[
                      const SizedBox(height: 16),
                      StudioErrorText(_error!),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
        // 底部固定操作栏
        Container(
          decoration: const BoxDecoration(
            color: StudioColors.surface,
            border: Border(top: BorderSide(color: StudioColors.divider)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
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

  Widget _buildStepRow(int index) {
    return Row(
      children: [
        SizedBox(
          width: 76,
          child: TextField(
            controller: _steps[index].order,
            keyboardType: TextInputType.number,
            onChanged: (_) => _markDirty(),
            decoration: const InputDecoration(labelText: '序号'),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: TextField(
            controller: _steps[index].content,
            onChanged: (_) => _markDirty(),
            decoration: const InputDecoration(labelText: '步骤内容'),
          ),
        ),
        IconButton(
          tooltip: '删除步骤',
          onPressed: () => _removeStep(index),
          icon: const Icon(Icons.remove_circle_outline, size: 20),
        ),
      ],
    );
  }

  Widget _buildChoiceRow(int index) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final labelField = TextField(
          controller: _choices[index].label,
          onChanged: (_) => _markDirty(),
          decoration: const InputDecoration(labelText: '分支标签'),
        );
        final targetField = TextField(
          controller: _choices[index].target,
          onChanged: (_) => _markDirty(),
          decoration: const InputDecoration(labelText: '跳转场景 ID'),
        );
        final deleteButton = IconButton(
          tooltip: '删除分支',
          onPressed: () => _removeChoice(index),
          icon: const Icon(Icons.remove_circle_outline, size: 20),
        );

        if (constraints.maxWidth < 480) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              labelField,
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: targetField),
                  deleteButton,
                ],
              ),
            ],
          );
        }

        return Row(
          children: [
            Expanded(child: labelField),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 10),
              child: Icon(
                Icons.arrow_forward,
                size: 16,
                color: StudioColors.cobalt,
              ),
            ),
            Expanded(child: targetField),
            deleteButton,
          ],
        );
      },
    );
  }
}

class _EditorSection extends StatelessWidget {
  const _EditorSection({
    required this.title,
    required this.child,
    this.trailing,
  });

  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: StudioColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.all(Radius.circular(4)),
        side: const BorderSide(color: StudioColors.divider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: StudioColors.ink,
                  ),
                ),
                const Spacer(),
                ?trailing,
              ],
            ),
            const SizedBox(height: 14),
            child,
          ],
        ),
      ),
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
