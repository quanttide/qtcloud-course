import 'package:flutter/material.dart';

import '../theme/studio_theme.dart';

/// 删除前二次确认：标题 `删除<对象>`，正文先说这次删除的影响，再说不可恢复。
Future<bool> confirmDelete(
  BuildContext context,
  String label, {
  required String impact,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('删除$label'),
      content: Text('$impact\n\n删除后不可恢复。'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('取消'),
        ),
        StudioDangerFilledButton(
          label: '确认删除',
          onPressed: () => Navigator.pop(context, true),
        ),
      ],
    ),
  );
  return result ?? false;
}
