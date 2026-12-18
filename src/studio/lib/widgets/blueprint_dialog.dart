import 'package:flutter/material.dart';

import '../models/studio_models.dart';
import '../theme/studio_theme.dart';

/// 课程蓝图编辑对话框：按章组织课时顺序。
Future<CourseBlueprint?> showBlueprintDialog(
  BuildContext context, {
  required List<StudioLesson> lessons,
  CourseBlueprint? blueprint,
}) {
  return showDialog<CourseBlueprint>(
    context: context,
    builder: (_) => _BlueprintDialog(lessons: lessons, blueprint: blueprint),
  );
}

class _ChapterDraft {
  _ChapterDraft({String name = '', List<String> lessons = const []})
    : nameController = TextEditingController(text: name),
      lessonIds = List.of(lessons);

  final TextEditingController nameController;
  final List<String> lessonIds;

  void dispose() => nameController.dispose();
}

class _BlueprintDialog extends StatefulWidget {
  const _BlueprintDialog({required this.lessons, this.blueprint});

  final List<StudioLesson> lessons;
  final CourseBlueprint? blueprint;

  @override
  State<_BlueprintDialog> createState() => _BlueprintDialogState();
}

class _BlueprintDialogState extends State<_BlueprintDialog> {
  final List<_ChapterDraft> _chapters = [];
  String? _error;

  @override
  void initState() {
    super.initState();
    for (final chapter
        in widget.blueprint?.chapters ?? const <BlueprintChapter>[]) {
      _chapters.add(
        _ChapterDraft(name: chapter.name, lessons: chapter.lessons),
      );
    }
  }

  @override
  void dispose() {
    for (final chapter in _chapters) {
      chapter.dispose();
    }
    super.dispose();
  }

  String _lessonTitle(String lessonId) {
    for (final lesson in widget.lessons) {
      if (lesson.id == lessonId) return lesson.title;
    }
    return lessonId;
  }

  List<StudioLesson> _availableLessons(_ChapterDraft chapter) {
    return widget.lessons
        .where(
          (lesson) =>
              (lesson.id ?? '').isNotEmpty &&
              !chapter.lessonIds.contains(lesson.id),
        )
        .toList();
  }

  void _addChapter() {
    setState(() => _chapters.add(_ChapterDraft()));
  }

  void _removeChapter(int index) {
    setState(() => _chapters.removeAt(index).dispose());
  }

  void _addLesson(_ChapterDraft chapter, String lessonId) {
    setState(() => chapter.lessonIds.add(lessonId));
  }

  void _removeLesson(_ChapterDraft chapter, int index) {
    setState(() => chapter.lessonIds.removeAt(index));
  }

  void _moveLesson(_ChapterDraft chapter, int index, int delta) {
    final target = index + delta;
    if (target < 0 || target >= chapter.lessonIds.length) return;
    setState(() {
      final id = chapter.lessonIds.removeAt(index);
      chapter.lessonIds.insert(target, id);
    });
  }

  void _submit() {
    for (final chapter in _chapters) {
      if (chapter.nameController.text.trim().isEmpty) {
        setState(() => _error = '每一章都要填写章名');
        return;
      }
    }
    Navigator.pop(
      context,
      CourseBlueprint(
        id: widget.blueprint?.id ?? '',
        chapters: [
          for (final chapter in _chapters)
            BlueprintChapter(
              name: chapter.nameController.text.trim(),
              lessons: List.of(chapter.lessonIds),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.blueprint == null ? '新建课程蓝图' : '编辑课程蓝图'),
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
                if (_chapters.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: Text(
                      '还没有章。添加一章，再按顺序挂载课时。',
                      style: TextStyle(fontSize: 13, color: StudioColors.muted),
                    ),
                  ),
                for (var i = 0; i < _chapters.length; i++) ...[
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: StudioColors.paper,
                      border: Border.all(color: StudioColors.divider),
                      borderRadius: const BorderRadius.all(Radius.circular(4)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                key: ValueKey('chapter-$i-name'),
                                controller: _chapters[i].nameController,
                                decoration: InputDecoration(
                                  labelText: '第 ${i + 1} 章章名',
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: '删除这一章',
                              onPressed: () => _removeChapter(i),
                              icon: const Icon(Icons.delete_outline, size: 18),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        if (_chapters[i].lessonIds.isEmpty)
                          const Text(
                            '这一章还没有课时',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: StudioColors.muted,
                            ),
                          )
                        else
                          for (
                            var j = 0;
                            j < _chapters[i].lessonIds.length;
                            j++
                          )
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${j + 1}. ${_lessonTitle(_chapters[i].lessonIds[j])}'
                                    '（${_chapters[i].lessonIds[j]}）',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: StudioColors.ink,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: '上移',
                                  onPressed: j == 0
                                      ? null
                                      : () => _moveLesson(_chapters[i], j, -1),
                                  icon: const Icon(
                                    Icons.arrow_upward,
                                    size: 16,
                                  ),
                                ),
                                IconButton(
                                  tooltip: '下移',
                                  onPressed:
                                      j == _chapters[i].lessonIds.length - 1
                                      ? null
                                      : () => _moveLesson(_chapters[i], j, 1),
                                  icon: const Icon(
                                    Icons.arrow_downward,
                                    size: 16,
                                  ),
                                ),
                                IconButton(
                                  tooltip: '移除课时',
                                  onPressed: () =>
                                      _removeLesson(_chapters[i], j),
                                  icon: const Icon(Icons.close, size: 16),
                                ),
                              ],
                            ),
                        const SizedBox(height: 8),
                        if (_availableLessons(_chapters[i]).isNotEmpty)
                          PopupMenuButton<String>(
                            key: ValueKey('chapter-$i-add-lesson'),
                            tooltip: '添加课时',
                            onSelected: (id) => _addLesson(_chapters[i], id),
                            itemBuilder: (_) => [
                              for (final lesson in _availableLessons(
                                _chapters[i],
                              ))
                                PopupMenuItem(
                                  value: lesson.id!,
                                  child: Text('${lesson.title}（${lesson.id}）'),
                                ),
                            ],
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: const [
                                Icon(Icons.add, size: 16),
                                SizedBox(width: 4),
                                Text(
                                  '添加课时',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: StudioColors.cobalt,
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          const Text(
                            '本课程没有更多可添加的课时',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: StudioColors.muted,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    key: const ValueKey('add-chapter'),
                    onPressed: _addChapter,
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('添加一章'),
                  ),
                ),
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
        FilledButton(onPressed: _submit, child: const Text('保存蓝图')),
      ],
    );
  }
}
