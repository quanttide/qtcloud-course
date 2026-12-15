use std::process::Command;

fn cli_binary() -> Command {
    Command::new(env!("CARGO_BIN_EXE_qtcloud-course"))
}

#[test]
fn test_help_contains_all_commands() {
    let output = cli_binary().arg("--help").output().unwrap();
    let stdout = String::from_utf8_lossy(&output.stdout);
    assert!(stdout.contains("course"), "help 应包含 course");
    assert!(stdout.contains("lesson"), "help 应包含 lesson");
    assert!(stdout.contains("scene"), "help 应包含 scene");
    assert!(stdout.contains("criterion"), "help 应包含 criterion");
    assert!(!stdout.contains(" api "), "顶层命令不应包含 api");
}

#[test]
fn test_course_help_has_subcommands() {
    let output = cli_binary().args(["course", "--help"]).output().unwrap();
    let stdout = String::from_utf8_lossy(&output.stdout);
    for sub in ["list", "get", "create", "update", "delete"] {
        assert!(stdout.contains(sub), "course help 应包含 {}", sub);
    }
    for removed in ["blueprint", "design", "preview"] {
        assert!(
            !stdout.contains(removed),
            "course help 不应包含 {}",
            removed
        );
    }
}

#[test]
fn test_lesson_help_has_subcommands() {
    let output = cli_binary().args(["lesson", "--help"]).output().unwrap();
    let stdout = String::from_utf8_lossy(&output.stdout);
    for sub in ["list", "get", "create", "update", "delete"] {
        assert!(stdout.contains(sub), "lesson help 应包含 {}", sub);
    }
    for removed in ["blueprint", "design", "preview"] {
        assert!(
            !stdout.contains(removed),
            "lesson help 不应包含 {}",
            removed
        );
    }
}

#[test]
fn test_scene_help_has_subcommands() {
    let output = cli_binary().args(["scene", "--help"]).output().unwrap();
    let stdout = String::from_utf8_lossy(&output.stdout);
    for sub in ["list", "get", "create", "update", "delete"] {
        assert!(stdout.contains(sub), "scene help 应包含 {}", sub);
    }
    for removed in ["blueprint", "design", "preview"] {
        assert!(!stdout.contains(removed), "scene help 不应包含 {}", removed);
    }
}

#[test]
fn test_criterion_help_has_subcommands() {
    let output = cli_binary().args(["criterion", "--help"]).output().unwrap();
    let stdout = String::from_utf8_lossy(&output.stdout);
    for sub in ["list", "get", "create", "update", "delete"] {
        assert!(stdout.contains(sub), "criterion help 应包含 {}", sub);
    }
}

#[test]
fn test_lesson_update_requires_file() {
    let output = cli_binary()
        .args(["lesson", "update", "less-1"])
        .output()
        .unwrap();
    assert!(!output.status.success(), "缺 FILE 位置参数应报错");
    let stderr = String::from_utf8_lossy(&output.stderr);
    assert!(
        stderr.contains("<FILE>") || stderr.contains("required"),
        "应提示缺少 FILE 参数: {}",
        stderr
    );
}

#[test]
fn test_course_create_requires_file() {
    let output = cli_binary().args(["course", "create"]).output().unwrap();
    assert!(!output.status.success(), "缺 FILE 位置参数应报错");
    let stderr = String::from_utf8_lossy(&output.stderr);
    assert!(
        stderr.contains("<FILE>") || stderr.contains("required"),
        "应提示缺少 FILE 参数: {}",
        stderr
    );
}

#[test]
fn test_removed_blueprint_commands_rejected() {
    for group in ["course", "lesson", "scene"] {
        for removed in ["blueprint", "design", "preview"] {
            let output = cli_binary().args([group, removed]).output().unwrap();
            assert!(!output.status.success(), "{} {} 应不再存在", group, removed);
        }
    }
}
