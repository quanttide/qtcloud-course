import 'package:flutter/material.dart';
import 'package:quanttide_course/quanttide_course.dart' as qc;

import '../services/auth_api.dart';
import '../services/course_api.dart';
import '../widgets/confirm.dart';
import '../widgets/course_editor.dart';
import '../widgets/criterion_dialog.dart';
import '../widgets/lesson_workspace.dart';
import '../widgets/scene_dialog.dart';
import 'login_screen.dart';

/// 课程云 Studio 主界面：课程 → 课时 → 场景 / 验收标准四资源完整编辑。
class StudioScreen extends StatefulWidget {
  const StudioScreen({super.key, required this.repository, this.auth});

  final CourseRepository repository;
  final AuthApi? auth;

  @override
  State<StudioScreen> createState() => _StudioScreenState();
}

class _StudioScreenState extends State<StudioScreen> {
  late final AuthApi _auth;

  List<qc.Course> _courses = [];
  List<qc.Lesson> _lessons = [];
  List<qc.Scene> _scenes = [];
  List<qc.Criterion> _criteria = [];

  String? _selectedCourseId;
  String? _selectedLessonId;
  bool _creatingCourse = false;
  bool _loadingCourses = true;
  bool _loggedIn = false;

  @override
  void initState() {
    super.initState();
    _auth = widget.auth ?? AuthApi();
    _loadCourses();
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    try {
      final ok = await AuthApi.hasToken();
      if (mounted) setState(() => _loggedIn = ok);
    } catch (_) {
      // 本地存储不可用时按未登录处理，只读浏览不受影响。
    }
  }

  void _snack(Object error) {
    if (!mounted) return;
    final message = error.toString();
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  void _showInfo(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  qc.Course? get _selectedCourse {
    for (final course in _courses) {
      if (course.id == _selectedCourseId) return course;
    }
    return null;
  }

  qc.Lesson? get _selectedLesson {
    for (final lesson in _lessons) {
      if (lesson.id == _selectedLessonId) return lesson;
    }
    return null;
  }

  Future<void> _loadCourses({String? preferCourseId}) async {
    try {
      final courses = await widget.repository.listCourses();
      if (!mounted) return;
      var selected = preferCourseId ?? _selectedCourseId;
      if (selected != null && !courses.any((course) => course.id == selected)) {
        selected = null;
      }
      setState(() {
        _courses = courses;
        _loadingCourses = false;
        _selectedCourseId = selected;
        _creatingCourse = false;
        if (selected == null) {
          _lessons = [];
          _selectedLessonId = null;
          _scenes = [];
          _criteria = [];
        } else if (preferCourseId != null) {
          _selectedLessonId = null;
          _scenes = [];
          _criteria = [];
        }
      });
      if (selected != null) await _loadLessons(selected);
    } catch (error) {
      if (!mounted) return;
      setState(() => _loadingCourses = false);
      _snack(error);
    }
  }

  Future<void> _loadLessons(String courseId) async {
    try {
      final lessons = await widget.repository.listLessons(courseId);
      if (!mounted || _selectedCourseId != courseId) return;
      setState(() {
        _lessons = lessons;
        if (_selectedLessonId != null &&
            !lessons.any((lesson) => lesson.id == _selectedLessonId)) {
          _selectedLessonId = null;
          _scenes = [];
          _criteria = [];
        }
      });
    } catch (error) {
      if (mounted) _snack(error);
    }
  }

  Future<void> _refreshLessonDetails() async {
    final lessonId = _selectedLessonId;
    if (lessonId == null) return;
    try {
      final scenes = await widget.repository.listScenes(lessonId);
      final criteria = await widget.repository.listCriteria(lessonId);
      if (!mounted || _selectedLessonId != lessonId) return;
      setState(() {
        _scenes = scenes;
        _criteria = criteria;
      });
    } catch (error) {
      if (mounted) _snack(error);
    }
  }

  Future<void> _selectCourse(qc.Course course) async {
    setState(() {
      _creatingCourse = false;
      _selectedCourseId = course.id;
      _selectedLessonId = null;
      _lessons = [];
      _scenes = [];
      _criteria = [];
    });
    await _loadLessons(course.id);
  }

  Future<void> _selectLesson(qc.Lesson lesson) async {
    final lessonId = lesson.id;
    if (lessonId == null || lessonId.isEmpty) {
      _snack('这个课时缺少 ID，无法读取场景与验收标准');
      return;
    }
    setState(() {
      _selectedLessonId = lessonId;
      _scenes = [];
      _criteria = [];
    });
    await _refreshLessonDetails();
  }

  void _startNewCourse() {
    setState(() {
      _creatingCourse = true;
      _selectedCourseId = null;
      _selectedLessonId = null;
      _lessons = [];
      _scenes = [];
      _criteria = [];
    });
  }

  void _cancelNewCourse() {
    setState(() => _creatingCourse = false);
  }

  Future<void> _saveCourse(qc.Course draft) async {
    try {
      if (draft.id.isEmpty) {
        final created = await widget.repository.createCourse(draft);
        if (!mounted) return;
        _showInfo('已创建课程');
        await _loadCourses(preferCourseId: created.id);
      } else {
        await widget.repository.updateCourse(draft);
        if (!mounted) return;
        _showInfo('课程已保存');
        await _loadCourses(preferCourseId: draft.id);
      }
    } catch (error) {
      if (mounted) _snack(error);
    }
  }

  Future<void> _deleteCourse() async {
    final course = _selectedCourse;
    if (course == null) return;
    if (!await confirmDelete(context, '课程')) return;
    try {
      await widget.repository.deleteCourse(course.id);
      if (!mounted) return;
      _showInfo('课程已删除');
      await _loadCourses();
    } catch (error) {
      if (mounted) _snack(error);
    }
  }

  Future<void> _addLesson() async {
    final courseId = _selectedCourseId;
    if (courseId == null) return;
    final draft = await showDialog<qc.Lesson>(
      context: context,
      builder: (_) => _LessonDialog(courseId: courseId),
    );
    if (draft == null) return;
    try {
      final created = await widget.repository.createLesson(draft);
      if (!mounted) return;
      _showInfo('已创建课时');
      await _loadLessons(courseId);
      if (created.id != null) await _selectLesson(created);
    } catch (error) {
      if (mounted) _snack(error);
    }
  }

  Future<void> _saveLesson(qc.Lesson draft) async {
    try {
      final saved = await widget.repository.updateLesson(draft);
      final lessons = await widget.repository.listLessons(saved.courseId);
      if (!mounted) return;
      setState(() => _lessons = lessons);
      _showInfo('课时已保存');
    } catch (error) {
      if (mounted) _snack(error);
    }
  }

  Future<void> _deleteLesson() async {
    final lesson = _selectedLesson;
    if (lesson?.id == null) return;
    if (!await confirmDelete(context, '课时')) return;
    try {
      await widget.repository.deleteLesson(lesson!.id!);
      if (!mounted) return;
      setState(() {
        _selectedLessonId = null;
        _scenes = [];
        _criteria = [];
      });
      _showInfo('课时已删除');
      if (_selectedCourseId != null) await _loadLessons(_selectedCourseId!);
    } catch (error) {
      if (mounted) _snack(error);
    }
  }

  Future<void> _addScene() async {
    final lesson = _selectedLesson;
    if (lesson?.id == null) return;
    final draft = await showSceneDialog(context, lessonId: lesson!.id!);
    if (draft == null) return;
    try {
      await widget.repository.createScene(draft);
      if (!mounted) return;
      _showInfo('已创建场景');
      await _refreshLessonDetails();
    } catch (error) {
      if (mounted) _snack(error);
    }
  }

  Future<void> _editScene(qc.Scene scene) async {
    final lesson = _selectedLesson;
    if (lesson?.id == null) return;
    final draft = await showSceneDialog(
      context,
      lessonId: lesson!.id!,
      scene: scene,
    );
    if (draft == null) return;
    try {
      await widget.repository.updateScene(draft);
      if (!mounted) return;
      _showInfo('场景已保存');
      await _refreshLessonDetails();
    } catch (error) {
      if (mounted) _snack(error);
    }
  }

  Future<void> _deleteScene(qc.Scene scene) async {
    if (!await confirmDelete(context, '场景')) return;
    try {
      await widget.repository.deleteScene(scene.id);
      if (!mounted) return;
      _showInfo('场景已删除');
      await _refreshLessonDetails();
    } catch (error) {
      if (mounted) _snack(error);
    }
  }

  Future<void> _addCriterion() async {
    final lesson = _selectedLesson;
    if (lesson?.id == null) return;
    final draft = await showCriterionDialog(
      context,
      lessonId: lesson!.id!,
      scenes: _scenes,
    );
    if (draft == null) return;
    try {
      await widget.repository.createCriterion(draft);
      if (!mounted) return;
      _showInfo('已创建验收标准');
      await _refreshLessonDetails();
    } catch (error) {
      if (mounted) _snack(error);
    }
  }

  Future<void> _editCriterion(qc.Criterion criterion) async {
    final lesson = _selectedLesson;
    if (lesson?.id == null) return;
    final draft = await showCriterionDialog(
      context,
      lessonId: lesson!.id!,
      scenes: _scenes,
      criterion: criterion,
    );
    if (draft == null) return;
    try {
      await widget.repository.updateCriterion(draft);
      if (!mounted) return;
      _showInfo('验收标准已保存');
      await _refreshLessonDetails();
    } catch (error) {
      if (mounted) _snack(error);
    }
  }

  Future<void> _deleteCriterion(qc.Criterion criterion) async {
    if (!await confirmDelete(context, '验收标准')) return;
    try {
      await widget.repository.deleteCriterion(criterion.id);
      if (!mounted) return;
      _showInfo('验收标准已删除');
      await _refreshLessonDetails();
    } catch (error) {
      if (mounted) _snack(error);
    }
  }

  Future<void> _toggleLogin() async {
    if (_loggedIn) {
      await AuthApi.clearToken();
      if (!mounted) return;
      setState(() => _loggedIn = false);
      _showInfo('已退出管理员登录');
      return;
    }
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => LoginScreen(api: _auth)),
    );
    if (!mounted) return;
    if (ok == true) {
      setState(() => _loggedIn = true);
      _showInfo('管理员已登录');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('量潮课程云 Studio'),
        actions: [
          IconButton(
            tooltip: '刷新',
            onPressed: _loadingCourses
                ? null
                : () => _loadCourses(preferCourseId: _selectedCourseId),
            icon: const Icon(Icons.refresh),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton.icon(
              onPressed: _toggleLogin,
              icon: Icon(_loggedIn ? Icons.logout : Icons.login),
              label: Text(_loggedIn ? '退出管理员' : '管理员登录'),
            ),
          ),
        ],
      ),
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(width: 320, child: _buildSidebar()),
          const VerticalDivider(width: 1, thickness: 1),
          Expanded(child: _buildMain()),
        ],
      ),
    );
  }

  Widget _buildSidebar() {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
          child: Row(
            children: [
              Text('课程', style: theme.textTheme.titleMedium),
              const Spacer(),
              TextButton.icon(
                onPressed: _startNewCourse,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('新建课程'),
              ),
            ],
          ),
        ),
        Expanded(
          child: _loadingCourses
              ? const Center(child: CircularProgressIndicator())
              : _courses.isEmpty
              ? Center(
                  child: Text(
                    '还没有课程',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.outline,
                    ),
                  ),
                )
              : ListView.builder(
                  itemCount: _courses.length,
                  itemBuilder: (context, index) {
                    final course = _courses[index];
                    return ListTile(
                      selected:
                          !_creatingCourse && course.id == _selectedCourseId,
                      title: Text(course.title),
                      subtitle: Text('${course.name} · ${course.level}'),
                      onTap: () => _selectCourse(course),
                    );
                  },
                ),
        ),
        if (_selectedCourseId != null && !_creatingCourse) ...[
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 8, 4),
            child: Row(
              children: [
                Text('课时', style: theme.textTheme.titleMedium),
                const Spacer(),
                TextButton.icon(
                  onPressed: _addLesson,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('新建课时'),
                ),
              ],
            ),
          ),
          Expanded(
            child: _lessons.isEmpty
                ? Center(
                    child: Text(
                      '这个课程还没有课时',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.outline,
                      ),
                    ),
                  )
                : ListView.builder(
                    itemCount: _lessons.length,
                    itemBuilder: (context, index) {
                      final lesson = _lessons[index];
                      return ListTile(
                        dense: true,
                        selected: lesson.id == _selectedLessonId,
                        title: Text(lesson.title),
                        subtitle: Text(
                          lesson.content.isEmpty
                              ? (lesson.id ?? '')
                              : lesson.content,
                          overflow: TextOverflow.ellipsis,
                        ),
                        onTap: () => _selectLesson(lesson),
                      );
                    },
                  ),
          ),
        ],
      ],
    );
  }

  Widget _buildMain() {
    if (_creatingCourse) {
      return CourseEditor(
        key: const ValueKey('new-course'),
        onSave: _saveCourse,
        onCancel: _cancelNewCourse,
      );
    }
    final lesson = _selectedLesson;
    if (lesson != null) {
      return LessonWorkspace(
        key: ValueKey('lesson-${lesson.id}'),
        lesson: lesson,
        scenes: _scenes,
        criteria: _criteria,
        onSaveLesson: _saveLesson,
        onDeleteLesson: _deleteLesson,
        onAddScene: _addScene,
        onEditScene: _editScene,
        onDeleteScene: _deleteScene,
        onAddCriterion: _addCriterion,
        onEditCriterion: _editCriterion,
        onDeleteCriterion: _deleteCriterion,
        onBackToCourse: () => setState(() => _selectedLessonId = null),
      );
    }
    final course = _selectedCourse;
    if (course != null) {
      return CourseEditor(
        key: ValueKey('course-${course.id}'),
        course: course,
        onSave: _saveCourse,
        onDelete: _deleteCourse,
      );
    }
    return Center(
      child: Text(
        '从左侧选择课程，或新建一门课程',
        style: Theme.of(context).textTheme.bodyLarge,
      ),
    );
  }
}

class _LessonDialog extends StatefulWidget {
  const _LessonDialog({required this.courseId});

  final String courseId;

  @override
  State<_LessonDialog> createState() => _LessonDialogState();
}

class _LessonDialogState extends State<_LessonDialog> {
  final _title = TextEditingController();
  final _content = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _content.dispose();
    super.dispose();
  }

  void _submit() {
    final title = _title.text.trim();
    final content = _content.text.trim();
    if (title.isEmpty || content.isEmpty) {
      setState(() => _error = '课时标题与课件路径都要填写');
      return;
    }
    Navigator.pop(
      context,
      qc.Lesson(title: title, courseId: widget.courseId, content: content),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('新建课时'),
      content: SizedBox(
        width: 480,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const ValueKey('new-lesson-title'),
              controller: _title,
              decoration: const InputDecoration(
                labelText: '课时标题',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('new-lesson-content'),
              controller: _content,
              decoration: const InputDecoration(
                labelText: '课件路径',
                border: OutlineInputBorder(),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('取消'),
        ),
        FilledButton(onPressed: _submit, child: const Text('保存课时')),
      ],
    );
  }
}
