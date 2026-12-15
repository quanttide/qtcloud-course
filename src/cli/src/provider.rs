//! 课程服务（provider）客户端：读写内容实体（Course / Lesson / Scene / Criterion）。
//!
//! 模型与路径常量来自课程云标准库 `quanttide-course`；接口见 provider 的
//! `docs/api-references/provider.md`。

use quanttide_course::{
    course_lessons_path, course_path, criterion_path, lesson_criteria_path, lesson_path,
    lesson_scenes_path, scene_path, Course, Criterion, Lesson, Scene, ROUTE_COURSES,
    ROUTE_CRITERIA, ROUTE_LESSONS, ROUTE_SCENES,
};
use serde::de::DeserializeOwned;
use serde_json::Value;
use std::process;

/// 内容实体类型——对应服务端的四个资源根路径。
#[derive(Clone, Copy, Debug)]
pub enum Resource {
    Course,
    Lesson,
    Scene,
    Criterion,
}

impl Resource {
    /// 从命令行字符串解析；资源名固定单数。
    pub fn parse(raw: &str) -> Result<Self, String> {
        match raw {
            "course" => Ok(Resource::Course),
            "lesson" => Ok(Resource::Lesson),
            "scene" => Ok(Resource::Scene),
            "criterion" => Ok(Resource::Criterion),
            other => Err(format!(
                "未知资源 {}（可用：course / lesson / scene / criterion）",
                other
            )),
        }
    }

    /// 资源集合路径（带前导斜杠，来自标准库路由常量）。
    pub fn route(&self) -> &'static str {
        match self {
            Resource::Course => ROUTE_COURSES,
            Resource::Lesson => ROUTE_LESSONS,
            Resource::Scene => ROUTE_SCENES,
            Resource::Criterion => ROUTE_CRITERIA,
        }
    }

    /// 资源名（输出提示用，不带斜杠）。
    pub fn path(&self) -> &'static str {
        self.route().trim_start_matches('/')
    }

    /// 单个实体的路径。
    pub fn entity_path(&self, id: &str) -> String {
        match self {
            Resource::Course => course_path(id),
            Resource::Lesson => lesson_path(id),
            Resource::Scene => scene_path(id),
            Resource::Criterion => criterion_path(id),
        }
    }
}

/// Provider API 客户端。
pub struct ProviderClient {
    base_url: String,
    token: Option<String>,
    client: ureq::Agent,
}

impl ProviderClient {
    pub fn new(base_url: &str) -> Self {
        Self {
            base_url: base_url.trim_end_matches('/').to_string(),
            token: None,
            client: ureq::Agent::new(),
        }
    }

    /// 带管理员令牌的客户端（写操作使用）。
    pub fn with_token(mut self, token: Option<&str>) -> Self {
        self.token = token
            .map(str::trim)
            .filter(|value| !value.is_empty())
            .map(ToString::to_string);
        self
    }

    fn bearer(&self) -> Result<String, String> {
        let token = self
            .token
            .as_deref()
            .ok_or_else(|| "写操作需要登录：未找到令牌，先跑 qtcloud-auth login".to_string())?;
        Ok(format!("Bearer {token}"))
    }

    /// 全部课程（服务端按 ID 排，ID 是自增序号）
    pub fn courses(&self) -> Result<Vec<Course>, String> {
        self.get_typed(ROUTE_COURSES)
    }

    /// 某课程的课时
    pub fn course_lessons(&self, course_id: &str) -> Result<Vec<Lesson>, String> {
        self.get_typed(&course_lessons_path(course_id))
    }

    /// 课时详情
    pub fn lesson(&self, lesson_id: &str) -> Result<Lesson, String> {
        self.get_typed(&lesson_path(lesson_id))
    }

    /// 课时的场景（服务端按 sortOrder 升序）
    pub fn lesson_scenes(&self, lesson_id: &str) -> Result<Vec<Scene>, String> {
        self.get_typed(&lesson_scenes_path(lesson_id))
    }

    /// 课时的验收标准（含其下场景的）
    pub fn lesson_criteria(&self, lesson_id: &str) -> Result<Vec<Criterion>, String> {
        self.get_typed(&lesson_criteria_path(lesson_id))
    }

    /// 单个实体
    pub fn get_one(&self, resource: Resource, id: &str) -> Result<Value, String> {
        self.get(&resource.entity_path(id))
    }

    /// 整体更新实体（PUT）；返回服务端保存后的实体
    pub fn put(&self, resource: Resource, id: &str, body: &Value) -> Result<Value, String> {
        let bearer = self.bearer()?;
        let url = self.url(&resource.entity_path(id));
        let resp = self
            .client
            .put(&url)
            .set("Authorization", &bearer)
            .set("Content-Type", "application/json")
            .send_json(body.clone())
            .map_err(|e| format!("更新失败: {}", e))?;
        resp.into_json().map_err(|e| format!("解析响应失败: {}", e))
    }

    /// 创建实体（POST）；返回服务端创建的实体
    pub fn create(&self, path: &str, body: &Value) -> Result<Value, String> {
        let bearer = self.bearer()?;
        let url = self.url(path);
        let resp = self
            .client
            .post(&url)
            .set("Authorization", &bearer)
            .set("Content-Type", "application/json")
            .send_json(body.clone())
            .map_err(|e| format!("创建失败: {}", e))?;
        resp.into_json().map_err(|e| format!("解析响应失败: {}", e))
    }

    /// 删除实体（DELETE）
    pub fn delete(&self, resource: Resource, id: &str) -> Result<(), String> {
        let bearer = self.bearer()?;
        let url = self.url(&resource.entity_path(id));
        self.client
            .delete(&url)
            .set("Authorization", &bearer)
            .call()
            .map(|_| ())
            .map_err(|e| match e {
                ureq::Error::Status(404, _) => "资源不存在（404）".to_string(),
                other => format!("删除失败: {}", other),
            })
    }

    fn url(&self, path: &str) -> String {
        format!("{}{}", self.base_url, path)
    }

    fn get(&self, path: &str) -> Result<Value, String> {
        let resp = self
            .client
            .get(&self.url(path))
            .call()
            .map_err(|e| match e {
                ureq::Error::Status(404, _) => "资源不存在（404）".to_string(),
                other => format!("请求失败: {}", other),
            })?;
        resp.into_json().map_err(|e| format!("解析响应失败: {}", e))
    }

    fn get_typed<T: DeserializeOwned>(&self, path: &str) -> Result<T, String> {
        let value = self.get(path)?;
        serde_json::from_value(value).map_err(|e| format!("解析响应失败: {}", e))
    }
}

fn print_json<T: serde::Serialize>(value: &T) {
    println!("{}", serde_json::to_string_pretty(value).unwrap());
}

fn fail(message: String) -> ! {
    eprintln!("错误：{}", message);
    process::exit(1);
}

/// 列出课程
pub fn run_courses(api_base_url: &str) {
    match ProviderClient::new(api_base_url).courses() {
        Ok(data) => print_json(&data),
        Err(e) => fail(e),
    }
}

/// 列出某课程的课时
pub fn run_lessons(course_id: &str, api_base_url: &str) {
    match ProviderClient::new(api_base_url).course_lessons(course_id) {
        Ok(data) => print_json(&data),
        Err(e) => fail(e),
    }
}

/// 查看某课时的场景
pub fn run_scenes(lesson_id: &str, api_base_url: &str) {
    match ProviderClient::new(api_base_url).lesson_scenes(lesson_id) {
        Ok(data) => print_json(&data),
        Err(e) => fail(e),
    }
}

/// 查看某课时的验收标准
pub fn run_criteria(lesson_id: &str, api_base_url: &str) {
    match ProviderClient::new(api_base_url).lesson_criteria(lesson_id) {
        Ok(data) => print_json(&data),
        Err(e) => fail(e),
    }
}

/// 查看单个实体
pub fn run_get(resource: &str, id: &str, api_base_url: &str) {
    let resource = Resource::parse(resource).unwrap_or_else(|e| fail(e));
    match ProviderClient::new(api_base_url).get_one(resource, id) {
        Ok(data) => print_json(&data),
        Err(e) => fail(e),
    }
}

/// 删除单个实体
pub fn run_delete(resource: &str, id: &str, token: &str, api_base_url: &str) {
    let resource = Resource::parse(resource).unwrap_or_else(|e| fail(e));
    match ProviderClient::new(api_base_url)
        .with_token(Some(token))
        .delete(resource, id)
    {
        Ok(()) => println!("已删除 {} {}", resource.path(), id),
        Err(e) => fail(e),
    }
}

fn read_json_file(file: &str) -> Value {
    let raw = std::fs::read_to_string(file)
        .unwrap_or_else(|e| fail(format!("读取 {} 失败 - {}", file, e)));
    serde_json::from_str(&raw).unwrap_or_else(|e| fail(format!("JSON 解析失败 - {}", e)))
}

/// 用 JSON 文件整体更新实体，并打印服务端保存后的结果（更新是否生效以此为准）
pub fn run_put(resource: &str, id: &str, file: &str, token: &str, api_base_url: &str) {
    let resource = Resource::parse(resource).unwrap_or_else(|e| fail(e));
    let body = read_json_file(file);

    match ProviderClient::new(api_base_url)
        .with_token(Some(token))
        .put(resource, id, &body)
    {
        Ok(saved) => print_json(&saved),
        Err(e) => fail(e),
    }
}

fn run_create(path: &str, file: &str, token: &str, api_base_url: &str) {
    let body = read_json_file(file);
    match ProviderClient::new(api_base_url)
        .with_token(Some(token))
        .create(path, &body)
    {
        Ok(created) => print_json(&created),
        Err(e) => fail(e),
    }
}

/// 新建课程，并打印服务端创建的实体
pub fn run_create_course(file: &str, token: &str, api_base_url: &str) {
    run_create(ROUTE_COURSES, file, token, api_base_url);
}

/// 在某课程下新建课时，并打印服务端创建的实体
pub fn run_create_lesson(course_id: &str, file: &str, token: &str, api_base_url: &str) {
    run_create(&course_lessons_path(course_id), file, token, api_base_url);
}

/// 在某课时下新建场景，并打印服务端创建的实体
pub fn run_create_scene(lesson_id: &str, file: &str, token: &str, api_base_url: &str) {
    run_create(&lesson_scenes_path(lesson_id), file, token, api_base_url);
}

/// 在某课时下新建验收标准，并打印服务端创建的实体
pub fn run_create_criterion(lesson_id: &str, file: &str, token: &str, api_base_url: &str) {
    run_create(&lesson_criteria_path(lesson_id), file, token, api_base_url);
}
