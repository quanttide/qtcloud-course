import 'package:flutter/material.dart';
import 'package:quanttide_course/quanttide_course.dart' as qc;

import '../theme/studio_theme.dart';

/// 场景展示页：默认完整呈现单个学习场景，提供进入场景编辑器的入口。
///
/// 只读展示，不承载保存事务；编辑统一进入 [SceneEditor]。
class SceneView extends StatelessWidget {
  const SceneView({
    super.key,
    required this.scene,
    required this.sceneIndex,
    required this.scenes,
    required this.criteria,
    required this.onEdit,
    required this.onDelete,
    required this.onBack,
  });

  final qc.Scene scene;
  final int sceneIndex;
  final List<qc.Scene> scenes;
  final List<qc.Criterion> criteria;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onBack;

  String _sceneTitle(String sceneId) {
    for (final item in scenes) {
      if (item.id == sceneId) {
        return item.title?.trim().isNotEmpty == true
            ? item.title!.trim()
            : item.slug;
      }
    }
    return sceneId;
  }

  @override
  Widget build(BuildContext context) {
    final title = scene.title?.trim().isNotEmpty == true
        ? scene.title!.trim()
        : '(未命名场景)';
    final body = scene.body?.trim() ?? '';
    final videoUrl = scene.videoUrl?.trim() ?? '';
    final verifyTip = scene.verifyTip?.trim() ?? '';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 920),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 8,
                children: [
                  TextButton.icon(
                    key: const ValueKey('scene-view-back'),
                    onPressed: onBack,
                    icon: const Icon(Icons.arrow_back, size: 16),
                    label: const Text('返回课时'),
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        key: const ValueKey('scene-view-edit'),
                        onPressed: onEdit,
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: const Text('编辑场景'),
                      ),
                      StudioDangerOutlinedButton(
                        key: const ValueKey('scene-view-delete'),
                        label: '删除场景',
                        onPressed: onDelete,
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 20),
              StudioEyebrow('SCENE / ${formatIndex(sceneIndex)}'),
              const SizedBox(height: 8),
              Text(
                title,
                key: const ValueKey('scene-view-title'),
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.5,
                  height: 1.25,
                  color: StudioColors.ink,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${scene.id} · ${scene.slug} · 排序号 ${scene.sortOrder ?? sceneIndex}',
                style: const TextStyle(fontSize: 13, color: StudioColors.muted),
              ),
              const SizedBox(height: 24),

              _ViewSection(
                title: '基本信息',
                child: Wrap(
                  spacing: 24,
                  runSpacing: 8,
                  children: [
                    _MetaText(label: '场景 ID', value: scene.id),
                    _MetaText(label: '场景 slug', value: scene.slug),
                    _MetaText(
                      label: '排序号',
                      value: '${scene.sortOrder ?? sceneIndex}',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              _ViewSection(
                title: '学习内容',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (body.isEmpty)
                      const _EmptyHint('还没有场景正文')
                    else
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: StudioColors.paper,
                          border: Border.all(color: StudioColors.divider),
                          borderRadius: const BorderRadius.all(
                            Radius.circular(4),
                          ),
                        ),
                        child: SelectableText(
                          body,
                          key: const ValueKey('scene-view-body'),
                          style: const TextStyle(
                            fontSize: 14,
                            height: 1.65,
                            color: StudioColors.ink,
                          ),
                        ),
                      ),
                    if (videoUrl.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      _MetaText(label: '视频地址', value: videoUrl),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),

              _ViewSection(
                title: '学习过程',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const StudioEyebrow('学习步骤'),
                    const SizedBox(height: 8),
                    if (scene.steps.isEmpty)
                      const _EmptyHint('还没有学习步骤')
                    else
                      for (var i = 0; i < scene.steps.length; i++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: 40,
                                child: Text(
                                  formatIndex(scene.steps[i].order),
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: StudioColors.cobalt,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  scene.steps[i].content,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    height: 1.55,
                                    color: StudioColors.ink,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    const SizedBox(height: 12),
                    const Divider(),
                    const SizedBox(height: 14),
                    const StudioEyebrow('分支流程'),
                    const SizedBox(height: 8),
                    if (scene.choices.isEmpty)
                      const _EmptyHint('还没有分支选项')
                    else
                      for (final choice in scene.choices)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                choice.label,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: StudioColors.ink,
                                ),
                              ),
                              const Icon(
                                Icons.arrow_forward,
                                size: 16,
                                color: StudioColors.cobalt,
                              ),
                              Text(
                                '${_sceneTitle(choice.targetSceneId)}（${choice.targetSceneId}）',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: StudioColors.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              _ViewSection(
                title: '学习支持',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const StudioEyebrow('验证方式'),
                    const SizedBox(height: 6),
                    if (verifyTip.isEmpty)
                      const _EmptyHint('还没有设置验证方式')
                    else
                      Text(
                        verifyTip,
                        style: const TextStyle(
                          fontSize: 14,
                          height: 1.55,
                          color: StudioColors.ink,
                        ),
                      ),
                    const SizedBox(height: 14),
                    const _DivisionLine(),
                    const SizedBox(height: 14),
                    const StudioEyebrow('救援方案'),
                    const SizedBox(height: 6),
                    if (scene.fallback == null)
                      const _EmptyHint('未启用救援方案')
                    else ...[
                      Text(
                        scene.fallback!.title,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: StudioColors.ink,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        scene.fallback!.description,
                        style: const TextStyle(
                          fontSize: 14,
                          height: 1.55,
                          color: StudioColors.ink,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),

              _ViewSection(
                title: '验收关联',
                trailing: Text(
                  '已关联 ${scene.criteria.length} 项',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: StudioColors.cobalt,
                  ),
                ),
                child: scene.criteria.isEmpty
                    ? const _EmptyHint('还没有关联验收标准')
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (var i = 0; i < scene.criteria.length; i++) ...[
                            if (i > 0) const Divider(),
                            _LinkedCriterion(
                              criterionId: scene.criteria[i],
                              criteria: criteria,
                            ),
                          ],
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

class _ViewSection extends StatelessWidget {
  const _ViewSection({required this.title, required this.child, this.trailing});

  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: StudioColors.surface,
        border: Border.all(color: StudioColors.divider),
        borderRadius: const BorderRadius.all(Radius.circular(4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: StudioColors.ink,
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _MetaText extends StatelessWidget {
  const _MetaText({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '$label ',
            style: const TextStyle(fontSize: 13, color: StudioColors.muted),
          ),
          TextSpan(
            text: value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: StudioColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyHint extends StatelessWidget {
  const _EmptyHint(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(fontSize: 14, color: StudioColors.muted),
    );
  }
}

class _DivisionLine extends StatelessWidget {
  const _DivisionLine();

  @override
  Widget build(BuildContext context) {
    return Container(height: 1, color: StudioColors.divider);
  }
}

class _LinkedCriterion extends StatelessWidget {
  const _LinkedCriterion({required this.criterionId, required this.criteria});

  final String criterionId;
  final List<qc.Criterion> criteria;

  @override
  Widget build(BuildContext context) {
    qc.Criterion? match;
    for (final criterion in criteria) {
      if (criterion.id == criterionId) {
        match = criterion;
        break;
      }
    }
    if (match == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(
          '$criterionId（本课时标准中未找到）',
          style: const TextStyle(fontSize: 13, color: StudioColors.muted),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            match.title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: StudioColors.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            match.description,
            style: const TextStyle(
              fontSize: 14,
              height: 1.55,
              color: StudioColors.ink,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            match.id,
            style: const TextStyle(fontSize: 12, color: StudioColors.muted),
          ),
        ],
      ),
    );
  }
}
