//! 课程服务（provider）客户端：读写内容实体（Course / Lesson / Scene / Criterion）。
//!
//! 与 `course/lesson/scene blueprint`（LLM 生成蓝图）分开：这里是验证层——
//! 把蓝图或人工修改后的 JSON 真的推到服务里，再从服务读回来核对。
//! 接口见 provider 的 `docs/api-references/provider.md`；路径常量在 course-toolkit。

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
    /// 从命令行字符串解析；别名兼容单复数。
    pub fn parse(raw: &str) -> Result<Self, String> {
        match raw {
            "course" | "courses" => Ok(Resource::Course),
            "lesson" | "lessons" => Ok(Resource::Lesson),
            "scene" | "scenes" => Ok(Resource::Scene),
            "criterion" | "criteria" => Ok(Resource::Criterion),
            other => Err(format!(
                "未知资源 {}（可用：course / lesson / scene / criterion）",
                other
            )),
        }
    }

    pub fn path(&self) -> &'static str {
        match self {
            Resource::Course => "courses",
            Resource::Lesson => "lessons",
            Resource::Scene => "scenes",
            Resource::Criterion => "criteria",
        }
    }
}

/// Provider API 客户端。
pub struct ProviderClient {
    base_url: String,
    client: ureq::Agent,
}

impl ProviderClient {
    pub fn new(base_url: &str) -> Self {
        Self {
            base_url: base_url.trim_end_matches('/').to_string(),
            client: ureq::Agent::new(),
        }
    }

    /// 全部课程（服务端按 ID 排，ID 是自增序号）
    pub fn courses(&self) -> Result<Value, String> {
        self.get(&format!("{}/courses", self.base_url))
    }

    /// 某课程的课时
    pub fn course_lessons(&self, course_id: &str) -> Result<Value, String> {
        self.get(&format!("{}/courses/{}/lessons", self.base_url, course_id))
    }

    /// 课时详情
    pub fn lesson(&self, lesson_id: &str) -> Result<Value, String> {
        self.get(&format!("{}/lessons/{}", self.base_url, lesson_id))
    }

    /// 课时的场景（服务端按 sortOrder 升序）
    pub fn lesson_scenes(&self, lesson_id: &str) -> Result<Value, String> {
        self.get(&format!("{}/lessons/{}/scenes", self.base_url, lesson_id))
    }

    /// 课时的验收标准（含其下场景的）
    pub fn lesson_criteria(&self, lesson_id: &str) -> Result<Value, String> {
        self.get(&format!("{}/lessons/{}/criteria", self.base_url, lesson_id))
    }

    /// 单个实体
    pub fn get_one(&self, resource: Resource, id: &str) -> Result<Value, String> {
        self.get(&format!("{}/{}/{}", self.base_url, resource.path(), id))
    }

    /// 整体更新实体（PUT）；返回服务端保存后的实体
    pub fn put(&self, resource: Resource, id: &str, body: &Value) -> Result<Value, String> {
        let url = format!("{}/{}/{}", self.base_url, resource.path(), id);
        let resp = self
            .client
            .put(&url)
            .set("Content-Type", "application/json")
            .send_json(body.clone())
            .map_err(|e| format!("更新失败: {}", e))?;
        resp.into_json().map_err(|e| format!("解析响应失败: {}", e))
    }

    /// 删除实体（DELETE）
    pub fn delete(&self, resource: Resource, id: &str) -> Result<(), String> {
        let url = format!("{}/{}/{}", self.base_url, resource.path(), id);
        self.client
            .delete(&url)
            .call()
            .map(|_| ())
            .map_err(|e| match e {
                ureq::Error::Status(404, _) => "资源不存在（404）".to_string(),
                other => format!("删除失败: {}", other),
            })
    }

    /// 新建场景（挂在课时下）
    pub fn create_scene(&self, lesson_id: &str, body: &Value) -> Result<Value, String> {
        let url = format!("{}/lessons/{}/scenes", self.base_url, lesson_id);
        let resp = self
            .client
            .post(&url)
            .set("Content-Type", "application/json")
            .send_json(body.clone())
            .map_err(|e| format!("创建失败: {}", e))?;
        resp.into_json().map_err(|e| format!("解析响应失败: {}", e))
    }

    fn get(&self, url: &str) -> Result<Value, String> {
        let resp = self.client.get(url).call().map_err(|e| match e {
            ureq::Error::Status(404, _) => "资源不存在（404）".to_string(),
            other => format!("请求失败: {}", other),
        })?;
        resp.into_json().map_err(|e| format!("解析响应失败: {}", e))
    }
}

fn print_json(value: &Value) {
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
pub fn run_delete(resource: &str, id: &str, api_base_url: &str) {
    let resource = Resource::parse(resource).unwrap_or_else(|e| fail(e));
    match ProviderClient::new(api_base_url).delete(resource, id) {
        Ok(()) => println!("已删除 {} {}", resource.path(), id),
        Err(e) => fail(e),
    }
}

/// 用 JSON 文件整体更新实体，并打印服务端保存后的结果（更新是否生效以此为准）
pub fn run_put(resource: &str, id: &str, file: &str, api_base_url: &str) {
    let resource = Resource::parse(resource).unwrap_or_else(|e| fail(e));
    let raw = std::fs::read_to_string(file)
        .unwrap_or_else(|e| fail(format!("读取 {} 失败 - {}", file, e)));
    let body: Value =
        serde_json::from_str(&raw).unwrap_or_else(|e| fail(format!("JSON 解析失败 - {}", e)));

    match ProviderClient::new(api_base_url).put(resource, id, &body) {
        Ok(saved) => print_json(&saved),
        Err(e) => fail(e),
    }
}
