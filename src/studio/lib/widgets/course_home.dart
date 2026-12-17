import 'package:flutter/material.dart';
import 'package:quanttide_course/quanttide_course.dart' as qc;

import '../theme/studio_theme.dart';

/// 课程首页（课程工作室）：三层信息组织中的工作区标题区与编辑式课程列表区。
class CourseHome extends StatefulWidget {
  const CourseHome({
    super.key,
    required this.courses,
    required this.lessonCounts,
    required this.loading,
    required this.searchController,
    required this.onSelectCourse,
    required this.onCreateCourse,
  });

  final List<qc.Course> courses;
  final Map<String, int> lessonCounts;
  final bool loading;
  final TextEditingController searchController;
  final ValueChanged<qc.Course> onSelectCourse;
  final VoidCallback onCreateCourse;

  @override
  State<CourseHome> createState() => _CourseHomeState();
}

class _CourseHomeState extends State<CourseHome> {
  @override
  void initState() {
    super.initState();
    widget.searchController.addListener(_onSearchChanged);
  }

  @override
  void didUpdateWidget(covariant CourseHome oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.searchController != widget.searchController) {
      oldWidget.searchController.removeListener(_onSearchChanged);
      widget.searchController.addListener(_onSearchChanged);
    }
  }

  @override
  void dispose() {
    widget.searchController.removeListener(_onSearchChanged);
    super.dispose();
  }

  void _onSearchChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final query = widget.searchController.text.trim().toLowerCase();
    final indexedCourses = <(int, qc.Course)>[];
    for (var i = 0; i < widget.courses.length; i++) {
      final course = widget.courses[i];
      if (query.isEmpty ||
          course.title.toLowerCase().contains(query) ||
          course.name.toLowerCase().contains(query)) {
        indexedCourses.add((i + 1, course));
      }
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 720;
        final horizontalPadding = compact ? 20.0 : 32.0;

        return SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildHeader(
                compact: compact,
                horizontalPadding: horizontalPadding,
              ),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 960),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      horizontalPadding,
                      24,
                      horizontalPadding,
                      40,
                    ),
                    child: _buildCourseList(indexedCourses),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHeader({
    required bool compact,
    required double horizontalPadding,
  }) {
    final titleBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: const [
        StudioEyebrow('WORKSPACE / COURSES'),
        SizedBox(height: 8),
        Text(
          '课程工作室',
          style: TextStyle(
            fontSize: 30,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.6,
            height: 1.2,
            color: StudioColors.ink,
          ),
        ),
        SizedBox(height: 6),
        Text(
          '组织课程，设计学习体验。',
          style: TextStyle(
            fontSize: 14,
            height: 1.5,
            color: StudioColors.muted,
          ),
        ),
      ],
    );

    final createButton = FilledButton.icon(
      onPressed: widget.onCreateCourse,
      icon: const Icon(Icons.add, size: 18),
      label: const Text('创建课程'),
    );

    final searchField = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 260),
      child: TextField(
        key: const ValueKey('course-search'),
        controller: widget.searchController,
        decoration: const InputDecoration(
          hintText: '搜索课程...',
          prefixIcon: Icon(Icons.search, size: 18, color: StudioColors.muted),
        ),
      ),
    );

    return Container(
      decoration: const BoxDecoration(
        color: StudioColors.surface,
        border: Border(bottom: BorderSide(color: StudioColors.divider)),
      ),
      padding: EdgeInsets.fromLTRB(
        horizontalPadding,
        compact ? 24 : 32,
        horizontalPadding,
        compact ? 20 : 28,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: compact
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    titleBlock,
                    const SizedBox(height: 20),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [createButton, searchField],
                    ),
                  ],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(child: titleBlock),
                    const SizedBox(width: 24),
                    searchField,
                    const SizedBox(width: 12),
                    createButton,
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildCourseList(List<(int, qc.Course)> indexedCourses) {
    if (widget.loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 64),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (widget.courses.isEmpty) {
      return _buildEmpty('还没有课程');
    }

    if (indexedCourses.isEmpty) {
      return _buildEmpty('没有匹配的课程');
    }

    return Container(
      decoration: BoxDecoration(
        color: StudioColors.surface,
        border: Border.all(color: StudioColors.divider),
        borderRadius: const BorderRadius.all(Radius.circular(4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < indexedCourses.length; i++) ...[
            if (i > 0) const Divider(),
            _CourseListRow(
              index: indexedCourses[i].$1,
              course: indexedCourses[i].$2,
              lessonCount: widget.lessonCounts[indexedCourses[i].$2.id] ?? 0,
              onTap: () => widget.onSelectCourse(indexedCourses[i].$2),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEmpty(String message) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 56, horizontal: 24),
      decoration: BoxDecoration(
        color: StudioColors.surface,
        border: Border.all(color: StudioColors.divider),
        borderRadius: const BorderRadius.all(Radius.circular(4)),
      ),
      alignment: Alignment.center,
      child: Text(
        message,
        style: const TextStyle(fontSize: 14, color: StudioColors.muted),
      ),
    );
  }
}

class _CourseListRow extends StatefulWidget {
  const _CourseListRow({
    required this.index,
    required this.course,
    required this.lessonCount,
    required this.onTap,
  });

  final int index;
  final qc.Course course;
  final int lessonCount;
  final VoidCallback onTap;

  @override
  State<_CourseListRow> createState() => _CourseListRowState();
}

class _CourseListRowState extends State<_CourseListRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final course = widget.course;
    final description = course.description.trim();

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          color: _hovered ? StudioColors.softBlue : StudioColors.surface,
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              StudioEyebrow('COURSE / ${formatIndex(widget.index)}'),
              const SizedBox(height: 8),
              Text(
                course.title,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                  height: 1.25,
                  color: StudioColors.ink,
                ),
              ),
              if (description.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.55,
                    color: StudioColors.muted,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 16,
                runSpacing: 6,
                children: [
                  Text(
                    '${course.name} · ${course.level}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: StudioColors.muted,
                    ),
                  ),
                  Text(
                    '${widget.lessonCount} 课时 →',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: StudioColors.cobalt,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
