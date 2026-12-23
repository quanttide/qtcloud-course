use std::path::PathBuf;

use clap::{Parser, Subcommand};

const DEFAULT_AUTH_URL: &str = "https://api.quanttide.com/qtcloud-auth";

#[derive(Parser)]
#[command(name = "qtcloud-course", version)]
struct Cli {
    /// 令牌所属的身份云地址，须与登录时用的地址一致
    #[arg(long, global = true, env = "QTCLOUD_COURSE_AUTH_URL")]
    auth: Option<String>,

    #[command(subcommand)]
    command: Commands,
}

#[derive(Subcommand)]
enum Commands {
    /// 课程相关操作
    Course {
        #[command(subcommand)]
        action: CourseAction,
    },
    /// 课时相关操作
    Lesson {
        #[command(subcommand)]
        action: LessonAction,
    },
    /// 场景相关操作
    Scene {
        #[command(subcommand)]
        action: SceneAction,
    },
    /// 验收标准相关操作
    Criterion {
        #[command(subcommand)]
        action: CriterionAction,
    },
    /// 学年字典相关操作
    Level {
        #[command(subcommand)]
        action: LevelAction,
    },
}

#[derive(Subcommand)]
enum CourseAction {
    /// 列出全部课程
    List,
    /// 新建课程
    Create {
        /// 课程 JSON 文件
        file: PathBuf,
    },
    /// 查看单个课程
    Get {
        /// 课程 ID
        id: String,
    },
    /// 用 JSON 文件整体更新课程（打印服务端保存后的结果）
    Update {
        /// 课程 ID
        id: String,
        /// 课程 JSON 文件
        file: PathBuf,
    },
    /// 删除课程
    Delete {
        /// 课程 ID
        id: String,
    },
    /// 课程蓝图（章结构与章内课时顺序）
    Blueprint {
        #[command(subcommand)]
        action: BlueprintAction,
    },
    /// 例子版本（计划输入，换例子只改这一层）
    Example {
        #[command(subcommand)]
        action: ExampleAction,
    },
    /// 计划（蓝图 + 例子组装出的正式文本）
    Plan {
        #[command(subcommand)]
        action: PlanAction,
    },
    /// 组装提示词预览（不调用大模型）
    Prompt {
        #[command(subcommand)]
        action: PromptAction,
    },
}

#[derive(Subcommand)]
enum BlueprintAction {
    /// 查看课程蓝图
    Get {
        /// 课程 ID
        course: String,
    },
    /// 用 JSON 文件更新课程蓝图（不存在则创建）
    Update {
        /// 课程 ID
        course: String,
        /// 课程蓝图 JSON 文件
        file: PathBuf,
    },
}

#[derive(Subcommand)]
enum ExampleAction {
    /// 列出某课程的例子版本
    List {
        /// 课程 ID
        course: String,
    },
    /// 查看单个例子版本
    Get {
        /// 课程 ID
        course: String,
        /// 例子版本（如 storefront）
        version: String,
    },
    /// 用 JSON 文件写入例子版本（不存在则创建）
    Update {
        /// 课程 ID
        course: String,
        /// 例子版本
        version: String,
        /// 例子 JSON 文件
        file: PathBuf,
    },
}

#[derive(Subcommand)]
enum PlanAction {
    /// 列出某课程的计划
    List {
        /// 课程 ID
        course: String,
        /// 按例子版本过滤
        #[arg(long)]
        example: Option<String>,
        /// 按范围过滤（章名、课时 ID 或 all）
        #[arg(long)]
        scope: Option<String>,
    },
    /// 生成计划（大模型组装；同键已有则覆盖）
    Create {
        /// 课程 ID
        course: String,
        /// 例子版本
        example: String,
        /// 范围：章名、课时 ID 或 all
        scope: String,
    },
}

#[derive(Subcommand)]
enum PromptAction {
    /// 查看某课时在某例子版本下的组装提示词
    Get {
        /// 课程 ID
        course: String,
        /// 例子版本
        example: String,
        /// 课时 ID
        lesson: String,
    },
}

#[derive(Subcommand)]
enum LessonAction {
    /// 列出某课程的课时
    List {
        /// 课程 ID（如 vibe-creating）
        course: String,
    },
    /// 新建课时
    Create {
        /// 课程 ID
        course: String,
        /// 课时 JSON 文件
        file: PathBuf,
    },
    /// 查看单个课时
    Get {
        /// 课时 ID
        id: String,
    },
    /// 用 JSON 文件整体更新课时（打印服务端保存后的结果）
    Update {
        /// 课时 ID
        id: String,
        /// 课时 JSON 文件
        file: PathBuf,
    },
    /// 删除课时
    Delete {
        /// 课时 ID
        id: String,
    },
    /// 课时需求（卡片，随课时实体读写）
    Requirement {
        #[command(subcommand)]
        action: LessonFieldAction,
    },
    /// 课时意图（卡片，组装计划的判断依据）
    Intent {
        #[command(subcommand)]
        action: LessonFieldAction,
    },
    /// 课时蓝图（场景骨架与验收文案）
    Blueprint {
        #[command(subcommand)]
        action: LessonFieldAction,
    },
}

#[derive(Subcommand)]
enum LessonFieldAction {
    /// 查看课时字段
    Get {
        /// 课时 ID
        lesson: String,
    },
    /// 用 JSON 文件更新课时字段（先取整条课时，替换字段后整体 PUT）
    Update {
        /// 课时 ID
        lesson: String,
        /// 字段值的 JSON 文件
        file: PathBuf,
    },
}

#[derive(Subcommand)]
enum SceneAction {
    /// 列出某课时的场景
    List {
        /// 课时 ID（如 vibe-creating-lesson1-hello-world）
        lesson: String,
    },
    /// 新建场景
    Create {
        /// 课时 ID
        lesson: String,
        /// 场景 JSON 文件
        file: PathBuf,
    },
    /// 查看单个场景
    Get {
        /// 场景 ID
        id: String,
    },
    /// 用 JSON 文件整体更新场景（打印服务端保存后的结果）
    Update {
        /// 场景 ID
        id: String,
        /// 场景 JSON 文件
        file: PathBuf,
    },
    /// 删除场景
    Delete {
        /// 场景 ID
        id: String,
    },
}

#[derive(Subcommand)]
enum CriterionAction {
    /// 列出某课时的验收标准（含其下场景的）
    List {
        /// 课时 ID
        lesson: String,
    },
    /// 新建验收标准
    Create {
        /// 课时 ID
        lesson: String,
        /// 验收标准 JSON 文件
        file: PathBuf,
    },
    /// 查看单个验收标准
    Get {
        /// 验收标准 ID
        id: String,
    },
    /// 用 JSON 文件整体更新验收标准（打印服务端保存后的结果）
    Update {
        /// 验收标准 ID
        id: String,
        /// 验收标准 JSON 文件
        file: PathBuf,
    },
    /// 删除验收标准
    Delete {
        /// 验收标准 ID
        id: String,
    },
}

#[derive(Subcommand)]
enum LevelAction {
    /// 列出全部学年（按 sortOrder 升序，含停用项）
    List,
    /// 新建学年
    Create {
        /// 学年 JSON 文件（key 唯一且创建后不可改）
        file: PathBuf,
    },
    /// 查看单个学年
    Get {
        /// 学年 key（如 研一）
        id: String,
    },
    /// 用 JSON 文件整体更新学年（key 不可改；被课程引用时不能停用）
    Update {
        /// 学年 key
        id: String,
        /// 学年 JSON 文件
        file: PathBuf,
    },
    /// 删除学年（被课程引用时拒绝）
    Delete {
        /// 学年 key
        id: String,
    },
}

fn api_base_url() -> String {
    qtcloud_course_cli::config::AppConfig::from_env().api_base_url
}

fn auth_url(explicit: Option<&str>) -> String {
    explicit
        .map(str::trim)
        .filter(|value| !value.is_empty())
        .unwrap_or(DEFAULT_AUTH_URL)
        .trim_end_matches('/')
        .to_string()
}

fn needs_token(command: &Commands) -> bool {
    match command {
        Commands::Course { action } => match action {
            CourseAction::Create { .. }
            | CourseAction::Update { .. }
            | CourseAction::Delete { .. } => true,
            CourseAction::Blueprint { action } => {
                matches!(action, BlueprintAction::Update { .. })
            }
            CourseAction::Example { action } => matches!(action, ExampleAction::Update { .. }),
            CourseAction::Plan { action } => matches!(action, PlanAction::Create { .. }),
            CourseAction::Prompt { .. } | CourseAction::List | CourseAction::Get { .. } => false,
        },
        Commands::Lesson { action } => match action {
            LessonAction::Create { .. }
            | LessonAction::Update { .. }
            | LessonAction::Delete { .. } => true,
            LessonAction::Requirement { action }
            | LessonAction::Intent { action }
            | LessonAction::Blueprint { action } => {
                matches!(action, LessonFieldAction::Update { .. })
            }
            LessonAction::List { .. } | LessonAction::Get { .. } => false,
        },
        Commands::Scene { action } => matches!(
            action,
            SceneAction::Create { .. } | SceneAction::Update { .. } | SceneAction::Delete { .. }
        ),
        Commands::Criterion { action } => matches!(
            action,
            CriterionAction::Create { .. }
                | CriterionAction::Update { .. }
                | CriterionAction::Delete { .. }
        ),
        Commands::Level { action } => matches!(
            action,
            LevelAction::Create { .. } | LevelAction::Update { .. } | LevelAction::Delete { .. }
        ),
    }
}

fn main() {
    let cli = Cli::parse();
    let token = if needs_token(&cli.command) {
        match qtcloud_course_cli::credentials::token(&auth_url(cli.auth.as_deref())) {
            Ok(token) => Some(token),
            Err(error) => {
                eprintln!("{error}");
                std::process::exit(1);
            }
        }
    } else {
        None
    };
    let token = token.as_deref();

    match cli.command {
        Commands::Course { action } => match action {
            CourseAction::List => {
                qtcloud_course_cli::provider::run_courses(&api_base_url());
            }
            CourseAction::Create { file } => {
                qtcloud_course_cli::provider::run_create_course(
                    &file.to_string_lossy(),
                    token.unwrap_or_default(),
                    &api_base_url(),
                );
            }
            CourseAction::Get { id } => {
                qtcloud_course_cli::provider::run_get("course", &id, &api_base_url());
            }
            CourseAction::Update { id, file } => {
                qtcloud_course_cli::provider::run_put(
                    "course",
                    &id,
                    &file.to_string_lossy(),
                    token.unwrap_or_default(),
                    &api_base_url(),
                );
            }
            CourseAction::Delete { id } => {
                qtcloud_course_cli::provider::run_delete(
                    "course",
                    &id,
                    token.unwrap_or_default(),
                    &api_base_url(),
                );
            }
            CourseAction::Blueprint { action } => match action {
                BlueprintAction::Get { course } => {
                    qtcloud_course_cli::provider::run_course_blueprint(&course, &api_base_url());
                }
                BlueprintAction::Update { course, file } => {
                    qtcloud_course_cli::provider::run_put_course_blueprint(
                        &course,
                        &file.to_string_lossy(),
                        token.unwrap_or_default(),
                        &api_base_url(),
                    );
                }
            },
            CourseAction::Example { action } => match action {
                ExampleAction::List { course } => {
                    qtcloud_course_cli::provider::run_course_examples(&course, &api_base_url());
                }
                ExampleAction::Get { course, version } => {
                    qtcloud_course_cli::provider::run_course_example(
                        &course,
                        &version,
                        &api_base_url(),
                    );
                }
                ExampleAction::Update {
                    course,
                    version,
                    file,
                } => {
                    qtcloud_course_cli::provider::run_put_course_example(
                        &course,
                        &version,
                        &file.to_string_lossy(),
                        token.unwrap_or_default(),
                        &api_base_url(),
                    );
                }
            },
            CourseAction::Plan { action } => match action {
                PlanAction::List {
                    course,
                    example,
                    scope,
                } => {
                    qtcloud_course_cli::provider::run_course_plans(
                        &course,
                        example.as_deref(),
                        scope.as_deref(),
                        &api_base_url(),
                    );
                }
                PlanAction::Create {
                    course,
                    example,
                    scope,
                } => {
                    qtcloud_course_cli::provider::run_create_plan(
                        &course,
                        &example,
                        &scope,
                        token.unwrap_or_default(),
                        &api_base_url(),
                    );
                }
            },
            CourseAction::Prompt { action } => match action {
                PromptAction::Get {
                    course,
                    example,
                    lesson,
                } => {
                    qtcloud_course_cli::provider::run_prompt_preview(
                        &course,
                        &example,
                        &lesson,
                        &api_base_url(),
                    );
                }
            },
        },
        Commands::Lesson { action } => match action {
            LessonAction::List { course } => {
                qtcloud_course_cli::provider::run_lessons(&course, &api_base_url());
            }
            LessonAction::Create { course, file } => {
                qtcloud_course_cli::provider::run_create_lesson(
                    &course,
                    &file.to_string_lossy(),
                    token.unwrap_or_default(),
                    &api_base_url(),
                );
            }
            LessonAction::Get { id } => {
                qtcloud_course_cli::provider::run_get("lesson", &id, &api_base_url());
            }
            LessonAction::Update { id, file } => {
                qtcloud_course_cli::provider::run_put(
                    "lesson",
                    &id,
                    &file.to_string_lossy(),
                    token.unwrap_or_default(),
                    &api_base_url(),
                );
            }
            LessonAction::Delete { id } => {
                qtcloud_course_cli::provider::run_delete(
                    "lesson",
                    &id,
                    token.unwrap_or_default(),
                    &api_base_url(),
                );
            }
            LessonAction::Requirement { action } => match action {
                LessonFieldAction::Get { lesson } => {
                    qtcloud_course_cli::provider::run_lesson_field(
                        &lesson,
                        "requirement",
                        &api_base_url(),
                    );
                }
                LessonFieldAction::Update { lesson, file } => {
                    qtcloud_course_cli::provider::run_update_lesson_field(
                        &lesson,
                        "requirement",
                        &file.to_string_lossy(),
                        token.unwrap_or_default(),
                        &api_base_url(),
                    );
                }
            },
            LessonAction::Intent { action } => match action {
                LessonFieldAction::Get { lesson } => {
                    qtcloud_course_cli::provider::run_lesson_field(
                        &lesson,
                        "intent",
                        &api_base_url(),
                    );
                }
                LessonFieldAction::Update { lesson, file } => {
                    qtcloud_course_cli::provider::run_update_lesson_field(
                        &lesson,
                        "intent",
                        &file.to_string_lossy(),
                        token.unwrap_or_default(),
                        &api_base_url(),
                    );
                }
            },
            LessonAction::Blueprint { action } => match action {
                LessonFieldAction::Get { lesson } => {
                    qtcloud_course_cli::provider::run_lesson_field(
                        &lesson,
                        "blueprint",
                        &api_base_url(),
                    );
                }
                LessonFieldAction::Update { lesson, file } => {
                    qtcloud_course_cli::provider::run_update_lesson_field(
                        &lesson,
                        "blueprint",
                        &file.to_string_lossy(),
                        token.unwrap_or_default(),
                        &api_base_url(),
                    );
                }
            },
        },
        Commands::Scene { action } => match action {
            SceneAction::List { lesson } => {
                qtcloud_course_cli::provider::run_scenes(&lesson, &api_base_url());
            }
            SceneAction::Create { lesson, file } => {
                qtcloud_course_cli::provider::run_create_scene(
                    &lesson,
                    &file.to_string_lossy(),
                    token.unwrap_or_default(),
                    &api_base_url(),
                );
            }
            SceneAction::Get { id } => {
                qtcloud_course_cli::provider::run_get("scene", &id, &api_base_url());
            }
            SceneAction::Update { id, file } => {
                qtcloud_course_cli::provider::run_put(
                    "scene",
                    &id,
                    &file.to_string_lossy(),
                    token.unwrap_or_default(),
                    &api_base_url(),
                );
            }
            SceneAction::Delete { id } => {
                qtcloud_course_cli::provider::run_delete(
                    "scene",
                    &id,
                    token.unwrap_or_default(),
                    &api_base_url(),
                );
            }
        },
        Commands::Criterion { action } => match action {
            CriterionAction::List { lesson } => {
                qtcloud_course_cli::provider::run_criteria(&lesson, &api_base_url());
            }
            CriterionAction::Create { lesson, file } => {
                qtcloud_course_cli::provider::run_create_criterion(
                    &lesson,
                    &file.to_string_lossy(),
                    token.unwrap_or_default(),
                    &api_base_url(),
                );
            }
            CriterionAction::Get { id } => {
                qtcloud_course_cli::provider::run_get("criterion", &id, &api_base_url());
            }
            CriterionAction::Update { id, file } => {
                qtcloud_course_cli::provider::run_put(
                    "criterion",
                    &id,
                    &file.to_string_lossy(),
                    token.unwrap_or_default(),
                    &api_base_url(),
                );
            }
            CriterionAction::Delete { id } => {
                qtcloud_course_cli::provider::run_delete(
                    "criterion",
                    &id,
                    token.unwrap_or_default(),
                    &api_base_url(),
                );
            }
        },
        Commands::Level { action } => match action {
            LevelAction::List => {
                qtcloud_course_cli::provider::run_levels(&api_base_url());
            }
            LevelAction::Create { file } => {
                qtcloud_course_cli::provider::run_create_level(
                    &file.to_string_lossy(),
                    token.unwrap_or_default(),
                    &api_base_url(),
                );
            }
            LevelAction::Get { id } => {
                qtcloud_course_cli::provider::run_get("level", &id, &api_base_url());
            }
            LevelAction::Update { id, file } => {
                qtcloud_course_cli::provider::run_put(
                    "level",
                    &id,
                    &file.to_string_lossy(),
                    token.unwrap_or_default(),
                    &api_base_url(),
                );
            }
            LevelAction::Delete { id } => {
                qtcloud_course_cli::provider::run_delete(
                    "level",
                    &id,
                    token.unwrap_or_default(),
                    &api_base_url(),
                );
            }
        },
    }
}
