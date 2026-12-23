"""CLI 端到端测试 — 用真实二进制对真实 Provider 跑通读写闭环。

测试策略：构建 CLI 与 Provider → 起一个本地身份云 mock → 写共享凭据文件 →
通过 CLI 子命令驱动 Provider，断言 stdout / stderr / 退出码与落库结果。
"""

import json
import os
import socket
import subprocess
import threading
import time
import urllib.error
import urllib.request
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

import pytest

PROJECT_ROOT = Path(__file__).resolve().parent.parent
CLI_DIR = PROJECT_ROOT / "src" / "cli"
CLI_BINARY = CLI_DIR / "target" / "debug" / "qtcloud-course"
SERVER_DIR = PROJECT_ROOT / "src" / "provider"
SERVER_BINARY = SERVER_DIR / "bin" / "server"

ADMIN_TOKEN = "admin-token"


def _free_port() -> int:
    with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as s:
        s.bind(("127.0.0.1", 0))
        return s.getsockname()[1]


# ── 本地身份云 mock ──────────────────────────────────────────────────


class _AuthHandler(BaseHTTPRequestHandler):
    """最小 qtcloud-auth 上游：只实现写入面校验用到的 /userinfo。"""

    def do_GET(self):  # noqa: N802
        if self.path != "/qtcloud-auth/userinfo":
            self._json(404, {"error": "not found"})
            return
        if self.headers.get("Authorization") == f"Bearer {ADMIN_TOKEN}":
            self._json(200, {"sub": "admin-1", "username": "admin", "role": "admin"})
        elif self.headers.get("Authorization") == "Bearer user-token":
            self._json(200, {"sub": "user-1", "username": "user"})
        else:
            self._json(401, {"error": "unauthorized"})

    def _json(self, status: int, payload: dict):
        body = json.dumps(payload).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, *_args):
        pass


def _start_auth_server():
    server = ThreadingHTTPServer(("127.0.0.1", 0), _AuthHandler)
    thread = threading.Thread(target=server.serve_forever, daemon=True)
    thread.start()
    port = server.server_address[1]
    return server, f"http://127.0.0.1:{port}"


def _stop_auth_server(server: ThreadingHTTPServer):
    server.shutdown()
    server.server_close()


# ── 构建与启动 ───────────────────────────────────────────────────────


@pytest.fixture(scope="session")
def cli_binary() -> Path:
    subprocess.run(
        ["cargo", "build", "--manifest-path", str(CLI_DIR / "Cargo.toml")],
        cwd=str(PROJECT_ROOT),
        check=True,
        capture_output=True,
        text=True,
    )
    assert CLI_BINARY.exists(), f"CLI binary not found at {CLI_BINARY}"
    return CLI_BINARY


@pytest.fixture(scope="session")
def server_binary() -> Path:
    SERVER_BINARY.parent.mkdir(exist_ok=True)
    subprocess.run(
        ["go", "build", "-o", str(SERVER_BINARY), "./cmd/server"],
        cwd=str(SERVER_DIR),
        check=True,
        capture_output=True,
        text=True,
    )
    return SERVER_BINARY


def _wait_healthz(base: str, proc: subprocess.Popen):
    deadline = time.time() + 15
    while time.time() < deadline:
        if proc.poll() is not None:
            raise RuntimeError(f"Provider exited early with code {proc.returncode}")
        try:
            resp = urllib.request.urlopen(f"{base}/healthz", timeout=1)
            if resp.status == 200:
                return
        except (urllib.error.URLError, ConnectionError, OSError):
            time.sleep(0.2)
    proc.kill()
    raise RuntimeError(f"Provider did not start within 15s on {base}")


class Stack:
    def __init__(self, base: str, auth_issuer: str, credentials: Path, env: dict[str, str], tmp_path: Path):
        self.base = base
        self.auth_issuer = auth_issuer
        self.credentials = credentials
        self.env = env
        self.tmp_path = tmp_path

    def write_json(self, name: str, payload: dict) -> Path:
        path = self.tmp_path / name
        path.write_text(json.dumps(payload, ensure_ascii=False), encoding="utf-8")
        return path

    def run(self, *args: str, expected_code: int = 0, env: dict[str, str] | None = None) -> subprocess.CompletedProcess:
        result = subprocess.run(
            [str(CLI_BINARY), *args],
            env=env if env is not None else self.env,
            capture_output=True,
            text=True,
            timeout=30,
        )
        if result.returncode != expected_code:
            pytest.fail(
                f"CLI exited with {result.returncode}, expected {expected_code}\n"
                f"args: {args}\nstdout: {result.stdout}\nstderr: {result.stderr}"
            )
        return result

    def json(self, *args: str):
        return json.loads(self.run(*args).stdout)


@pytest.fixture
def stack(server_binary, tmp_path):
    auth_server, gateway = _start_auth_server()
    auth_issuer = f"{gateway}/qtcloud-auth"
    credentials = tmp_path / "credentials.json"
    credentials.write_text(
        json.dumps({auth_issuer: {"token": ADMIN_TOKEN}}),
        encoding="utf-8",
    )

    port = _free_port()
    base = f"http://127.0.0.1:{port}"
    proc_env = os.environ.copy()
    proc_env["LISTEN_ADDR"] = f"127.0.0.1:{port}"
    proc_env["QTCLOUD_COURSE_STORE"] = "memory"
    # Provider 从网关基址派生身份云基址：<gateway>/qtcloud-auth
    proc_env["QTCLOUD_API_BASE_URL"] = gateway
    proc = subprocess.Popen(
        [str(server_binary)],
        env=proc_env,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    )

    try:
        _wait_healthz(base, proc)
        env = os.environ.copy()
        env["QTCLOUD_API_BASE_URL"] = base
        env["QTCLOUD_COURSE_AUTH_URL"] = auth_issuer
        env["QTCLOUD_CREDENTIALS"] = str(credentials)
        yield Stack(base, auth_issuer, credentials, env, tmp_path)
    finally:
        proc.terminate()
        try:
            proc.wait(timeout=5)
        except subprocess.TimeoutExpired:
            proc.kill()
        _stop_auth_server(auth_server)


# ── 命令面 ───────────────────────────────────────────────────────────


def test_help_lists_resource_groups(cli_binary):
    def run(*args: str) -> str:
        result = subprocess.run([str(cli_binary), *args], capture_output=True, text=True, timeout=30)
        assert result.returncode == 0, result.stderr
        return result.stdout

    top = run("--help")
    for group in ["course", "lesson", "scene", "criterion", "level"]:
        assert group in top
    assert " api " not in top

    for group in ["course", "lesson", "scene", "criterion", "level"]:
        out = run(group, "--help")
        for sub in ["list", "get", "create", "update", "delete"]:
            assert sub in out, f"{group} help 缺 {sub}"
        # blueprint 已是正式子命令（course / lesson 都有）；design / preview 不再存在
        for removed in ["design", "preview"]:
            assert removed not in out, f"{group} help 不应含 {removed}"


# ── 鉴权边界 ─────────────────────────────────────────────────────────


def test_read_is_public_without_credentials(stack, cli_binary):
    env = stack.env.copy()
    env["QTCLOUD_CREDENTIALS"] = str(stack.tmp_path / "missing-credentials.json")
    result = subprocess.run(
        [str(cli_binary), "course", "list"],
        env=env,
        capture_output=True,
        text=True,
        timeout=30,
    )
    assert result.returncode == 0, result.stderr
    assert json.loads(result.stdout) == []


def test_write_fails_before_request_without_token(stack, cli_binary):
    env = stack.env.copy()
    missing = stack.tmp_path / "missing-credentials.json"
    env["QTCLOUD_CREDENTIALS"] = str(missing)
    course = stack.write_json(
        "course.json",
        {"title": "无令牌课程", "name": "no-token", "level": "大一", "description": "不应创建"},
    )
    result = subprocess.run(
        [str(cli_binary), "course", "create", str(course)],
        env=env,
        capture_output=True,
        text=True,
        timeout=30,
    )
    assert result.returncode == 1
    assert "取令牌失败" in result.stderr
    assert str(missing) in result.stderr
    # 没发送请求：数据没变
    assert stack.json("course", "list") == []


# ── 完整 CRUD 闭环 ───────────────────────────────────────────────────


def test_course_crud_roundtrip(stack: Stack):
    course_file = stack.write_json(
        "course.json",
        {"title": "端到端课程", "name": "e2e-course", "level": "大一", "description": "原介绍"},
    )

    created = stack.json("course", "create", str(course_file))
    course_id = created["id"]
    assert created["title"] == "端到端课程"
    assert created["name"] == "e2e-course"
    assert created["level"] == "大一"

    listed = stack.json("course", "list")
    assert any(item["id"] == course_id for item in listed)

    got = stack.json("course", "get", course_id)
    assert got["id"] == course_id

    updated = stack.json(
        "course",
        "update",
        course_id,
        str(
            stack.write_json(
                "course-updated.json",
                {"title": "端到端课程（改）", "name": "e2e-course", "level": "大二", "description": "新介绍"},
            )
        ),
    )
    assert updated["title"] == "端到端课程（改）"
    assert updated["level"] == "大二"

    result = stack.run("course", "delete", course_id)
    assert "已删除" in result.stdout

    missing = stack.run("course", "get", course_id, expected_code=1)
    assert "404" in missing.stderr


def test_level_crud_roundtrip(stack: Stack):
    created = stack.json(
        "level",
        "create",
        str(stack.write_json(
            "level.json",
            {"key": "研三", "label": "研究生三年级", "sortOrder": 7},
        )),
    )
    assert created["id"] == "研三"
    assert created["key"] == "研三"
    assert created["label"] == "研究生三年级"
    assert created["enabled"] is True

    listed = stack.json("level", "list")
    keys = [item["key"] for item in listed]
    assert "研三" in keys
    assert keys.index("大二") < keys.index("研三")

    got = stack.json("level", "get", "研三")
    assert got["sortOrder"] == 7

    updated = stack.json(
        "level",
        "update",
        "研三",
        str(stack.write_json(
            "level-updated.json",
            {"label": "研究生三年级（改）", "sortOrder": 8},
        )),
    )
    assert updated["label"] == "研究生三年级（改）"
    assert updated["sortOrder"] == 8

    result = stack.run("level", "delete", "研三")
    assert "已删除" in result.stdout

    missing = stack.run("level", "get", "研三", expected_code=1)
    assert "404" in missing.stderr


def test_nested_resources_crud_roundtrip(stack: Stack):
    course_id = stack.json(
        "course",
        "create",
        str(stack.write_json(
            "course.json",
            {"title": "嵌套课程", "name": "nested-course", "level": "大三", "description": "课程"},
        )),
    )["id"]

    lesson = stack.json(
        "lesson",
        "create",
        course_id,
        str(stack.write_json(
            "lesson.json",
            {"title": "第一课", "content": "nested-course/lesson1/index.html"},
        )),
    )
    lesson_id = lesson["id"]
    assert lesson["courseId"] == course_id
    assert lesson["title"] == "第一课"

    lessons = stack.json("lesson", "list", course_id)
    assert [item["id"] for item in lessons] == [lesson_id]
    assert stack.json("lesson", "get", lesson_id)["title"] == "第一课"

    updated_lesson = stack.json(
        "lesson",
        "update",
        lesson_id,
        str(stack.write_json(
            "lesson-updated.json",
            {"title": "第一课（改）", "content": "nested-course/lesson1/index.html"},
        )),
    )
    assert updated_lesson["title"] == "第一课（改）"

    scene = stack.json(
        "scene",
        "create",
        lesson_id,
        str(stack.write_json(
            "scene.json",
            {"title": "场景一", "body": "场景正文", "sortOrder": 1},
        )),
    )
    scene_id = scene["id"]
    assert scene["lessonId"] == lesson_id
    assert scene["slug"]

    scenes = stack.json("scene", "list", lesson_id)
    assert [item["id"] for item in scenes] == [scene_id]
    assert stack.json("scene", "get", scene_id)["title"] == "场景一"

    updated_scene = stack.json(
        "scene",
        "update",
        scene_id,
        str(stack.write_json(
            "scene-updated.json",
            {"title": "场景一（改）", "body": "改过的正文", "sortOrder": 2},
        )),
    )
    assert updated_scene["title"] == "场景一（改）"
    assert updated_scene["sortOrder"] == 2

    criterion = stack.json(
        "criterion",
        "create",
        lesson_id,
        str(stack.write_json(
            "criterion.json",
            {"title": "验收一", "description": "判定规则"},
        )),
    )
    criterion_id = criterion["id"]
    assert criterion["lessonId"] == lesson_id

    criteria = stack.json("criterion", "list", lesson_id)
    assert [item["id"] for item in criteria] == [criterion_id]
    assert stack.json("criterion", "get", criterion_id)["title"] == "验收一"

    updated_criterion = stack.json(
        "criterion",
        "update",
        criterion_id,
        str(stack.write_json(
            "criterion-updated.json",
            {"title": "验收一（改）", "description": "改过的规则"},
        )),
    )
    assert updated_criterion["title"] == "验收一（改）"

    for command in [
        ("criterion", "delete", criterion_id),
        ("scene", "delete", scene_id),
        ("lesson", "delete", lesson_id),
        ("course", "delete", course_id),
    ]:
        assert "已删除" in stack.run(*command).stdout

    for command in [
        ("criterion", "get", criterion_id),
        ("scene", "get", scene_id),
        ("lesson", "get", lesson_id),
        ("course", "get", course_id),
    ]:
        result = stack.run(*command, expected_code=1)
        assert "404" in result.stderr
