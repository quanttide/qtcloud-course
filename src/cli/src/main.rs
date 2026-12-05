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
    /// 与课程服务交互：查看内容实体、用 JSON 文件更新数据
    Api {
        #[command(subcommand)]
        action: ApiAction,
    },
}

#[derive(Subcommand)]
enum ApiAction {
    /// 列出全部课程
    Courses,
    /// 列出某课程的课时
    Lessons {
        /// 课程 ID（如 vibe-creating）
        course: String,
    },
    /// 列出某课时的场景
    Scenes {
        /// 课时 ID（如 vibe-creating-lesson1-hello-world）
        lesson: String,
    },
    /// 列出某课时的验收标准
    Criteria {
        /// 课时 ID
        lesson: String,
    },
    /// 查看单个实体
    Get {
        /// 资源类型：course / lesson / scene / criterion
        resource: String,
        /// 实体 ID
        id: String,
    },
    /// 删除实体
    Delete {
        /// 资源类型：course / lesson / scene / criterion
        resource: String,
        /// 实体 ID
        id: String,
    },
    /// 用 JSON 文件整体更新实体（打印服务端保存后的结果）
    Put {
        /// 资源类型：course / lesson / scene / criterion
        resource: String,
        /// 实体 ID
        id: String,
        /// 实体 JSON 文件
        file: PathBuf,
    },
}

#[derive(Subcommand)]
enum CourseAction {
    /// 从 Markdown 原始资料生成课程蓝图
    Blueprint {
        #[arg(long)]
        from: PathBuf,
        #[arg(long)]
        to: PathBuf,
        /// 指定课程主题（默认从文件名推断）
        #[arg(long)]
        topic: Option<String>,
    },
    /// 基于已有课程蓝图迭代设计
    Design {
        #[arg(long)]
        file: PathBuf,
        #[arg(long)]
        instruction: String,
        #[arg(long)]
        to: PathBuf,
    },
    /// 将课程蓝图 JSON 渲染为 HTML 预览
    Preview {
        #[arg(long)]
        from: PathBuf,
        #[arg(long)]
        to: PathBuf,
        /// 自定义 HTML 模板文件（含 {{TITLE}} {{DESCRIPTION}} {{CONTENT}} 占位符）
        #[arg(long)]
        template: Option<PathBuf>,
    },
}

#[derive(Subcommand)]
enum LessonAction {
    /// 从 Markdown 原始资料生成课时蓝图
    Blueprint {
        #[arg(long)]
        from: PathBuf,
        #[arg(long)]
        to: PathBuf,
        /// 指定课时主题（默认从文件名推断）
        #[arg(long)]
        topic: Option<String>,
    },
    /// 基于已有课时蓝图迭代设计
    Design {
        #[arg(long)]
        file: PathBuf,
        #[arg(long)]
        instruction: String,
        #[arg(long)]
        to: PathBuf,
    },
    /// 将课时蓝图 JSON 渲染为 DAG HTML 预览
    Preview {
        #[arg(long)]
        from: PathBuf,
        #[arg(long)]
        to: PathBuf,
        /// 自定义 HTML 模板文件（含 {{TITLE}} {{DESCRIPTION}} {{CONTENT}} 占位符）
        #[arg(long)]
        template: Option<PathBuf>,
    },
}

#[derive(Subcommand)]
enum SceneAction {
    /// 从 Markdown 原始资料生成场景蓝图
    Blueprint {
        #[arg(long)]
        from: PathBuf,
        #[arg(long)]
        to: PathBuf,
        /// 指定场景主题（默认从文件名推断）
        #[arg(long)]
        topic: Option<String>,
    },
    /// 基于已有场景蓝图迭代设计
    Design {
        #[arg(long)]
        file: PathBuf,
        #[arg(long)]
        instruction: String,
        #[arg(long)]
        to: PathBuf,
    },
    /// 将场景蓝图 JSON 渲染为 HTML 预览
    Preview {
        #[arg(long)]
        from: PathBuf,
        #[arg(long)]
        to: PathBuf,
        /// 自定义 HTML 模板文件（含 {{TITLE}} {{DESCRIPTION}} {{CONTENT}} 占位符）
        #[arg(long)]
        template: Option<PathBuf>,
    },
}

fn main() {
    let cli = Cli::parse();
    match cli.command {
        Commands::Course { action } => match action {
            CourseAction::Blueprint { from, to, topic } => {
                qtcloud_course_cli::course::run_blueprint(&from, &to, topic.as_deref(), None);
            }
            CourseAction::Design {
                file,
                instruction,
                to,
            } => {
                qtcloud_course_cli::course::run_design(&file, &instruction, &to, None);
            }
            CourseAction::Preview { from, to, template } => {
                qtcloud_course_cli::preview::run_course(&from, &to, template.as_deref());
            }
        },
        Commands::Lesson { action } => match action {
            LessonAction::Blueprint { from, to, topic } => {
                qtcloud_course_cli::lesson::run_blueprint(&from, &to, topic.as_deref(), None);
            }
            LessonAction::Design {
                file,
                instruction,
                to,
            } => {
                qtcloud_course_cli::lesson::run_design(&file, &instruction, &to, None);
            }
            LessonAction::Preview { from, to, template } => {
                qtcloud_course_cli::preview::run_lesson(&from, &to, template.as_deref());
            }
        },
        Commands::Api { action } => {
            let config = qtcloud_course_cli::config::AppConfig::from_env();
            match action {
                ApiAction::Courses => {
                    qtcloud_course_cli::provider::run_courses(&config.api_base_url);
                }
                ApiAction::Lessons { course } => {
                    qtcloud_course_cli::provider::run_lessons(&course, &config.api_base_url);
                }
                ApiAction::Scenes { lesson } => {
                    qtcloud_course_cli::provider::run_scenes(&lesson, &config.api_base_url);
                }
                ApiAction::Criteria { lesson } => {
                    qtcloud_course_cli::provider::run_criteria(&lesson, &config.api_base_url);
                }
                ApiAction::Get { resource, id } => {
                    qtcloud_course_cli::provider::run_get(&resource, &id, &config.api_base_url);
                }
                ApiAction::Delete { resource, id } => {
                    qtcloud_course_cli::provider::run_delete(&resource, &id, &config.api_base_url);
                }
                ApiAction::Put { resource, id, file } => {
                    qtcloud_course_cli::provider::run_put(
                        &resource,
                        &id,
                        &file.to_string_lossy(),
                        &config.api_base_url,
                    );
                }
            }
        }
        Commands::Scene { action } => match action {
            SceneAction::Blueprint { from, to, topic } => {
                qtcloud_course_cli::scene::run_blueprint(&from, &to, topic.as_deref(), None);
            }
            SceneAction::Design {
                file,
                instruction,
                to,
            } => {
                qtcloud_course_cli::scene::run_design(&file, &instruction, &to, None);
            }
            SceneAction::Preview { from, to, template } => {
                qtcloud_course_cli::preview::run_scene(&from, &to, template.as_deref());
            }
        },
    }
}
