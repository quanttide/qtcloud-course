import 'package:flutter/material.dart';
import 'package:quanttide_course/quanttide_course.dart' as qc;

import '../models/studio_models.dart';
import '../services/auth_api.dart';
import '../services/course_api.dart';
import '../theme/studio_theme.dart';
import '../widgets/blueprint_dialog.dart';
import '../widgets/confirm.dart';
import '../widgets/course_detail.dart';
import '../widgets/course_editor.dart';
import '../widgets/course_home.dart';
import '../widgets/criterion_dialog.dart';
import '../widgets/example_dialog.dart';
import '../widgets/lesson_workspace.dart';
import '../widgets/prompt_preview_dialog.dart';
import '../widgets/scene_editor.dart';
import '../widgets/scene_view.dart';
import 'login_screen.dart';

/// 课程云 Studio 主界面：课程首页 + 课程内工作区（课程详情 / 课时工作区 / 场景编辑器）。
class StudioScreen extends StatefulWidget {
  const StudioScreen({super.key, required this.repository, this.auth});

  final CourseRepository repository;
  final AuthApi? auth;

  @override
  State<StudioScreen> createState() => _StudioScreenState();
}

/// 窄窗断点：视口宽度低于此值时课程内左侧导航折叠为抽屉。
const double kStudioNarrowBreakpoint = 1024;

enum _DirtyChoice { save, discard }

class _StudioScreenState extends State<StudioScreen> {
  late final AuthApi _auth;
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  final _searchController = TextEditingController();
  final _sceneEditorKey = GlobalKey<SceneEditorState>();

  List<StudioCourse> _courses = [];
  List<CourseLevel> _levels = [];
  final Map<String, List<StudioLesson>> _lessonsByCourse = {};
  List<qc.Scene> _scenes = [];
  List<qc.Criterion> _criteria = [];
  CourseBlueprint? _blueprint;
  List<CourseExample> _examples = [];
  List<Plan> _plans = [];

  String? _selectedCourseId;
  String? _selectedLessonId;
  bool _creatingCourse = false;
  bool _editingCourse = false;
  bool _loadingCourses = true;
  bool _loggedIn = false;

  // 场景浏览 / 编辑工作区：同一时间只展示或编辑一个场景。
  qc.Scene? _viewingScene;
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

  StudioCourse? get _selectedCourse {
    for (final course in _courses) {
      if (course.id == _selectedCourseId) return course;
    }
    return null;
  }

  int get _selectedCourseIndex {
    final index = _courses.indexWhere((c) => c.id == _selectedCourseId);
    return index >= 0 ? index + 1 : 1;
  }

  List<StudioLesson> get _lessons =>
      _lessonsByCourse[_selectedCourseId] ?? const <StudioLesson>[];

  StudioLesson? get _selectedLesson {
    for (final lesson in _lessons) {
      if (lesson.id == _selectedLessonId) return lesson;
    }
    return null;
  }

  int get _selectedLessonIndex {
    final index = _lessons.indexWhere((l) => l.id == _selectedLessonId);
    return index >= 0 ? index + 1 : 1;
  }

  qc.Scene? get _currentViewingScene {
    final viewing = _viewingScene;
    if (viewing == null) return null;
    for (final scene in _scenes) {
      if (scene.id == viewing.id) return scene;
    }
    return viewing;
  }

  int _sceneIndexOf(qc.Scene scene) {
    final index = _scenes.indexWhere((item) => item.id == scene.id);
    return index >= 0 ? index + 1 : 1;
  }

  Map<String, int> get _lessonCounts => {
    for (final entry in _lessonsByCourse.entries) entry.key: entry.value.length,
  };

  void _resetScheme() {
    _blueprint = null;
    _examples = [];
    _plans = [];
  }

  Future<void> _loadScheme(String courseId) async {
    try {
      final blueprint = await widget.repository.getCourseBlueprint(courseId);
      final examples = await widget.repository.listExamples(courseId);
      final plans = await widget.repository.listPlans(courseId);
      if (!mounted || _selectedCourseId != courseId) return;
      setState(() {
        _blueprint = blueprint;
        _examples = examples;
        _plans = plans;
      });
    } catch (error) {
      if (mounted && _selectedCourseId == courseId) _snack(error);
    }
  }

  Future<void> _loadCourses({
    String? preferCourseId,
    bool preserveSelection = false,
  }) async {
    try {
      final courses = await widget.repository.listCourses();
      var levels = _levels;
      try {
        levels = await widget.repository.listLevels();
      } catch (_) {
        // 学年字典取不到时保留上次结果，不阻塞课程列表。
      }
      List<StudioLesson> allLessons = const [];
      try {
        allLessons = await widget.repository.listAllLessons();
      } catch (_) {
        // 全局课时接口失败时降级为按课程拉取，不阻塞课程列表。
      }
      if (!mounted) return;

      final grouped = <String, List<StudioLesson>>{
        for (final course in courses) course.id: <StudioLesson>[],
      };
      if (allLessons.isNotEmpty || courses.isEmpty) {
        for (final lesson in allLessons) {
          grouped.putIfAbsent(lesson.courseId, () => []).add(lesson);
        }
      } else {
        for (final course in courses) {
          try {
            grouped[course.id] = await widget.repository.listLessons(course.id);
          } catch (_) {
            // 单个课程的课时取不到不阻塞整体加载。
          }
        }
      }
      if (!mounted) return;

      var selectedCourse = preserveSelection
          ? _selectedCourseId
          : (preferCourseId ?? _selectedCourseId);
      if (selectedCourse != null &&
          !courses.any((course) => course.id == selectedCourse)) {
        selectedCourse = null;
      }

      String? selectedLesson;
      if (preserveSelection && selectedCourse != null) {
        final courseLessons = grouped[selectedCourse] ?? const <StudioLesson>[];
        if (_selectedLessonId != null &&
            courseLessons.any((lesson) => lesson.id == _selectedLessonId)) {
          selectedLesson = _selectedLessonId;
        }
      }

      _lessonsByCourse
        ..clear()
        ..addAll(grouped);

      setState(() {
        _courses = courses;
        _levels = levels;
        _loadingCourses = false;
        _selectedCourseId = selectedCourse;
        if (!preserveSelection) {
          _creatingCourse = false;
          _editingCourse = false;
        }
        if (selectedCourse == null) {
          _selectedLessonId = null;
          _scenes = [];
          _criteria = [];
          _viewingScene = null;
          _resetScheme();
        } else if (preserveSelection) {
          _selectedLessonId = selectedLesson;
          if (selectedLesson == null) {
            _scenes = [];
            _criteria = [];
            _viewingScene = null;
          }
        } else {
          _selectedLessonId = null;
          _scenes = [];
          _criteria = [];
          _viewingScene = null;
          _resetScheme();
        }
      });

      if (preserveSelection && selectedLesson != null) {
        await _refreshLessonDetails();
      }
      if (selectedCourse != null) {
        await _loadScheme(selectedCourse);
      }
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
          _viewingScene = null;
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
        final viewing = _viewingScene;
        if (viewing != null) {
          for (final scene in scenes) {
            if (scene.id == viewing.id) {
              _viewingScene = scene;
              break;
            }
          }
        }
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

  Future<void> _openSceneView(qc.Scene scene) async {
    if (!await _leaveSceneEditorIfDirty()) return;
    if (!mounted) return;
    setState(() {
      _viewingScene = scene;
      _creatingScene = false;
      _editingScene = null;
      _sceneDirty = false;
    });
  }

  void _backToLessonWorkspace() {
    setState(() => _viewingScene = null);
  }

  Future<void> _openSceneEditor({qc.Scene? scene}) async {
    if (!await _leaveSceneEditorIfDirty()) return;
    if (!mounted) return;
    setState(() {
      _creatingScene = scene == null;
      _editingScene = scene;
      if (scene == null) _viewingScene = null;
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

  /// 保存场景：失败保留输入并留在工作区（返回 false）；成功关闭工作区并进入场景展示页。
  Future<bool> _persistScene(qc.Scene draft) async {
    late qc.Scene saved;
    try {
      if (draft.id.isEmpty) {
        saved = await widget.repository.createScene(draft);
        if (!mounted) return true;
        _showInfo('已创建场景');
      } else {
        saved = await widget.repository.updateScene(draft);
        if (!mounted) return true;
        _showInfo('场景已保存');
      }
    } catch (error) {
      if (mounted) _snack(error);
      return false;
    }
    if (!mounted) return true;
    setState(() {
      _creatingScene = false;
      _editingScene = null;
      _sceneDirty = false;
      _viewingScene = saved;
    });
    await _refreshLessonDetails();
    return true;
  }

  // ── 选择与切换 ──────────────────────────────────────────────────

  Future<void> _selectCourse(
    StudioCourse course, {
    bool closeDrawer = false,
  }) async {
    if (!await _leaveSceneEditorIfDirty()) return;
    if (!mounted) return;
    _closeSceneEditor();
    setState(() {
      _creatingCourse = false;
      _editingCourse = false;
      _selectedCourseId = course.id;
      _selectedLessonId = null;
      _scenes = [];
      _criteria = [];
      _viewingScene = null;
      _resetScheme();
    });
    if (closeDrawer) _closeDrawer();
    await _loadLessons(course.id);
    await _loadScheme(course.id);
  }

  Future<void> _selectLesson(
    StudioLesson lesson, {
    bool closeDrawer = false,
  }) async {
    final lessonId = lesson.id;
    if (lessonId == null || lessonId.isEmpty) {
      _snack('这个课时缺少 ID，无法读取场景与验收标准');
      return;
    }
    if (!await _leaveSceneEditorIfDirty()) return;
    if (!mounted) return;
    _closeSceneEditor();
    setState(() {
      _editingCourse = false;
      _selectedLessonId = lessonId;
      _scenes = [];
      _criteria = [];
      _viewingScene = null;
    });
    if (closeDrawer) _closeDrawer();
    await _refreshLessonDetails();
  }

  Future<void> _backToCourse({bool closeDrawer = false}) async {
    if (!await _leaveSceneEditorIfDirty()) return;
    if (!mounted) return;
    _closeSceneEditor();
    setState(() {
      _editingCourse = false;
      _selectedLessonId = null;
      _viewingScene = null;
    });
    if (closeDrawer) _closeDrawer();
  }

  Future<void> _backToCourseHome({bool closeDrawer = false}) async {
    if (!await _leaveSceneEditorIfDirty()) return;
    if (!mounted) return;
    _closeSceneEditor();
    setState(() {
      _creatingCourse = false;
      _editingCourse = false;
      _selectedCourseId = null;
      _selectedLessonId = null;
      _scenes = [];
      _criteria = [];
      _viewingScene = null;
      _resetScheme();
    });
    if (closeDrawer) _closeDrawer();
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
      _editingCourse = false;
      _selectedCourseId = null;
      _selectedLessonId = null;
      _scenes = [];
      _criteria = [];
      _viewingScene = null;
      _resetScheme();
    });
    _closeDrawer();
  }

  void _cancelNewCourse() {
    setState(() => _creatingCourse = false);
  }

  Future<void> _saveCourse(StudioCourse draft) async {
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
      _closeSceneEditor();
      setState(() {
        _editingCourse = false;
        _selectedCourseId = null;
        _selectedLessonId = null;
        _scenes = [];
        _criteria = [];
        _viewingScene = null;
        _resetScheme();
      });
      _showInfo('课程已删除');
      await _loadCourses();
    } catch (error) {
      if (mounted) _snack(error);
    }
  }

  Future<void> _addLesson() async {
    final courseId = _selectedCourseId;
    if (courseId == null) return;
    final draft = await showDialog<StudioLesson>(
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

  Future<bool> _saveLesson(StudioLesson draft) async {
    try {
      final saved = await widget.repository.updateLesson(draft);
      final lessons = await widget.repository.listLessons(saved.courseId);
      if (!mounted) return true;
      setState(() => _lessonsByCourse[saved.courseId] = lessons);
      _showInfo('课时已保存');
      return true;
    } catch (error) {
      if (mounted) _snack(error);
      return false;
    }
  }

  Future<void> _deleteLesson() async {
    final lesson = _selectedLesson;
    if (lesson?.id == null) return;
    if (!await confirmDelete(context, '课时', impact: '将连同该课时的场景与验收标准一并删除。')) {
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
        _viewingScene = null;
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
      impact: '其他场景「学习过程」中指向该场景的分支选项将失效。',
    )) {
      return;
    }
    try {
      await widget.repository.deleteScene(scene.id);
      if (!mounted) return;
      _showInfo('场景已删除');
      if (_editingScene?.id == scene.id) _closeSceneEditor();
      if (_viewingScene?.id == scene.id) {
        setState(() => _viewingScene = null);
      }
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
      impact: '各场景「验收关联」中引用该标准的选项将失效。',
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

  // ── 教学层与计划组装（Provider v0.2.3） ─────────────────────

  Future<void> _editBlueprint() async {
    final courseId = _selectedCourseId;
    if (courseId == null) return;
    final draft = await showBlueprintDialog(
      context,
      lessons: _lessons,
      blueprint: _blueprint,
    );
    if (draft == null) return;
    try {
      final saved = await widget.repository.saveCourseBlueprint(
        courseId,
        draft,
      );
      if (!mounted) return;
      setState(() => _blueprint = saved);
      _showInfo('课程蓝图已保存');
    } catch (error) {
      if (mounted) _snack(error);
    }
  }

  Future<void> _addExample() async {
    final courseId = _selectedCourseId;
    if (courseId == null) return;
    final draft = await showExampleDialog(context, lessons: _lessons);
    if (draft == null) return;
    await _persistExample(courseId, draft.version, draft);
  }

  Future<void> _editExample(CourseExample example) async {
    final courseId = _selectedCourseId;
    if (courseId == null) return;
    final draft = await showExampleDialog(
      context,
      lessons: _lessons,
      example: example,
    );
    if (draft == null) return;
    await _persistExample(courseId, example.version, draft);
  }

  Future<void> _persistExample(
    String courseId,
    String version,
    CourseExample example,
  ) async {
    try {
      await widget.repository.saveExample(courseId, version, example);
      if (!mounted) return;
      _showInfo('例子版本已保存');
      final examples = await widget.repository.listExamples(courseId);
      if (!mounted) return;
      setState(() => _examples = examples);
    } catch (error) {
      if (mounted) _snack(error);
    }
  }

  Future<void> _createPlan(String example, String scope) async {
    final courseId = _selectedCourseId;
    if (courseId == null) return;
    try {
      final plan = await widget.repository.createPlan(
        courseId,
        example: example,
        scope: scope,
      );
      if (!mounted) return;
      _showInfo('计划已生成');
      final plans = await widget.repository.listPlans(courseId);
      if (!mounted) return;
      setState(() {
        _plans = plans.any((item) => item.id == plan.id)
            ? plans
            : [...plans, plan];
      });
    } catch (error) {
      if (mounted) _snack(error);
    }
  }

  Future<void> _previewPrompt(String exampleVersion) async {
    final courseId = _selectedCourseId;
    final lessonId = _selectedLessonId;
    if (courseId == null || lessonId == null) return;
    try {
      final preview = await widget.repository.getPromptPreview(
        courseId,
        exampleVersion,
        lessonId,
      );
      if (!mounted) return;
      await showPromptPreviewDialog(context, preview);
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

  String? _buildBreadcrumb() {
    if (_creatingCourse) return '课程 / 新建课程';
    final course = _selectedCourse;
    if (course == null) return null;
    final lesson = _selectedLesson;
    if (lesson == null) return '课程 / ${course.title}';
    return '${course.title} / ${lesson.title}';
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final narrow = constraints.maxWidth < kStudioNarrowBreakpoint;
        final inCourse = _selectedCourse != null && !_creatingCourse;

        return Scaffold(
          key: _scaffoldKey,
          appBar: StudioTopBar(
            narrow: narrow,
            inCourse: inCourse,
            loading: _loadingCourses,
            loggedIn: _loggedIn,
            breadcrumb: _buildBreadcrumb(),
            onOpenDrawer: () => _scaffoldKey.currentState?.openDrawer(),
            onRefresh: () => _loadCourses(preserveSelection: true),
            onToggleLogin: _toggleLogin,
          ),
          drawer: (narrow && inCourse)
              ? Drawer(
                  backgroundColor: StudioColors.surface,
                  child: SafeArea(
                    child: _buildCourseSidebar(closeDrawer: true),
                  ),
                )
              : null,
          body: _buildBody(narrow: narrow, inCourse: inCourse),
        );
      },
    );
  }

  Widget _buildBody({required bool narrow, required bool inCourse}) {
    if (_creatingCourse) {
      return CourseEditor(
        key: const ValueKey('new-course'),
        levels: _levels,
        onSave: _saveCourse,
        onCancel: _cancelNewCourse,
      );
    }

    if (!inCourse) {
      return CourseHome(
        courses: _courses,
        levels: _levels,
        lessonCounts: _lessonCounts,
        loading: _loadingCourses,
        searchController: _searchController,
        onSelectCourse: (course) => _selectCourse(course),
        onCreateCourse: _startNewCourse,
      );
    }

    if (narrow) {
      return _buildMain(narrow: true);
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(width: 280, child: _buildCourseSidebar()),
        const VerticalDivider(width: 1, thickness: 1),
        Expanded(child: _buildMain(narrow: false)),
      ],
    );
  }

  /// 课程内左侧导航（280px）：返回入口 + 当前课程标题 + 课时列表 + 新建课时。
  Widget _buildCourseSidebar({bool closeDrawer = false}) {
    final course = _selectedCourse;
    if (course == null) return const SizedBox.shrink();
    final lessons = _lessons;
    final onCourseDetail = _selectedLesson == null;

    return Container(
      color: StudioColors.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            child: _selectedLesson == null
                ? Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () =>
                          _backToCourseHome(closeDrawer: closeDrawer),
                      style: TextButton.styleFrom(
                        foregroundColor: StudioColors.muted,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 6,
                        ),
                      ),
                      icon: const Icon(Icons.arrow_back, size: 16),
                      label: const Text('课程'),
                    ),
                  )
                : Row(
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: () =>
                                _backToCourse(closeDrawer: closeDrawer),
                            style: TextButton.styleFrom(
                              foregroundColor: StudioColors.muted,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 6,
                              ),
                            ),
                            icon: const Icon(Icons.arrow_back, size: 16),
                            label: const Text('返回课程详情'),
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () =>
                            _backToCourseHome(closeDrawer: closeDrawer),
                        style: TextButton.styleFrom(
                          foregroundColor: StudioColors.muted,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 6,
                          ),
                        ),
                        child: const Text('课程'),
                      ),
                    ],
                  ),
          ),
          const Divider(),
          // 当前课程标题（点击回到课程详情）
          InkWell(
            onTap: onCourseDetail
                ? null
                : () => _backToCourse(closeDrawer: closeDrawer),
            child: Container(
              decoration: BoxDecoration(
                color: onCourseDetail
                    ? StudioColors.softBlue
                    : StudioColors.surface,
                border: Border(
                  left: BorderSide(
                    width: 3,
                    color: onCourseDetail
                        ? StudioColors.cobalt
                        : Colors.transparent,
                  ),
                ),
              ),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  StudioEyebrow(course.name.toUpperCase()),
                  const SizedBox(height: 4),
                  Text(
                    course.title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: StudioColors.ink,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Divider(),
          // 课时列表
          Expanded(
            child: lessons.isEmpty
                ? const Padding(
                    padding: EdgeInsets.fromLTRB(20, 20, 16, 16),
                    child: Text(
                      '这个课程还没有课时',
                      style: TextStyle(fontSize: 13, color: StudioColors.muted),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: lessons.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 2),
                    itemBuilder: (context, index) {
                      final lesson = lessons[index];
                      final selected = lesson.id == _selectedLessonId;
                      final subtitle = lesson.content.isEmpty
                          ? (lesson.id ?? '')
                          : lesson.content;
                      return InkWell(
                        onTap: () =>
                            _selectLesson(lesson, closeDrawer: closeDrawer),
                        child: Container(
                          decoration: BoxDecoration(
                            color: selected
                                ? StudioColors.softBlue
                                : Colors.transparent,
                            border: Border(
                              left: BorderSide(
                                width: 3,
                                color: selected
                                    ? StudioColors.cobalt
                                    : Colors.transparent,
                              ),
                            ),
                          ),
                          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: 24,
                                child: Text(
                                  '${index + 1}.',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: selected
                                        ? StudioColors.cobalt
                                        : StudioColors.muted,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      lesson.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: selected
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                        color: StudioColors.ink,
                                      ),
                                    ),
                                    if (subtitle.isNotEmpty) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        subtitle,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: StudioColors.muted,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          const Divider(),
          Padding(
            padding: const EdgeInsets.all(12),
            child: OutlinedButton.icon(
              onPressed: () {
                if (closeDrawer) _closeDrawer();
                _addLesson();
              },
              icon: const Icon(Icons.add, size: 18),
              label: const Text('新建课时'),
            ),
          ),
        ],
      ),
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
          color: StudioColors.surface,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: Text(
            path,
            key: const ValueKey('main-breadcrumb'),
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: StudioColors.ink,
            ),
          ),
        ),
        const Divider(),
        Expanded(child: content),
      ],
    );
  }

  Widget _buildMainContent() {
    final lesson = _selectedLesson;
    if (_creatingScene || _editingScene != null) {
      if (lesson == null) return const SizedBox.shrink();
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
    if (lesson != null) {
      final viewing = _currentViewingScene;
      if (viewing != null) {
        return SceneView(
          key: ValueKey('scene-view-${viewing.id}'),
          scene: viewing,
          sceneIndex: _sceneIndexOf(viewing),
          scenes: _scenes,
          criteria: _criteria,
          onEdit: () => _openSceneEditor(scene: viewing),
          onDelete: () => _deleteScene(viewing),
          onBack: _backToLessonWorkspace,
        );
      }
      return LessonWorkspace(
        key: ValueKey('lesson-${lesson.id}'),
        lesson: lesson,
        lessonIndex: _selectedLessonIndex,
        scenes: _scenes,
        criteria: _criteria,
        onSaveLesson: _saveLesson,
        onDeleteLesson: _deleteLesson,
        onAddScene: () => _openSceneEditor(),
        onViewScene: _openSceneView,
        onDeleteScene: _deleteScene,
        onAddCriterion: _addCriterion,
        onEditCriterion: _editCriterion,
        onMoveCriterion: _moveCriterion,
        onDeleteCriterion: _deleteCriterion,
        examples: _examples,
        onPreviewPrompt: _previewPrompt,
      );
    }
    final course = _selectedCourse;
    if (course != null) {
      if (_editingCourse) {
        return CourseEditor(
          key: ValueKey('course-${course.id}'),
          course: course,
          courseIndex: _selectedCourseIndex,
          levels: _levels,
          onSave: _saveCourse,
          onCancel: () => setState(() => _editingCourse = false),
        );
      }
      return CourseDetail(
        key: ValueKey('course-detail-${course.id}'),
        course: course,
        levels: _levels,
        courseIndex: _selectedCourseIndex,
        lessons: _lessons,
        onEditCourse: () => setState(() => _editingCourse = true),
        onDeleteCourse: _deleteCourse,
        onAddLesson: _addLesson,
        onSelectLesson: (item) => _selectLesson(item),
        blueprint: _blueprint,
        examples: _examples,
        plans: _plans,
        onEditBlueprint: _editBlueprint,
        onAddExample: _addExample,
        onEditExample: _editExample,
        onCreatePlan: _createPlan,
      );
    }
    return const SizedBox.shrink();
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
      StudioLesson(title: title, courseId: widget.courseId, content: content),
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
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              key: const ValueKey('new-lesson-title'),
              controller: _title,
              decoration: const InputDecoration(labelText: '课时标题'),
            ),
            const SizedBox(height: 14),
            TextField(
              key: const ValueKey('new-lesson-content'),
              controller: _content,
              decoration: const InputDecoration(labelText: '课件路径'),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              StudioErrorText(_error!),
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
