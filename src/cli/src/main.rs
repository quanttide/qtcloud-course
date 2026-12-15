use std::path::PathBuf;

use clap::{Parser, Subcommand};

#[derive(Parser)]
#[command(name = "qtcloud-course", version)]
struct Cli {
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

fn api_base_url() -> String {
    qtcloud_course_cli::config::AppConfig::from_env().api_base_url
}

fn main() {
    let cli = Cli::parse();
    match cli.command {
        Commands::Course { action } => match action {
            CourseAction::List => {
                qtcloud_course_cli::provider::run_courses(&api_base_url());
            }
            CourseAction::Create { file } => {
                qtcloud_course_cli::provider::run_create_course(
                    &file.to_string_lossy(),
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
                    &api_base_url(),
                );
            }
            CourseAction::Delete { id } => {
                qtcloud_course_cli::provider::run_delete("course", &id, &api_base_url());
            }
        },
        Commands::Lesson { action } => match action {
            LessonAction::List { course } => {
                qtcloud_course_cli::provider::run_lessons(&course, &api_base_url());
            }
            LessonAction::Create { course, file } => {
                qtcloud_course_cli::provider::run_create_lesson(
                    &course,
                    &file.to_string_lossy(),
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
                    &api_base_url(),
                );
            }
            LessonAction::Delete { id } => {
                qtcloud_course_cli::provider::run_delete("lesson", &id, &api_base_url());
            }
        },
        Commands::Scene { action } => match action {
            SceneAction::List { lesson } => {
                qtcloud_course_cli::provider::run_scenes(&lesson, &api_base_url());
            }
            SceneAction::Create { lesson, file } => {
                qtcloud_course_cli::provider::run_create_scene(
                    &lesson,
                    &file.to_string_lossy(),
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
                    &api_base_url(),
                );
            }
            SceneAction::Delete { id } => {
                qtcloud_course_cli::provider::run_delete("scene", &id, &api_base_url());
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
                    &api_base_url(),
                );
            }
            CriterionAction::Delete { id } => {
                qtcloud_course_cli::provider::run_delete("criterion", &id, &api_base_url());
            }
        },
    }
}
