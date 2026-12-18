import 'package:flutter/material.dart';

import '../models/studio_models.dart';
import '../theme/studio_theme.dart';

/// 组装提示词预览对话框：只读查看 system / user 提示词，不调用大模型。
Future<void> showPromptPreviewDialog(
  BuildContext context,
  PromptPreview preview,
) {
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('提示词预览'),
      content: SizedBox(
        width: 720,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.65,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const StudioEyebrow('SYSTEM'),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: StudioColors.paper,
                    border: Border.all(color: StudioColors.divider),
                    borderRadius: const BorderRadius.all(Radius.circular(4)),
                  ),
                  child: SelectableText(
                    preview.system,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.55,
                      color: StudioColors.ink,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const StudioEyebrow('USER'),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: StudioColors.paper,
                    border: Border.all(color: StudioColors.divider),
                    borderRadius: const BorderRadius.all(Radius.circular(4)),
                  ),
                  child: SelectableText(
                    preview.user,
                    key: const ValueKey('prompt-preview-user'),
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.55,
                      color: StudioColors.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('关闭'),
        ),
      ],
    ),
  );
}
