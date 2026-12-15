"""Provider HTTP API 端到端测试 — 真实 Provider 二进制 + 身份云 mock。

覆盖健康检查、读写鉴权边界、四资源 CRUD 与已移除路由的 404。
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
SERVER_DIR = PROJECT_ROOT / "src/provider"
BINARY_DIR = SERVER_DIR / "bin"
BINARY_PATH = BINARY_DIR / "server"

ADMIN_TOKEN = "admin-token"
USER_TOKEN = "user-token"


def _free_port() -> int:
    with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as s:
        s.bind(("127.0.0.1", 0))
        return s.getsockname()[1]


class _AuthHandler(BaseHTTPRequestHandler):
    def do_GET(self):  # noqa: N802
        if self.path != "/qtcloud-auth/userinfo":
            self._json(404, {"error": "not found"})
            return
        auth = self.headers.get("Authorization")
        if auth == f"Bearer {ADMIN_TOKEN}":
            self._json(200, {"sub": "admin-1", "username": "admin", "role": "admin"})
        elif auth == f"Bearer {USER_TOKEN}":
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


@pytest.fixture(scope="session")
def build() -> Path:
    BINARY_DIR.mkdir(exist_ok=True)
    subprocess.run(
        ["go", "build", "-o", str(BINARY_PATH), "./cmd/server"],
        cwd=str(SERVER_DIR),
        check=True,
        capture_output=True,
        text=True,
    )
    return BINARY_PATH


def _start_auth() -> tuple[ThreadingHTTPServer, str]:
    server = ThreadingHTTPServer(("127.0.0.1", 0), _AuthHandler)
    threading.Thread(target=server.serve_forever, daemon=True).start()
    return server, f"http://127.0.0.1:{server.server_address[1]}"


def _stop_server(proc: subprocess.Popen):
    proc.terminate()
    try:
        proc.wait(timeout=5)
    except subprocess.TimeoutExpired:
        proc.kill()


@pytest.fixture
def server(build):
    auth_server, gateway = _start_auth()
    port = _free_port()
    base = f"http://127.0.0.1:{port}"
    env = os.environ.copy()
    env["LISTEN_ADDR"] = f"127.0.0.1:{port}"
    env["QTCLOUD_COURSE_STORE"] = "memory"
    env["QTCLOUD_API_BASE_URL"] = gateway
    proc = subprocess.Popen(
        [str(build)],
        env=env,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    )
    deadline = time.time() + 15
    while time.time() < deadline:
        if proc.poll() is not None:
            auth_server.shutdown()
            raise RuntimeError(f"Provider exited with {proc.returncode}")
        try:
            resp = urllib.request.urlopen(f"{base}/healthz", timeout=1)
            if resp.status == 200:
                break
        except (urllib.error.URLError, ConnectionError, OSError):
            time.sleep(0.2)
    else:
        proc.kill()
        auth_server.shutdown()
        raise RuntimeError(f"Provider did not start within 15s on {base}")

    try:
        yield base
    finally:
        _stop_server(proc)
        auth_server.shutdown()
        auth_server.server_close()


def _req(method: str, url: str, body: dict | None = None, token: str | None = None):
    data = json.dumps(body).encode() if body is not None else None
    req = urllib.request.Request(url, data=data, method=method)
    if data is not None:
        req.add_header("Content-Type", "application/json")
    if token is not None:
        req.add_header("Authorization", f"Bearer {token}")
    try:
        resp = urllib.request.urlopen(req, timeout=5)
        raw = resp.read()
        return resp.status, json.loads(raw) if raw else None
    except urllib.error.HTTPError as e:
        raw = e.read()
        try:
            payload = json.loads(raw) if raw else None
        except json.JSONDecodeError:
            payload = raw.decode(errors="replace")
        return e.code, payload


def test_healthz(server):
    status, body = _req("GET", f"{server}/healthz")
    assert status == 200
    assert body == {"status": "ok"}


def test_read_public_write_requires_admin(server):
    assert _req("GET", f"{server}/courses") == (200, [])

    payload = {"title": "课程", "name": "auth-check", "level": "通识", "description": "说明"}
    status, _ = _req("POST", f"{server}/courses", payload)
    assert status == 401

    status, _ = _req("POST", f"{server}/courses", payload, token=USER_TOKEN)
    assert status == 403


def test_course_crud(server):
    created_status, created = _req(
        "POST",
        f"{server}/courses",
        {"title": "端到端课程", "name": "provider-course", "level": "通识", "description": "原介绍"},
        token=ADMIN_TOKEN,
    )
    assert created_status == 201
    course_id = created["id"]

    status, listed = _req("GET", f"{server}/courses")
    assert status == 200
    assert any(item["id"] == course_id for item in listed)

    status, got = _req("GET", f"{server}/courses/{course_id}")
    assert status == 200
    assert got["name"] == "provider-course"

    status, updated = _req(
        "PUT",
        f"{server}/courses/{course_id}",
        {"title": "端到端课程（改）", "name": "provider-course", "level": "学科", "description": "新介绍"},
        token=ADMIN_TOKEN,
    )
    assert status == 200
    assert updated["title"] == "端到端课程（改）"
    assert updated["level"] == "学科"

    status, _ = _req("DELETE", f"{server}/courses/{course_id}", token=ADMIN_TOKEN)
    assert status == 204
    status, _ = _req("GET", f"{server}/courses/{course_id}")
    assert status == 404


def test_nested_resources_chain(server):
    _, course = _req(
        "POST",
        f"{server}/courses",
        {"title": "嵌套课程", "name": "provider-nested", "level": "领域", "description": "说明"},
        token=ADMIN_TOKEN,
    )
    course_id = course["id"]

    status, lesson = _req(
        "POST",
        f"{server}/courses/{course_id}/lessons",
        {"title": "第一课", "content": "provider-nested/lesson1/index.html"},
        token=ADMIN_TOKEN,
    )
    assert status == 201
    lesson_id = lesson["id"]

    status, lessons = _req("GET", f"{server}/courses/{course_id}/lessons")
    assert status == 200
    assert [item["id"] for item in lessons] == [lesson_id]

    status, scene = _req(
        "POST",
        f"{server}/lessons/{lesson_id}/scenes",
        {"title": "场景一", "body": "正文", "sortOrder": 1},
        token=ADMIN_TOKEN,
    )
    assert status == 201
    scene_id = scene["id"]
    assert scene["slug"]

    status, scenes = _req("GET", f"{server}/lessons/{lesson_id}/scenes")
    assert status == 200
    assert [item["id"] for item in scenes] == [scene_id]

    status, criterion = _req(
        "POST",
        f"{server}/lessons/{lesson_id}/criteria",
        {"title": "验收一", "description": "规则"},
        token=ADMIN_TOKEN,
    )
    assert status == 201
    criterion_id = criterion["id"]

    status, criteria = _req("GET", f"{server}/lessons/{lesson_id}/criteria")
    assert status == 200
    assert [item["id"] for item in criteria] == [criterion_id]


@pytest.mark.parametrize("path", [
    "/programs",
    "/phases",
    "/classes",
    "/video/intro.mp4",
])
def test_removed_routes_return_404(server, path):
    status, _ = _req("GET", f"{server}{path}")
    assert status == 404, f"GET {path} expected 404, got {status}"
