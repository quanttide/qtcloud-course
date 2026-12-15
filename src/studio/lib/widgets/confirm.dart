import 'package:flutter/material.dart';

/// 删除前二次确认：删除课程 / 课时 / 场景 / 验收标准均不可撤销。
Future<bool> confirmDelete(BuildContext context, String label) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('删除$label'),
      content: Text('确定删除这个$label？删除后不可恢复。'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('取消'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('确认删除'),
        ),
      ],
    ),
  );
  return result ?? false;
}
