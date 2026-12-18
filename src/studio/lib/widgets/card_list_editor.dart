import 'package:flutter/material.dart';

import '../models/studio_models.dart';
import '../theme/studio_theme.dart';

/// 一张教学卡片的编辑控制器（标题 + 正文）。
class CardDraft {
  CardDraft({String title = '', String content = ''})
    : titleController = TextEditingController(text: title),
      contentController = TextEditingController(text: content);

  final TextEditingController titleController;
  final TextEditingController contentController;

  TeachingCard toCard() => TeachingCard(
    title: titleController.text.trim(),
    content: contentController.text.trim(),
  );

  void dispose() {
    titleController.dispose();
    contentController.dispose();
  }
}

/// 教学卡片列表编辑器（课程需求 / 课程意图）。
class CardListEditor extends StatelessWidget {
  const CardListEditor({
    super.key,
    required this.prefix,
    required this.drafts,
    required this.emptyHint,
    required this.onAdd,
    required this.onRemove,
  });

  final String prefix;
  final List<CardDraft> drafts;
  final String emptyHint;
  final VoidCallback onAdd;
  final ValueChanged<int> onRemove;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (drafts.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              emptyHint,
              style: const TextStyle(fontSize: 13, color: StudioColors.muted),
            ),
          )
        else
          for (var i = 0; i < drafts.length; i++) ...[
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
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          key: ValueKey('$prefix-card-$i-title'),
                          controller: drafts[i].titleController,
                          decoration: const InputDecoration(labelText: '卡片标题'),
                        ),
                      ),
                      IconButton(
                        key: ValueKey('$prefix-card-$i-remove'),
                        tooltip: '删除卡片',
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () => onRemove(i),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    key: ValueKey('$prefix-card-$i-content'),
                    controller: drafts[i].contentController,
                    maxLines: 3,
                    decoration: const InputDecoration(labelText: '卡片正文'),
                  ),
                ],
              ),
            ),
          ],
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            key: ValueKey('$prefix-add-card'),
            onPressed: onAdd,
            icon: const Icon(Icons.add, size: 18),
            label: const Text('添加卡片'),
          ),
        ),
      ],
    );
  }
}
