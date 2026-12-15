use std::io::{BufRead, BufReader, Read, Write};
use std::net::{TcpListener, TcpStream};
use std::sync::{Arc, Mutex};
use std::thread;
use std::time::Duration;

use serde_json::Value;

use qtcloud_course_cli::provider::{ProviderClient, Resource};
use qtcloud_course_cli::types::validate_course_json;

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

    // 构造响应：按当前 API 路由（无 /v1 前缀，资源根路径）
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
    } else if request_line.starts_with("PUT /lessons/") || request_line.starts_with("PUT /scenes/")
    {
        // 更新：把请求体存下并回显（CLI 以服务端返回值为准）
        let trimmed = body_str.trim();
        if let Ok(value) = serde_json::from_str::<Value>(trimmed) {
            *stored.lock().unwrap() = Some(value.clone());
            json_response("200 OK", serde_json::to_string(&value).unwrap())
        } else {
            not_found()
        }
    } else if request_line.starts_with("GET /courses ") {
        json_response(
            "200 OK",
            "[{\"id\":\"cour-1\",\"title\":\"氛围创作\",\"name\":\"vibe-creating\",\"level\":\"通识\",\"description\":\"课程介绍\"}]"
                .to_string(),
        )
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
            "{\"title\":\"完整制作你的第一部漫画\",\"id\":\"vibe-creating-lesson1-hello-world\",\"courseId\":\"cour-1\",\"content\":\"vibe-creating/lesson1-hello-world/index.html\"}".to_string(),
        )
    } else {
        not_found()
    };

    // 写入响应
    let _ = reader.into_inner().write_all(response.as_bytes());
}

// ── Fixture 辅助 ─────────────────────────────────────────────

fn fixture_path(name: &str) -> String {
    format!("{}/tests/fixtures/{}", env!("CARGO_MANIFEST_DIR"), name)
}

fn load_fixture(name: &str) -> Value {
    let path = fixture_path(name);
    let content = std::fs::read_to_string(&path).unwrap_or_else(|e| {
        panic!("无法读取 fixture {}: {}", path, e);
    });
    serde_json::from_str(&content).unwrap()
}

// ── 场景 1：validate 边界情况 ────────────────────────────────

#[test]
fn test_validate_valid_fixture() {
    let json = load_fixture("valid_blueprint.json");
    let result = validate_course_json(&json);
    assert!(result.valid, "合法的蓝图应通过校验: {:?}", result.errors);
}

#[test]
fn test_validate_invalid_fixture() {
    let json = load_fixture("invalid_blueprint.json");
    let result = validate_course_json(&json);
    assert!(!result.valid, "非法的蓝图应校验失败");
    assert!(
        result.errors.iter().any(|e| e.contains("title")),
        "应有关于 title 的错误: {:?}",
        result.errors
    );
}

#[test]
fn test_validate_empty_courses_array() {
    let json = serde_json::json!({
        "title": "空课程项目",
        "description": "还没有课程",
        "courses": []
    });
    let result = validate_course_json(&json);
    assert!(result.valid, "空 courses 数组应合法: {:?}", result.errors);
}

#[test]
fn test_validate_deeply_nested_structure() {
    let json = serde_json::json!({
        "title": "深度学习课程",
        "description": "多层嵌套验证",
        "courses": (0..3).map(|i| serde_json::json!({
            "title": format!("课程 {}", i),
            "description": format!("课程 {} 描述", i),
            "phases": (0..2).map(|j| serde_json::json!({
                "title": format!("阶段 {}-{}", i, j),
                "description": format!("阶段描述"),
                "lessons": (0..2).map(|k| serde_json::json!({
                    "title": format!("第 {} 课", k),
                    "description": format!("课程描述"),
                    "scenes": (0..2).map(|l| serde_json::json!({
                        "title": format!("场景 {}", l),
                        "type": if l == 0 { "lecture" } else { "exercise" },
                        "description": "场景描述",
                    })).collect::<Vec<_>>()
                })).collect::<Vec<_>>()
            })).collect::<Vec<_>>()
        })).collect::<Vec<_>>()
    });
    let result = validate_course_json(&json);
    assert!(result.valid, "深层嵌套应合法: {:?}", result.errors);
}

#[test]
fn test_validate_missing_scenes() {
    let json = serde_json::json!({
        "title": "测试",
        "description": "测试",
        "courses": [{
            "title": "课程",
            "description": "课程",
            "phases": [{
                "title": "阶段",
                "description": "阶段",
                "lessons": [{
                    "title": "课",
                    "description": "课"
                }]
            }]
        }]
    });
    let result = validate_course_json(&json);
    assert!(
        result.valid,
        "缺少 scenes 应合法（场景层可选）: {:?}",
        result.errors
    );
}

// ── 场景 2：读课程服务与更新数据 ──────────────────────────────

#[test]
fn test_client_courses_lists_courses() {
    let (base_url, _stored) = start_mock_provider();
    let data = ProviderClient::new(&base_url)
        .courses()
        .expect("列课程应成功");

    assert_eq!(data.len(), 1);
    assert_eq!(data[0].id, "cour-1");
    assert_eq!(data[0].name, "vibe-creating");
    assert_eq!(data[0].title, "氛围创作");
}

#[test]
fn test_client_lesson_and_scenes() {
    let (base_url, _stored) = start_mock_provider();
    let client = ProviderClient::new(&base_url);

    let lesson = client.lesson("vibe-creating-lesson1-hello-world").unwrap();
    assert_eq!(lesson.title, "完整制作你的第一部漫画");
    assert_eq!(lesson.course_id, "cour-1");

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
    let client = ProviderClient::new(&base_url);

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
fn test_client_connection_refused() {
    let client = ProviderClient::new("http://127.0.0.1:1");
    let result = client.courses();
    assert!(result.is_err(), "连接被拒绝时应返回错误");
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
    let result = ProviderClient::new(&base_url).delete(Resource::Course, ".git");
    assert!(result.is_ok(), "删除应成功: {:?}", result.err());
}

#[test]
fn test_client_delete_missing_returns_error() {
    let client = ProviderClient::new("http://127.0.0.1:1");
    assert!(
        client.delete(Resource::Course, "x").is_err(),
        "连不上应报错"
    );
}

#[test]
fn test_resource_parse_aliases() {
    assert!(matches!(
        Resource::parse("criteria").unwrap(),
        Resource::Criterion
    ));
    assert!(matches!(
        Resource::parse("lesson").unwrap(),
        Resource::Lesson
    ));
    assert_eq!(Resource::Scene.path(), "scenes");
    assert!(
        Resource::parse("program").is_err(),
        "旧模型 program 已不存在"
    );
}

// ── 场景 3：验证 CLI 核心逻辑可处理 fixture ─────────────────

#[test]
fn test_validate_via_cli_entrypoint() {
    let json = load_fixture("valid_blueprint.json");
    let result = validate_course_json(&json);
    assert!(result.valid, "合法 fixture 校验应通过");

    let invalid = load_fixture("invalid_blueprint.json");
    let result2 = validate_course_json(&invalid);
    assert!(!result2.valid, "非法 fixture 校验应失败");
}
