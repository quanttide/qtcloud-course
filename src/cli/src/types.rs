use serde::{Deserialize, Serialize};

/// 课程蓝图（Program → Course → Phase → Lesson，不含 Scene）
#[derive(Debug, Serialize, Deserialize, Clone)]
pub struct CourseBlueprint {
    pub title: String,
    pub description: String,
    pub courses: Vec<Course>,
}

/// 课程（顶层下的一个子课程）
#[derive(Debug, Serialize, Deserialize, Clone)]
pub struct Course {
    pub title: String,
    pub description: String,
    pub phases: Vec<Phase>,
}

/// 阶段
#[derive(Debug, Serialize, Deserialize, Clone)]
pub struct Phase {
    pub title: String,
    pub description: String,
    pub lessons: Vec<Lesson>,
}

/// 课时（课程蓝图层级只含标题/描述/时长，不含 Scene）
#[derive(Debug, Serialize, Deserialize, Clone)]
pub struct Lesson {
    pub title: String,
    pub description: String,
}

/// 课时蓝图（单个 Lesson 的 Scene 级详细设计）
#[derive(Debug, Serialize, Deserialize, Clone)]
pub struct LessonBlueprint {
    pub title: String,
    pub description: String,
    pub scenes: Vec<Scene>,
}

/// 场景
///
/// 每个场景是一个操作步骤。异常分支通过嵌套的 `exception` 字段表达。
/// 场景序列按操作流程排序。
/// 如需更细粒度，可通过 `steps` 字段拆分子步骤。
#[derive(Debug, Serialize, Deserialize, Clone)]
pub struct Scene {
    pub title: String,
    pub description: String,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub exception: Option<ExceptionScene>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub steps: Option<Vec<Step>>,
}

/// 异常场景（嵌套在父场景中）
#[derive(Debug, Serialize, Deserialize, Clone)]
pub struct ExceptionScene {
    pub title: String,
    pub description: String,
}

/// 场景蓝图（单个 Scene 的 Step 级详细设计）
#[derive(Debug, Serialize, Deserialize, Clone)]
pub struct SceneBlueprint {
    pub title: String,
    pub description: String,
    pub steps: Vec<Step>,
}

/// 步骤（场景内的子步骤，按顺序执行，不分支）
#[derive(Debug, Serialize, Deserialize, Clone)]
pub struct Step {
    pub title: String,
    pub description: String,
}

/// Schema 校验结果
#[derive(Debug)]
pub struct ValidationResult {
    pub valid: bool,
    pub errors: Vec<String>,
}

/// 校验课程蓝图 JSON 数据结构完整性（Program → Course → Phase → Lesson）
pub fn validate_course_json(json: &serde_json::Value) -> ValidationResult {
    let mut errors = Vec::new();

    if !json
        .get("title")
        .and_then(|v| v.as_str())
        .is_some_and(|s| !s.is_empty())
    {
        errors.push("顶层缺少非空 'title' 字段".to_string());
    }
    if !json
        .get("description")
        .and_then(|v| v.as_str())
        .is_some_and(|s| !s.is_empty())
    {
        errors.push("顶层缺少非空 'description' 字段".to_string());
    }

    let courses = match json.get("courses") {
        Some(v) if v.is_array() => v.as_array().unwrap(),
        _ => {
            errors.push("缺少 'courses' 数组".to_string());
            return ValidationResult {
                valid: false,
                errors,
            };
        }
    };

    for (i, course) in courses.iter().enumerate() {
        if !course
            .get("title")
            .and_then(|v| v.as_str())
            .is_some_and(|s| !s.is_empty())
        {
            errors.push(format!("courses[{}] 缺少非空 'title' 字段", i));
        }
        if !course
            .get("description")
            .and_then(|v| v.as_str())
            .is_some_and(|s| !s.is_empty())
        {
            errors.push(format!("courses[{}] 缺少非空 'description' 字段", i));
        }

        let phases = match course.get("phases") {
            Some(v) if v.is_array() => v.as_array().unwrap(),
            _ => {
                errors.push(format!("courses[{}] 缺少 'phases' 数组", i));
                continue;
            }
        };

        for (j, phase) in phases.iter().enumerate() {
            if !phase
                .get("title")
                .and_then(|v| v.as_str())
                .is_some_and(|s| !s.is_empty())
            {
                errors.push(format!(
                    "courses[{}].phases[{}] 缺少非空 'title' 字段",
                    i, j
                ));
            }
            if !phase
                .get("description")
                .and_then(|v| v.as_str())
                .is_some_and(|s| !s.is_empty())
            {
                errors.push(format!(
                    "courses[{}].phases[{}] 缺少非空 'description' 字段",
                    i, j
                ));
            }

            let lessons = match phase.get("lessons") {
                Some(v) if v.is_array() => v.as_array().unwrap(),
                _ => {
                    errors.push(format!("courses[{}].phases[{}] 缺少 'lessons' 数组", i, j));
                    continue;
                }
            };

            for (k, lesson) in lessons.iter().enumerate() {
                if !lesson
                    .get("title")
                    .and_then(|v| v.as_str())
                    .is_some_and(|s| !s.is_empty())
                {
                    errors.push(format!(
                        "courses[{}].phases[{}].lessons[{}] 缺少非空 'title' 字段",
                        i, j, k
                    ));
                }
                if !lesson
                    .get("description")
                    .and_then(|v| v.as_str())
                    .is_some_and(|s| !s.is_empty())
                {
                    errors.push(format!(
                        "courses[{}].phases[{}].lessons[{}] 缺少非空 'description' 字段",
                        i, j, k
                    ));
                }
            }
        }
    }

    ValidationResult {
        valid: errors.is_empty(),
        errors,
    }
}

/// 校验课时蓝图 JSON 数据结构完整性（Lesson + Scenes）
pub fn validate_lesson_json(json: &serde_json::Value) -> ValidationResult {
    let mut errors = Vec::new();

    if !json
        .get("title")
        .and_then(|v| v.as_str())
        .is_some_and(|s| !s.is_empty())
    {
        errors.push("缺少非空 'title' 字段".to_string());
    }
    if !json
        .get("description")
        .and_then(|v| v.as_str())
        .is_some_and(|s| !s.is_empty())
    {
        errors.push("缺少非空 'description' 字段".to_string());
    }

    let scenes = match json.get("scenes") {
        Some(v) if v.is_array() => v.as_array().unwrap(),
        _ => {
            errors.push("缺少 'scenes' 数组".to_string());
            return ValidationResult {
                valid: false,
                errors,
            };
        }
    };

    for (i, scene) in scenes.iter().enumerate() {
        if !scene
            .get("title")
            .and_then(|v| v.as_str())
            .is_some_and(|s| !s.is_empty())
        {
            errors.push(format!("scenes[{}] 缺少非空 'title' 字段", i));
        }
        if let Some(exception) = scene.get("exception") {
            if !exception.is_object() {
                errors.push(format!(
                    "scenes[{}] 'exception' 必须为对象（含 title/description）",
                    i
                ));
            } else {
                if !exception
                    .get("title")
                    .and_then(|v| v.as_str())
                    .is_some_and(|s| !s.is_empty())
                {
                    errors.push(format!("scenes[{}].exception 缺少非空 'title' 字段", i));
                }
            }
        }
    }

    ValidationResult {
        valid: errors.is_empty(),
        errors,
    }
}

/// 校验场景蓝图 JSON 数据结构完整性（Scene + Steps）
pub fn validate_scene_json(json: &serde_json::Value) -> ValidationResult {
    let mut errors = Vec::new();

    if !json
        .get("title")
        .and_then(|v| v.as_str())
        .is_some_and(|s| !s.is_empty())
    {
        errors.push("缺少非空 'title' 字段".to_string());
    }
    if !json
        .get("description")
        .and_then(|v| v.as_str())
        .is_some_and(|s| !s.is_empty())
    {
        errors.push("缺少非空 'description' 字段".to_string());
    }

    let steps = match json.get("steps") {
        Some(v) if v.is_array() => v.as_array().unwrap(),
        _ => {
            errors.push("缺少 'steps' 数组".to_string());
            return ValidationResult {
                valid: false,
                errors,
            };
        }
    };

    for (i, step) in steps.iter().enumerate() {
        if !step
            .get("title")
            .and_then(|v| v.as_str())
            .is_some_and(|s| !s.is_empty())
        {
            errors.push(format!("steps[{}] 缺少非空 'title' 字段", i));
        }
    }

    ValidationResult {
        valid: errors.is_empty(),
        errors,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_validate_lesson_valid() {
        let json = serde_json::json!({
            "title": "版本发布",
            "description": "掌握手动发布流程",
            "scenes": [
                {"title": "更新版本号", "description": "修改配置文件"},
                {"title": "更新CHANGELOG", "description": "添加记录", "exception": {"title": "缺条目", "description": "补写"}}
            ]
        });
        let r = validate_lesson_json(&json);
        assert!(r.valid, "合法课时蓝图应通过: {:?}", r.errors);
    }

    #[test]
    fn test_validate_lesson_missing_title() {
        let json = serde_json::json!({"description": "test", "scenes": []});
        let r = validate_lesson_json(&json);
        assert!(!r.valid);
        assert!(r.errors.iter().any(|e| e.contains("title")));
    }

    #[test]
    fn test_validate_lesson_exception_must_be_object() {
        let json = serde_json::json!({
            "title": "t", "description": "d",
            "scenes": [{"title": "s", "description": "d", "exception": true}]
        });
        let r = validate_lesson_json(&json);
        assert!(!r.valid);
        assert!(r.errors[0].contains("exception"));
    }

    #[test]
    fn test_validate_scene_valid() {
        let json = serde_json::json!({
            "title": "更新版本号",
            "description": "修改版本字段",
            "steps": [
                {"title": "找到配置文件", "description": "打开 pyproject.toml"},
                {"title": "递增版本", "description": "按 SemVer 规则"}
            ]
        });
        let r = validate_scene_json(&json);
        assert!(r.valid, "合法场景蓝图应通过: {:?}", r.errors);
    }

    #[test]
    fn test_validate_scene_missing_steps() {
        let json = serde_json::json!({"title": "t", "description": "d"});
        let r = validate_scene_json(&json);
        assert!(!r.valid);
        assert!(r.errors.iter().any(|e| e.contains("steps")));
    }

    #[test]
    fn test_validate_scene_step_missing_title() {
        let json = serde_json::json!({
            "title": "t", "description": "d",
            "steps": [{"description": "no title"}]
        });
        let r = validate_scene_json(&json);
        assert!(!r.valid);
        assert!(r.errors.iter().any(|e| e.contains("title")));
    }
}
