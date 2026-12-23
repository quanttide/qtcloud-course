use std::io::{BufRead, BufReader, Read, Write};
use std::net::{TcpListener, TcpStream};
use std::sync::{Arc, Mutex};
use std::thread;
use std::time::Duration;

use serde_json::Value;

use qtcloud_course_cli::provider::{ProviderClient, Resource};

// ── Helper: Mock Provider 服务器 ──────────────────────────────

/// 启动一个 mock Provider HTTP 服务器，返回 (base_url, stored_data)
fn start_mock_provider() -> (String, Arc<Mutex<Option<Value>>>) {
    let listener = TcpListener::bind("127.0.0.1:0").unwrap();
    let port = listener.local_addr().unwrap().port();
    let base_url = format!("http://127.0.0.1:{}", port);

    let stored: Arc<Mutex<Option<Value>>> = Arc::new(Mutex::new(None));
    let stored_clone = Arc::clone(&stored);

    thread::spawn(move || {
        for stream in listener.incoming().flatten() {
            handle_connection(stream, &stored_clone);
        }
    });

    // 等待服务器启动
    thread::sleep(Duration::from_millis(50));

    (base_url, stored)
}

fn handle_connection(stream: TcpStream, stored: &Mutex<Option<Value>>) {
    let mut reader = BufReader::new(stream);

    // 读取请求行
    let mut request_line = String::new();
    if reader.read_line(&mut request_line).unwrap_or(0) == 0 {
        return;
    }
    let request_line = request_line.trim_end().to_string();

    // 读取请求头，解析 Content-Length
    let mut content_length = 0usize;
    loop {
        let mut header = String::new();
        if reader.read_line(&mut header).unwrap_or(0) == 0 {
            break;
        }
        let header = header.trim_end();
        if header.is_empty() {
            break;
        }
        if let Some(len_str) = header
            .strip_prefix("Content-Length:")
            .or_else(|| header.strip_prefix("content-length:"))
        {
            content_length = len_str.trim().parse().unwrap_or(0);
        }
    }

    // 读取请求体
    let body_str = if content_length > 0 {
        let mut body = vec![0u8; content_length];
        let _ = reader.read_exact(&mut body);
        String::from_utf8(body).unwrap_or_default()
    } else {
        String::new()
    };

    // 构造响应：按当前路由（无 /v1 前缀，资源根路径）
    let json_response = |status: &str, body: String| {
        format!(
            "HTTP/1.1 {}\r\nContent-Type: application/json\r\nContent-Length: {}\r\nConnection: close\r\n\r\n{}",
            status,
            body.len(),
            body
        )
    };
    let not_found =
        || "HTTP/1.1 404 Not Found\r\nContent-Length: 0\r\nConnection: close\r\n\r\n".to_string();

    let response = if request_line.starts_with("DELETE /") {
        "HTTP/1.1 204 No Content\r\nConnection: close\r\n\r\n".to_string()
    } else if request_line.starts_with("POST /courses/") && request_line.contains("/plans ") {
        let mut value: Value = serde_json::from_str(body_str.trim()).unwrap_or(Value::Null);
        if let Some(obj) = value.as_object_mut() {
            obj.insert("id".to_string(), serde_json::json!("cour-1:plan"));
            obj.insert("courseId".to_string(), serde_json::json!("cour-1"));
            obj.insert("lessons".to_string(), serde_json::json!([]));
        }
        *stored.lock().unwrap() = Some(value.clone());
        json_response("201 Created", serde_json::to_string(&value).unwrap())
    } else if request_line.starts_with("POST /courses/")
        || request_line.starts_with("POST /lessons/")
        || request_line.starts_with("POST /levels ")
    {
        let mut value: Value = serde_json::from_str(body_str.trim()).unwrap_or(Value::Null);
        if let Some(obj) = value.as_object_mut() {
            obj.insert("id".to_string(), serde_json::json!("new-1"));
        }
        *stored.lock().unwrap() = Some(value.clone());
        json_response("201 Created", serde_json::to_string(&value).unwrap())
    } else if request_line.starts_with("PUT /lessons/")
        || request_line.starts_with("PUT /scenes/")
        || request_line.starts_with("PUT /courses/")
        || request_line.starts_with("PUT /levels/")
    {
        // 更新：把请求体存下并回显（CLI 以服务端返回值为准）
        let trimmed = body_str.trim();
        if let Ok(value) = serde_json::from_str::<Value>(trimmed) {
            *stored.lock().unwrap() = Some(value.clone());
            json_response("200 OK", serde_json::to_string(&value).unwrap())
        } else {
            not_found()
        }
    } else if request_line.starts_with("GET /levels ") {
        json_response(
            "200 OK",
            "[{\"id\":\"大一\",\"key\":\"大一\",\"sortOrder\":1,\"enabled\":true},{\"id\":\"研一\",\"key\":\"研一\",\"label\":\"研究生一年级\",\"sortOrder\":5,\"enabled\":true}]"
                .to_string(),
        )
    } else if request_line.starts_with("GET /levels/") {
        json_response(
            "200 OK",
            "{\"id\":\"研一\",\"key\":\"研一\",\"label\":\"研究生一年级\",\"sortOrder\":5,\"enabled\":true}".to_string(),
        )
    } else if request_line.starts_with("GET /courses ") {
        json_response(
            "200 OK",
            "[{\"id\":\"cour-1\",\"title\":\"氛围创作\",\"name\":\"vibe-creating\",\"level\":\"大一\",\"description\":\"课程介绍\",\"requirement\":{\"cards\":[{\"content\":\"零基础也能做出来\"}]},\"intent\":{\"cards\":[{\"title\":\"定位\",\"content\":\"用 AI 做出有人用的东西\"}]}}]"
                .to_string(),
        )
    } else if request_line.starts_with("GET /courses/cour-1/lessons ") {
        json_response(
            "200 OK",
            "[{\"title\":\"第一个作品\",\"id\":\"vibe-coding-lesson1-hello-world\",\"courseId\":\"cour-1\",\"content\":\"\",\"requirement\":{\"content\":\"需求正文\"},\"intent\":{\"content\":\"意图正文\"},\"blueprint\":{\"scenes\":[\"场景\"],\"criteria\":[\"验收\"]}}]"
                .to_string(),
        )
    } else if request_line.starts_with("GET /courses/cour-1/blueprint ") {
        json_response(
            "200 OK",
            "{\"id\":\"cour-1\",\"chapters\":[{\"name\":\"第一章 为自己\",\"lessons\":[\"less-1\"]}]}".to_string(),
        )
    } else if request_line.starts_with("GET /courses/cour-1/examples ") {
        json_response(
            "200 OK",
            "[{\"id\":\"cour-1:storefront\",\"courseId\":\"cour-1\",\"version\":\"storefront\",\"label\":\"门店中心版\"}]"
                .to_string(),
        )
    } else if request_line.starts_with("GET /courses/cour-1/examples/") {
        json_response(
            "200 OK",
            "{\"id\":\"cour-1:storefront\",\"courseId\":\"cour-1\",\"version\":\"storefront\",\"label\":\"门店中心版\",\"lessons\":{\"less-1\":{\"title\":\"做出你的地图\",\"fills\":[\"地图\"]}}}"
                .to_string(),
        )
    } else if request_line.starts_with("GET /courses/cour-1/prompt/") {
        json_response(
            "200 OK",
            "{\"system\":\"系统提示\",\"user\":\"用户提示\"}".to_string(),
        )
    } else if request_line.starts_with("GET /courses/cour-1/plans") {
        if request_line.contains("example=storefront") {
            json_response(
                "200 OK",
                "[{\"id\":\"cour-1:storefront:all\",\"courseId\":\"cour-1\",\"example\":\"storefront\",\"scope\":\"all\",\"lessons\":[]}]"
                    .to_string(),
            )
        } else {
            json_response("200 OK", "[]".to_string())
        }
    } else if request_line.starts_with("GET /lessons/") && request_line.contains("/scenes ") {
        json_response(
            "200 OK",
            "[{\"id\":\"scen-1\",\"lessonId\":\"less-1\",\"title\":\"场景一\",\"slug\":\"scene-1\",\"sortOrder\":1,\"body\":\"正文\",\"choices\":[]}]"
                .to_string(),
        )
    } else if request_line.starts_with("GET /lessons/") && request_line.contains("/criteria ") {
        json_response(
            "200 OK",
            "[{\"id\":\"cri-1\",\"lessonId\":\"less-1\",\"title\":\"完成场景\",\"description\":\"完成全部场景\"}]"
                .to_string(),
        )
    } else if request_line.starts_with("GET /lessons/") {
        json_response(
            "200 OK",
            "{\"title\":\"完整制作你的第一部漫画\",\"id\":\"vibe-creating-lesson1-hello-world\",\"courseId\":\"cour-1\",\"content\":\"vibe-creating/lesson1-hello-world/index.html\",\"requirement\":{\"content\":\"需求正文\"},\"intent\":{\"title\":\"意图\",\"content\":\"意图正文\"},\"blueprint\":{\"scenes\":[\"场景\"],\"criteria\":[\"验收\"]}}".to_string(),
        )
    } else {
        not_found()
    };

    // 写入响应
    let _ = reader.into_inner().write_all(response.as_bytes());
}

// ── 读课程服务与更新数据 ──────────────────────────────────────

#[test]
fn test_client_courses_lists_courses() {
    let (base_url, _stored) = start_mock_provider();
    let data = ProviderClient::new(&base_url)
        .courses()
        .expect("列课程应成功");

    let list = data.as_array().expect("课程列表应为数组");
    assert_eq!(list.len(), 1);
    assert_eq!(data[0]["id"].as_str(), Some("cour-1"));
    assert_eq!(data[0]["name"].as_str(), Some("vibe-creating"));
    assert_eq!(data[0]["title"].as_str(), Some("氛围创作"));
    assert_eq!(
        data[0]["requirement"]["cards"][0]["content"].as_str(),
        Some("零基础也能做出来"),
        "列表应保留 requirement 字段"
    );
    assert_eq!(
        data[0]["intent"]["cards"][0]["content"].as_str(),
        Some("用 AI 做出有人用的东西"),
        "列表应保留 intent 字段"
    );
}

#[test]
fn test_client_lesson_and_scenes() {
    let (base_url, _stored) = start_mock_provider();
    let client = ProviderClient::new(&base_url);

    let lesson = client.lesson("vibe-creating-lesson1-hello-world").unwrap();
    assert_eq!(lesson["title"].as_str(), Some("完整制作你的第一部漫画"));
    assert_eq!(lesson["courseId"].as_str(), Some("cour-1"));
    assert_eq!(
        lesson["requirement"]["content"].as_str(),
        Some("需求正文"),
        "课时详情应保留 requirement 字段"
    );

    let scenes = client
        .lesson_scenes("vibe-creating-lesson1-hello-world")
        .unwrap();
    assert_eq!(scenes.len(), 1);
    assert_eq!(scenes[0].body.as_deref(), Some("正文"));

    let criteria = client
        .lesson_criteria("vibe-creating-lesson1-hello-world")
        .unwrap();
    assert_eq!(criteria.len(), 1);
    assert_eq!(criteria[0].id, "cri-1");
    assert_eq!(criteria[0].title, "完成场景");
}

#[test]
fn test_client_put_lesson_sends_body_and_returns_saved() {
    let (base_url, stored) = start_mock_provider();
    let client = ProviderClient::new(&base_url).with_token(Some("test-token"));

    let body = serde_json::json!({
        "courseId": "vibe-creating",
        "title": "完整制作你的第一部漫画",
        "description": "改过的描述",
        "method": "real-world"
    });
    let saved = client
        .put(Resource::Lesson, "vibe-creating-lesson1-hello-world", &body)
        .expect("更新应成功");

    assert_eq!(
        saved["description"].as_str(),
        Some("改过的描述"),
        "返回值应是服务端保存后的实体"
    );
    let stored_data = stored.lock().unwrap();
    assert_eq!(
        stored_data.as_ref().unwrap()["description"].as_str(),
        Some("改过的描述"),
        "mock server 应收到更新请求体"
    );
}

#[test]
fn test_client_create_lesson_returns_created() {
    let (base_url, stored) = start_mock_provider();
    let client = ProviderClient::new(&base_url).with_token(Some("test-token"));

    let body = serde_json::json!({
        "title": "新课时",
        "content": "vibe-creating/lesson2/index.html"
    });
    let created = client
        .create("/courses/cour-1/lessons", &body)
        .expect("创建应成功");

    assert_eq!(created["id"].as_str(), Some("new-1"));
    assert_eq!(created["title"].as_str(), Some("新课时"));
    assert!(
        stored.lock().unwrap().is_some(),
        "mock server 应收到创建请求体"
    );
}

#[test]
fn test_client_connection_refused() {
    let client = ProviderClient::new("http://127.0.0.1:1");
    let result = client.courses();
    assert!(result.is_err(), "连接被拒绝时应返回错误");
}

#[test]
fn test_client_levels_and_level() {
    let (base_url, _stored) = start_mock_provider();
    let client = ProviderClient::new(&base_url);

    let levels = client.levels().expect("列学年应成功");
    let list = levels.as_array().expect("学年字典应为数组");
    assert_eq!(list.len(), 2);
    assert_eq!(levels[0]["key"].as_str(), Some("大一"));
    assert_eq!(levels[1]["label"].as_str(), Some("研究生一年级"));

    let one = client.get_one(Resource::Level, "研一").expect("取单条应成功");
    assert_eq!(one["id"].as_str(), Some("研一"));
}

#[test]
fn test_client_course_lessons_preserves_teaching_fields() {
    let (base_url, _stored) = start_mock_provider();
    let data = ProviderClient::new(&base_url)
        .course_lessons("cour-1")
        .expect("列课时应成功");
    let list = data.as_array().expect("课时列表应为数组");
    assert_eq!(list.len(), 1);
    assert_eq!(
        data[0]["id"].as_str(),
        Some("vibe-coding-lesson1-hello-world")
    );
    assert_eq!(data[0]["requirement"]["content"].as_str(), Some("需求正文"));
    assert_eq!(data[0]["intent"]["content"].as_str(), Some("意图正文"));
    assert_eq!(data[0]["blueprint"]["scenes"][0].as_str(), Some("场景"));
}

#[test]
fn test_client_get_nonexistent() {
    let (base_url, _stored) = start_mock_provider();
    let result = ProviderClient::new(&base_url).get_one(Resource::Criterion, "no-such-criterion");
    assert!(result.is_err(), "不存在的实体应返回错误");
    assert!(result.unwrap_err().contains("404"), "错误信息应提示 404");
}

#[test]
fn test_client_delete_course() {
    let (base_url, _stored) = start_mock_provider();
    let result = ProviderClient::new(&base_url)
        .with_token(Some("test-token"))
        .delete(Resource::Course, ".git");
    assert!(result.is_ok(), "删除应成功: {:?}", result.err());
}

#[test]
fn test_client_delete_missing_returns_error() {
    let client = ProviderClient::new("http://127.0.0.1:1").with_token(Some("test-token"));
    assert!(
        client.delete(Resource::Course, "x").is_err(),
        "连不上应报错"
    );
}

#[test]
fn test_client_write_requires_token() {
    let client = ProviderClient::new("http://127.0.0.1:1");
    let err = client
        .delete(Resource::Course, "x")
        .expect_err("未带令牌应直接报错");
    assert!(err.contains("需要登录"), "应提示需要登录: {}", err);
}

#[test]
fn test_resource_parse_singular() {
    assert!(matches!(
        Resource::parse("criterion").unwrap(),
        Resource::Criterion
    ));
    assert!(matches!(
        Resource::parse("lesson").unwrap(),
        Resource::Lesson
    ));
    assert!(matches!(
        Resource::parse("level").unwrap(),
        Resource::Level
    ));
    assert_eq!(Resource::Scene.path(), "scenes");
    assert_eq!(Resource::Level.path(), "levels");
    assert_eq!(Resource::Level.entity_path("研一"), "/levels/研一");
    assert!(Resource::parse("courses").is_err(), "资源名只接受单数");
    assert!(
        Resource::parse("program").is_err(),
        "旧模型 program 已不存在"
    );
}

#[test]
fn test_client_course_blueprint_get_and_put() {
    let (base_url, stored) = start_mock_provider();
    let client = ProviderClient::new(&base_url).with_token(Some("test-token"));

    let bp = client.course_blueprint("cour-1").expect("读蓝图应成功");
    assert_eq!(bp["chapters"][0]["name"].as_str(), Some("第一章 为自己"));

    let body = serde_json::json!({
        "chapters": [{ "name": "第一章 为自己", "lessons": ["less-1"] }]
    });
    let saved = client
        .put_course_blueprint("cour-1", &body)
        .expect("写蓝图应成功");
    assert_eq!(saved["chapters"][0]["lessons"][0].as_str(), Some("less-1"));
    assert_eq!(
        stored.lock().unwrap().as_ref().unwrap()["chapters"][0]["name"].as_str(),
        Some("第一章 为自己")
    );
}

#[test]
fn test_client_course_examples() {
    let (base_url, _stored) = start_mock_provider();
    let client = ProviderClient::new(&base_url).with_token(Some("test-token"));

    let list = client.course_examples("cour-1").expect("列例子应成功");
    assert_eq!(list[0]["version"].as_str(), Some("storefront"));

    let one = client
        .course_example("cour-1", "storefront")
        .expect("取例子应成功");
    assert_eq!(one["label"].as_str(), Some("门店中心版"));

    let body = serde_json::json!({
        "label": "门店中心版",
        "workForm": "门店主页、城市地图与后台系统",
        "lessons": { "less-1": { "title": "做出你的地图", "fills": ["地图"] } }
    });
    let saved = client
        .put_course_example("cour-1", "storefront", &body)
        .expect("写例子应成功");
    assert_eq!(
        saved["workForm"].as_str(),
        Some("门店主页、城市地图与后台系统")
    );
}

#[test]
fn test_client_prompt_preview() {
    let (base_url, _stored) = start_mock_provider();
    let preview = ProviderClient::new(&base_url)
        .prompt_preview("cour-1", "storefront", "less-1")
        .expect("取提示词应成功");
    assert_eq!(preview["system"].as_str(), Some("系统提示"));
    assert_eq!(preview["user"].as_str(), Some("用户提示"));
}

#[test]
fn test_client_course_plans_and_create() {
    let (base_url, stored) = start_mock_provider();
    let client = ProviderClient::new(&base_url).with_token(Some("test-token"));

    let all = client.course_plans("cour-1", None, None).unwrap();
    assert_eq!(all.as_array().unwrap().len(), 0, "不带过滤返回空列表");

    let filtered = client
        .course_plans("cour-1", Some("storefront"), Some("all"))
        .unwrap();
    assert_eq!(filtered[0]["id"].as_str(), Some("cour-1:storefront:all"));

    let created = client
        .create_plan("cour-1", "storefront", "all")
        .expect("生成计划应成功");
    assert_eq!(created["example"].as_str(), Some("storefront"));
    assert_eq!(created["scope"].as_str(), Some("all"));
    assert_eq!(created["lessons"].as_array().unwrap().len(), 0);
    let stored_data = stored.lock().unwrap();
    assert_eq!(
        stored_data.as_ref().unwrap()["scope"].as_str(),
        Some("all"),
        "mock server 应收到 example/scope 请求体"
    );
}

#[test]
fn test_client_lesson_field_get_and_update() {
    let (base_url, stored) = start_mock_provider();
    let client = ProviderClient::new(&base_url).with_token(Some("test-token"));
    let id = "vibe-creating-lesson1-hello-world";

    let requirement = client.lesson_field(id, "requirement").unwrap();
    assert_eq!(requirement["content"].as_str(), Some("需求正文"));

    let card = serde_json::json!({ "title": "课时需求", "content": "改过的需求" });
    let saved = client
        .update_lesson_field(id, "requirement", &card)
        .expect("更新字段应成功");
    assert_eq!(saved["requirement"]["content"].as_str(), Some("改过的需求"));

    let stored_data = stored.lock().unwrap();
    let lesson = stored_data.as_ref().unwrap();
    assert_eq!(lesson["title"].as_str(), Some("完整制作你的第一部漫画"));
    assert_eq!(lesson["intent"]["content"].as_str(), Some("意图正文"));
    assert_eq!(lesson["blueprint"]["scenes"][0].as_str(), Some("场景"));
    assert_eq!(
        lesson["requirement"]["content"].as_str(),
        Some("改过的需求")
    );
}
