import 'package:flutter/material.dart';
import 'package:quanttide_course/quanttide_course.dart' as qc;

import '../services/auth_api.dart';
import '../services/course_api.dart';
import '../widgets/confirm.dart';
import '../widgets/course_editor.dart';
import '../widgets/criterion_dialog.dart';
import '../widgets/lesson_workspace.dart';
import '../widgets/scene_editor.dart';
import 'login_screen.dart';

/// 课程云 Studio 主界面：课程 → 课时 → 场景 / 验收标准四资源完整编辑。
class StudioScreen extends StatefulWidget {
  const StudioScreen({super.key, required this.repository, this.auth});

  final CourseRepository repository;
  final AuthApi? auth;

  @override
  State<StudioScreen> createState() => _StudioScreenState();
}

/// 窄窗断点：视口宽度低于此值时左栏折叠为抽屉。
const double kStudioNarrowBreakpoint = 1024;

enum _DirtyChoice { save, discard }

class _StudioScreenState extends State<StudioScreen> {
  late final AuthApi _auth;
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  final _searchController = TextEditingController();
  final _sceneEditorKey = GlobalKey<SceneEditorState>();

  List<qc.Course> _courses = [];
  final Map<String, List<qc.Lesson>> _lessonsByCourse = {};
  final Set<String> _expandedCourseIds = {};
  List<qc.Scene> _scenes = [];
  List<qc.Criterion> _criteria = [];

  String? _selectedCourseId;
  String? _selectedLessonId;
  bool _creatingCourse = false;
  bool _loadingCourses = true;
  bool _loggedIn = false;

  // 场景编辑工作区：同一时间只编辑一个场景。
  qc.Scene? _editingScene;
  bool _creatingScene = false;
  bool _sceneDirty = false;

  @override
  void initState() {
    super.initState();
    _auth = widget.auth ?? AuthApi();
    _loadCourses();
    _checkAuth();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(error.toString())));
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

  List<qc.Lesson> get _lessons =>
      _lessonsByCourse[_selectedCourseId] ?? const <qc.Lesson>[];

  qc.Lesson? get _selectedLesson {
    for (final lesson in _lessons) {
      if (lesson.id == _selectedLessonId) return lesson;
    }
    return null;
  }

  /// 拉全部课程的课时，供左栏计数与展开显示。
  Future<void> _loadAllLessons(List<qc.Course> courses) async {
    for (final course in courses) {
      try {
        final lessons = await widget.repository.listLessons(course.id);
        _lessonsByCourse[course.id] = lessons;
      } catch (_) {
        // 单个课程的课时取不到不挡整棵资源树，展开时再取。
      }
    }
  }

  Future<void> _loadCourses({String? preferCourseId}) async {
    try {
      final courses = await widget.repository.listCourses();
      if (!mounted) return;
      var selected = preferCourseId ?? _selectedCourseId;
      if (selected != null && !courses.any((course) => course.id == selected)) {
        selected = null;
      }
      _lessonsByCourse.clear();
      await _loadAllLessons(courses);
      if (!mounted) return;
      setState(() {
        _courses = courses;
        _loadingCourses = false;
        _selectedCourseId = selected;
        _creatingCourse = false;
        _expandedCourseIds.clear();
        if (selected != null) _expandedCourseIds.add(selected);
        if (selected == null) {
          _selectedLessonId = null;
          _scenes = [];
          _criteria = [];
        } else if (preferCourseId != null) {
          _selectedLessonId = null;
          _scenes = [];
          _criteria = [];
        }
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _loadingCourses = false);
      _snack(error);
    }
  }

  Future<void> _loadLessons(String courseId) async {
    try {
      final lessons = await widget.repository.listLessons(courseId);
      if (!mounted) return;
      setState(() {
        _lessonsByCourse[courseId] = lessons;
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

  // ── 场景编辑工作区 ──────────────────────────────────────────────

  /// 有未保存修改时先问：保存并继续 / 丢弃修改继续 / 留下（返回 false）。
  Future<bool> _leaveSceneEditorIfDirty() async {
    if (!_sceneDirty) return true;
    final choice = await showDialog<_DirtyChoice>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('有未保存的修改'),
        content: const Text('这个场景有未保存的修改，处理后再继续。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('留在此处'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, _DirtyChoice.discard),
            child: const Text('丢弃修改继续'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, _DirtyChoice.save),
            child: const Text('保存并继续'),
          ),
        ],
      ),
    );
    if (choice == _DirtyChoice.discard) {
      _sceneDirty = false;
      return true;
    }
    if (choice == _DirtyChoice.save) {
      final saved = await _sceneEditorKey.currentState?.submit() ?? false;
      return saved;
    }
    return false;
  }

  Future<void> _openSceneEditor({qc.Scene? scene}) async {
    if (!await _leaveSceneEditorIfDirty()) return;
    if (!mounted) return;
    setState(() {
      _creatingScene = scene == null;
      _editingScene = scene;
      _sceneDirty = false;
    });
  }

  void _closeSceneEditor() {
    setState(() {
      _creatingScene = false;
      _editingScene = null;
      _sceneDirty = false;
    });
  }

  Future<void> _cancelSceneEditor() async {
    if (!await _leaveSceneEditorIfDirty()) return;
    if (!mounted) return;
    _closeSceneEditor();
  }

  /// 保存场景：失败保留输入并留在工作区（返回 false）；成功关闭工作区并刷新列表。
  Future<bool> _persistScene(qc.Scene draft) async {
    try {
      if (draft.id.isEmpty) {
        await widget.repository.createScene(draft);
        if (!mounted) return true;
        _showInfo('已创建场景');
      } else {
        await widget.repository.updateScene(draft);
        if (!mounted) return true;
        _showInfo('场景已保存');
      }
    } catch (error) {
      if (mounted) _snack(error);
      return false;
    }
    if (!mounted) return true;
    _closeSceneEditor();
    await _refreshLessonDetails();
    return true;
  }

  // ── 选择与切换 ──────────────────────────────────────────────────

  Future<void> _selectCourse(qc.Course course) async {
    if (!await _leaveSceneEditorIfDirty()) return;
    if (!mounted) return;
    _closeSceneEditor();
    setState(() {
      _creatingCourse = false;
      _selectedCourseId = course.id;
      _selectedLessonId = null;
      _expandedCourseIds.add(course.id);
      _scenes = [];
      _criteria = [];
    });
    await _loadLessons(course.id);
  }

  Future<void> _selectLesson(qc.Lesson lesson, {bool closeDrawer = false}) async {
    final lessonId = lesson.id;
    if (lessonId == null || lessonId.isEmpty) {
      _snack('这个课时缺少 ID，无法读取场景与验收标准');
      return;
    }
    if (!await _leaveSceneEditorIfDirty()) return;
    if (!mounted) return;
    _closeSceneEditor();
    setState(() {
      _selectedLessonId = lessonId;
      _scenes = [];
      _criteria = [];
    });
    if (closeDrawer) _closeDrawer();
    await _refreshLessonDetails();
  }

  Future<void> _backToCourse() async {
    if (!await _leaveSceneEditorIfDirty()) return;
    if (!mounted) return;
    _closeSceneEditor();
    setState(() => _selectedLessonId = null);
  }

  void _closeDrawer() {
    if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _startNewCourse() async {
    if (!await _leaveSceneEditorIfDirty()) return;
    if (!mounted) return;
    _closeSceneEditor();
    setState(() {
      _creatingCourse = true;
      _selectedCourseId = null;
      _selectedLessonId = null;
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
    if (!await confirmDelete(
      context,
      '课程',
      impact: '将连同该课程下的全部课时、场景与验收标准一并删除。',
    )) {
      return;
    }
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
      setState(() => _lessonsByCourse[saved.courseId] = lessons);
      _showInfo('课时已保存');
    } catch (error) {
      if (mounted) _snack(error);
    }
  }

  Future<void> _deleteLesson() async {
    final lesson = _selectedLesson;
    if (lesson?.id == null) return;
    if (!await confirmDelete(
      context,
      '课时',
      impact: '将连同该课时的场景与验收标准一并删除。',
    )) {
      return;
    }
    try {
      await widget.repository.deleteLesson(lesson!.id!);
      if (!mounted) return;
      _closeSceneEditor();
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

  Future<void> _deleteScene(qc.Scene scene) async {
    if (!await confirmDelete(
      context,
      '场景',
      impact: '其他场景指向该场景的分支选项将失效。',
    )) {
      return;
    }
    try {
      await widget.repository.deleteScene(scene.id);
      if (!mounted) return;
      _showInfo('场景已删除');
      if (_editingScene?.id == scene.id) _closeSceneEditor();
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

  /// 移动验收标准归属：只改 sceneId，不改 ID 与已有引用。
  Future<void> _moveCriterion(qc.Criterion criterion) async {
    final target = await showCriterionMoveDialog(
      context,
      criterion: criterion,
      scenes: _scenes,
    );
    if (target == null) return;
    if (target == (criterion.sceneId ?? '')) return;
    try {
      await widget.repository.updateCriterion(
        qc.Criterion(
          id: criterion.id,
          lessonId: criterion.lessonId,
          sceneId: target,
          title: criterion.title,
          description: criterion.description,
        ),
      );
      if (!mounted) return;
      _showInfo('验收标准已移动');
      await _refreshLessonDetails();
    } catch (error) {
      if (mounted) _snack(error);
    }
  }

  Future<void> _deleteCriterion(qc.Criterion criterion) async {
    if (!await confirmDelete(
      context,
      '验收标准',
      impact: '引用该标准的场景关联将失效。',
    )) {
      return;
    }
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
    return LayoutBuilder(
      builder: (context, constraints) {
        final narrow = constraints.maxWidth < kStudioNarrowBreakpoint;
        return Scaffold(
          key: _scaffoldKey,
          appBar: AppBar(
            leading: narrow
                ? IconButton(
                    tooltip: '打开资源树',
                    icon: const Icon(Icons.menu),
                    onPressed: () => _scaffoldKey.currentState?.openDrawer(),
                  )
                : null,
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
          drawer: narrow
              ? Drawer(child: SafeArea(child: _buildSidebar(closeDrawer: true)))
              : null,
          body: narrow
              ? _buildMain(narrow: true)
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(width: 320, child: _buildSidebar()),
                    const VerticalDivider(width: 1, thickness: 1),
                    Expanded(child: _buildMain()),
                  ],
                ),
        );
      },
    );
  }

  Widget _buildSidebar({bool closeDrawer = false}) {
    final theme = Theme.of(context);
    final query = _searchController.text.trim().toLowerCase();
    final courses = _courses.where((course) {
      if (query.isEmpty) return true;
      return course.title.toLowerCase().contains(query) ||
          course.name.toLowerCase().contains(query);
    }).toList();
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
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: TextField(
            key: const ValueKey('course-search'),
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              hintText: '搜索课程...',
              prefixIcon: Icon(Icons.search, size: 18),
              isDense: true,
              border: OutlineInputBorder(),
            ),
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
              : courses.isEmpty
              ? Center(
                  child: Text(
                    '没有匹配的课程',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.outline,
                    ),
                  ),
                )
              : ListView.builder(
                  itemCount: courses.length,
                  itemBuilder: (context, index) {
                    final course = courses[index];
                    final expanded = _expandedCourseIds.contains(course.id);
                    final lessons =
                        _lessonsByCourse[course.id] ?? const <qc.Lesson>[];
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ListTile(
                          selected:
                              !_creatingCourse &&
                              course.id == _selectedCourseId,
                          leading: IconButton(
                            tooltip: expanded ? '折叠课程' : '展开课程',
                            icon: Icon(
                              expanded
                                  ? Icons.expand_more
                                  : Icons.chevron_right,
                              size: 20,
                            ),
                            onPressed: () => setState(() {
                              if (expanded) {
                                _expandedCourseIds.remove(course.id);
                              } else {
                                _expandedCourseIds.add(course.id);
                              }
                            }),
                          ),
                          title: Text(course.title),
                          subtitle: Text('${course.name} · ${course.level}'),
                          trailing: Text(
                            '${lessons.length} 课时',
                            style: theme.textTheme.bodySmall,
                          ),
                          onTap: () async {
                            if (closeDrawer) _closeDrawer();
                            await _selectCourse(course);
                          },
                        ),
                        if (expanded)
                          if (lessons.isEmpty)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(56, 4, 16, 8),
                              child: Text(
                                '这个课程还没有课时',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.outline,
                                ),
                              ),
                            )
                          else
                            for (final lesson in lessons)
                              ListTile(
                                dense: true,
                                contentPadding: const EdgeInsets.only(
                                  left: 56,
                                  right: 16,
                                ),
                                selected: lesson.id == _selectedLessonId,
                                title: Text(lesson.title),
                                subtitle: Text(
                                  lesson.content.isEmpty
                                      ? (lesson.id ?? '')
                                      : lesson.content,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                onTap: () async {
                                  await _selectLesson(
                                    lesson,
                                    closeDrawer: closeDrawer,
                                  );
                                },
                              ),
                      ],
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
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(
              _lessons.isEmpty
                  ? '这个课程还没有课时'
                  : '${_lessons.length} 课时 · 在上方树中展开课时',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.outline,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildMain({bool narrow = false}) {
    Widget content = _buildMainContent();
    if (!narrow) return content;
    final course = _selectedCourse;
    if (course == null) return content;
    final lesson = _selectedLesson;
    final path = lesson == null
        ? course.title
        : '${course.title} / ${lesson.title}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
          child: Text(
            path,
            key: const ValueKey('main-breadcrumb'),
            style: Theme.of(context).textTheme.titleSmall,
          ),
        ),
        const Divider(height: 1),
        Expanded(child: content),
      ],
    );
  }

  Widget _buildMainContent() {
    final lesson = _selectedLesson;
    if (_creatingScene || _editingScene != null) {
      if (lesson == null) return _buildBlankState();
      return SceneEditor(
        key: _sceneEditorKey,
        lessonId: lesson.id ?? '',
        scene: _editingScene,
        criteria: _criteria,
        onSave: _persistScene,
        onCancel: _cancelSceneEditor,
        onDirtyChanged: (dirty) => _sceneDirty = dirty,
      );
    }
    if (_creatingCourse) {
      return CourseEditor(
        key: const ValueKey('new-course'),
        onSave: _saveCourse,
        onCancel: _cancelNewCourse,
      );
    }
    if (lesson != null) {
      return LessonWorkspace(
        key: ValueKey('lesson-${lesson.id}'),
        lesson: lesson,
        scenes: _scenes,
        criteria: _criteria,
        onSaveLesson: _saveLesson,
        onDeleteLesson: _deleteLesson,
        onAddScene: () => _openSceneEditor(),
        onEditScene: (scene) => _openSceneEditor(scene: scene),
        onDeleteScene: _deleteScene,
        onAddCriterion: _addCriterion,
        onEditCriterion: _editCriterion,
        onMoveCriterion: _moveCriterion,
        onDeleteCriterion: _deleteCriterion,
        onBackToCourse: _backToCourse,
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
    return _buildBlankState();
  }

  Widget _buildBlankState() {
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
