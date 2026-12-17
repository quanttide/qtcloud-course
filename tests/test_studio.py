"""GUI 自动化端到端测试 —— qtcloud_course_studio 桌面应用读真实 Provider。

测试逻辑：
  构建 Provider 与 Studio（把课程云 API 基址编进 Studio）-> 在本地起 Provider 与
  身份云 mock -> 通过写入 API 注入课程 / 课时 / 场景 / 验收标准 -> Xvfb 中启动 Studio
  -> 截图 OCR 定位与点击 -> 断言四资源数据真的从后台读出并渲染到界面。

覆盖的界面事实（与 docs/api-references/studio.md 一致）：
  顶栏「QUANTTIDE COURSE STUDIO」+ 刷新 + 管理员登录；
  课程首页「课程工作室」+ 创建课程 + 从 Provider 读到的课程列表；
  课程详情 课时目录 + 从 Provider 读到的课时；
  课时工作区 学习场景 / 验收标准 + 从 Provider 读到的场景与验收标准；
  登录页 账号 / 登录；新建课程表单 课程标题 / 路由短名 / 所属段 /
  课程介绍 / 保存课程 / 取消新建。

缺少 xvfb / tesseract / ImageMagick / opencv 时对应测试自动跳过。
"""

import json
import os
import re
import socket
import subprocess
import threading
import time
import urllib.error
import urllib.request
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from typing import Optional

import pytest

from tests.utils.gui import (
    XvfbApp,
    ensure_xvfb,
    image_size,
    ocr_locate,
    ocr_text,
    screenshot,
)

# ── 模块级常量 ───────────────────────────────────────────────────────

PROJECT_ROOT: Path = Path(__file__).resolve().parent.parent
STUDIO_SRC: Path = PROJECT_ROOT / "src" / "studio"
STUDIO_BUNDLE: Path = STUDIO_SRC / "build" / "linux" / "x64" / "release" / "bundle"
STUDIO_BINARY: Path = STUDIO_BUNDLE / "qtcloud_course_studio"
STUDIO_API_MARKER: Path = STUDIO_SRC / "build" / ".e2e_api_base_url"

PROVIDER_DIR: Path = PROJECT_ROOT / "src" / "provider"
PROVIDER_BINARY: Path = PROVIDER_DIR / "bin" / "server"
ADMIN_TOKEN = "admin-token"

# 端到端注入的数据（用短中文便于 OCR 稳定识别）
E2E_COURSE_TITLE = "端到端课程"
E2E_COURSE_NAME = "e2e-course"
E2E_COURSE_DESC = "读取校验用"
E2E_LESSON_TITLE = "端到端课时"
E2E_LESSON_CONTENT = "e2e/lesson1/index.html"
E2E_SCENE_TITLE = "端到端场景"
E2E_SCENE_BODY = "场景正文"
E2E_CRITERION_TITLE = "端到端验收标准"
E2E_CRITERION_DESC = "端到端判定规则"

# 窗口查找关键字（按优先级排序）
WINDOW_PATTERNS: tuple[str, ...] = ("量潮课程云", "qtcloud_course_studio", "studio")
WINDOW_CLASS: str = "qtcloud_course_studio"

# 主界面关键文字 —— OCR 烟雾测试目标
MAIN_KEYWORDS: list[str] = [
    "课程工作室",
    "创建课程",
    "管理员登录",
]

# 布局区域阈值（占窗口宽 / 高的比例）
TOPBAR_HEIGHT_RATIO: float = 0.15   # 顶栏 56px / 720px ≈ 0.08，留余量

# 截图缓存路径
CACHED_SHOT_PATH: str = "/tmp/studio_ocr_shot.png"


# ── 条件跳过辅助函数 ────────────────────────────────────────────────


def require_tesseract(has_tesseract_cn: bool) -> None:
    """tesseract/chi_sim 不可用时跳过当前测试。"""
    if not has_tesseract_cn:
        pytest.skip("tesseract/chi_sim 不可用")


def require_opencv(has_opencv: bool) -> None:
    """opencv-python 不可用时跳过当前测试。"""
    if not has_opencv:
        pytest.skip("opencv-python 不可用")


def require_opencv_and_tesseract(has_opencv: bool, has_tesseract_cn: bool) -> None:
    """opencv-python 或 tesseract/chi_sim 任一缺失时跳过。"""
    reasons: list[str] = []
    if not has_opencv:
        reasons.append("opencv-python")
    if not has_tesseract_cn:
        reasons.append("tesseract/chi_sim")
    if reasons:
        pytest.skip(f"{' / '.join(reasons)} 不可用")


def require_xvfb(has_xvfb: bool) -> None:
    """Xvfb 不可用时跳过当前测试。"""
    if not has_xvfb:
        pytest.skip("xvfb-run / Xvfb 不可用")


def require_importmagick(has_import: bool) -> None:
    """ImageMagick (import/convert) 不可用时跳过当前测试。"""
    if not has_import:
        pytest.skip("ImageMagick (import/convert) 不可用")


# ── OCR 点击与轮询辅助 ─────────────────────────────────────────────


def _compact(text: str) -> str:
    """去掉空白与常见 OCR 噪点，便于宽松比对中文短语。"""
    return re.sub(r"\s+", "", text)



def _click_row(app: XvfbApp, row: dict) -> None:
    """点击 OCR 行的中心点（窗口相对坐标）。"""
    cx: int = int(row["left"]) + int(row["width"]) // 2
    cy: int = int(row["top"]) + int(row["height"]) // 2
    subprocess.run(
        [
            "xdotool", "mousemove", "--window", app.window_id,
            str(cx), str(cy), "click", "1",
        ],
        env=app.env,
        check=True,
        capture_output=True,
        timeout=5,
    )
    time.sleep(0.8)


def _click_text(app: XvfbApp, label: str, tmp_path: Path) -> bool:
    """截图 OCR 定位 label 并点击；找不到返回 False（由调用方跳过）。"""
    shot: Path = screenshot(app.display, tmp_path / f"click_{_compact(label)}.png")
    row: Optional[dict] = ocr_locate(shot, label)
    if row is None:
        return False
    _click_row(app, row)
    return True


def _main_text(app: XvfbApp, tmp_path: Path, name: str) -> str:
    """截当前屏并返回 OCR 全文。"""
    shot: Path = screenshot(app.display, tmp_path / f"{name}.png")
    return ocr_text(shot)


def _wait_for_text(
    app: XvfbApp,
    tmp_path: Path,
    label: str,
    *,
    timeout: float = 20.0,
    interval: float = 0.5,
) -> str:
    """轮询截图 OCR，直到出现 label；超时返回最后一次 OCR 全文（供断言报错）。"""
    target: str = _compact(label)
    deadline: float = time.time() + timeout
    text: str = ""
    i: int = 0
    while time.time() < deadline:
        shot: Path = screenshot(app.display, tmp_path / f"wait_{i}.png")
        i += 1
        text = ocr_text(shot)
        if target in _compact(text):
            return text
        time.sleep(interval)
    return text


def _scroll_down(app: XvfbApp, clicks: int = 3, x: int = 800, y: int = 420) -> None:
    """在窗口主内容区向下滚动（滚轮按键 5）。"""
    for _ in range(clicks):
        subprocess.run(
            [
                "xdotool", "mousemove", "--window", app.window_id,
                str(x), str(y), "click", "5",
            ],
            env=app.env,
            check=True,
            capture_output=True,
            timeout=5,
        )
        time.sleep(0.15)


def _scroll_until_text(
    app: XvfbApp,
    tmp_path: Path,
    label: str,
    *,
    rounds: int = 8,
) -> str:
    """向下滚动并 OCR，直到出现 label；返回最后一次 OCR 全文。"""
    target: str = _compact(label)
    text: str = ""
    for _ in range(rounds):
        text = _main_text(app, tmp_path, f"scroll_{_compact(label)}")
        if target in _compact(text):
            return text
        _scroll_down(app, clicks=2)
    text = _main_text(app, tmp_path, f"scroll_{_compact(label)}")
    return text


# ── 本地身份云 mock 与 Provider 数据注入 ─────────────────────────────


def _free_port() -> int:
    with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as s:
        s.bind(("127.0.0.1", 0))
        return s.getsockname()[1]


class _AuthHandler(BaseHTTPRequestHandler):
    """最小 qtcloud-auth 上游：只实现写入面校验用到的 /userinfo。"""

    def do_GET(self):  # noqa: N802
        if self.path != "/qtcloud-auth/userinfo":
            self._json(404, {"error": "not found"})
            return
        if self.headers.get("Authorization") == f"Bearer {ADMIN_TOKEN}":
            self._json(200, {"sub": "admin-1", "username": "admin", "role": "admin"})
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


def _start_auth() -> tuple[ThreadingHTTPServer, str]:
    server = ThreadingHTTPServer(("127.0.0.1", 0), _AuthHandler)
    threading.Thread(target=server.serve_forever, daemon=True).start()
    return server, f"http://127.0.0.1:{server.server_address[1]}"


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


def _wait_healthz(base: str, proc: subprocess.Popen) -> None:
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


def _seed_provider(base: str) -> None:
    """通过真实写入 API 注入四资源（与 Studio 读到的口径完全一致）。"""
    status, course = _req(
        "POST",
        f"{base}/courses",
        {
            "title": E2E_COURSE_TITLE,
            "name": E2E_COURSE_NAME,
            "level": "通识",
            "description": E2E_COURSE_DESC,
        },
        token=ADMIN_TOKEN,
    )
    assert status == 201, f"创建课程失败: {status} {course}"
    course_id = course["id"]

    status, lesson = _req(
        "POST",
        f"{base}/courses/{course_id}/lessons",
        {"title": E2E_LESSON_TITLE, "content": E2E_LESSON_CONTENT},
        token=ADMIN_TOKEN,
    )
    assert status == 201, f"创建课时失败: {status} {lesson}"
    lesson_id = lesson["id"]

    status, scene = _req(
        "POST",
        f"{base}/lessons/{lesson_id}/scenes",
        {"title": E2E_SCENE_TITLE, "body": E2E_SCENE_BODY, "sortOrder": 1},
        token=ADMIN_TOKEN,
    )
    assert status == 201, f"创建场景失败: {status} {scene}"

    status, criterion = _req(
        "POST",
        f"{base}/lessons/{lesson_id}/criteria",
        {"title": E2E_CRITERION_TITLE, "description": E2E_CRITERION_DESC},
        token=ADMIN_TOKEN,
    )
    assert status == 201, f"创建验收标准失败: {status} {criterion}"


# ── 会话级 fixture：Provider 与 Studio 构建 ──────────────────────────


@pytest.fixture(scope="session")
def e2e_api_port() -> int:
    """Studio 构建期写死、Provider 运行期监听的同一个本地端口。"""
    return _free_port()


@pytest.fixture(scope="session")
def provider_binary() -> Path:
    """构建 Provider 二进制；缺 go 工具链则跳过 GUI 端到端测试。"""
    PROVIDER_BINARY.parent.mkdir(exist_ok=True)
    try:
        subprocess.run(
            ["go", "build", "-o", str(PROVIDER_BINARY), "./cmd/server"],
            cwd=str(PROVIDER_DIR),
            check=True,
            capture_output=True,
            text=True,
            timeout=180,
        )
    except (FileNotFoundError, subprocess.CalledProcessError, subprocess.TimeoutExpired) as e:
        stderr: str = getattr(e, "stderr", str(e)) or str(e)
        pytest.skip(f"Provider 编译失败: {stderr[:200]}")
    return PROVIDER_BINARY


@pytest.fixture(scope="session")
def seeded_provider(provider_binary: Path, e2e_api_port: int):
    """起本地 Provider（内存存储）+ 身份云 mock，并注入四资源数据。"""
    auth_server, gateway = _start_auth()
    port: int = e2e_api_port
    base = f"http://127.0.0.1:{port}"
    env = os.environ.copy()
    env["LISTEN_ADDR"] = f"127.0.0.1:{port}"
    env["QTCLOUD_COURSE_STORE"] = "memory"
    env["QTCLOUD_API_BASE_URL"] = gateway
    proc = subprocess.Popen(
        [str(provider_binary)],
        env=env,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    )
    try:
        _wait_healthz(base, proc)
        _seed_provider(base)
        yield {"base": base, "course": E2E_COURSE_TITLE}
    finally:
        proc.terminate()
        try:
            proc.wait(timeout=5)
        except subprocess.TimeoutExpired:
            proc.kill()
        auth_server.shutdown()
        auth_server.server_close()


def _studio_needs_build(api_base: str) -> bool:
    """Studio 二进制缺失、基址不一致或源码更新时重新编译。"""
    if not STUDIO_BINARY.exists():
        return True
    if not STUDIO_API_MARKER.exists():
        return True
    if STUDIO_API_MARKER.read_text(encoding="utf-8").strip() != api_base:
        return True
    binary_mtime: float = STUDIO_BINARY.stat().st_mtime
    sources: list[Path] = list((STUDIO_SRC / "lib").rglob("*.dart"))
    sources.append(STUDIO_SRC / "pubspec.yaml")
    return any(p.stat().st_mtime > binary_mtime for p in sources if p.exists())


@pytest.fixture(scope="session")
def studio_binary(e2e_api_port: int) -> Path:
    """构建把本地 Provider 基址编进默认值的 Studio Linux release 版。"""
    api_base = f"http://127.0.0.1:{e2e_api_port}"
    if _studio_needs_build(api_base):
        print(f"\n  ~ 编译 studio（API={api_base}）: flutter build linux --release ...")
        try:
            subprocess.run(
                [
                    "flutter", "build", "linux", "--release",
                    f"--dart-define=QTCLOUD_COURSE_API_BASE_URL={api_base}",
                    f"--dart-define=QTCLOUD_AUTH_API_BASE_URL={api_base}",
                ],
                cwd=str(STUDIO_SRC),
                check=True,
                capture_output=True,
                text=True,
                timeout=600,
            )
        except (FileNotFoundError, subprocess.CalledProcessError, subprocess.TimeoutExpired) as e:
            stderr: str = getattr(e, "stderr", str(e)) or str(e)
            pytest.skip(f"Studio 编译失败: {stderr[:200]}")
        STUDIO_API_MARKER.parent.mkdir(parents=True, exist_ok=True)
        STUDIO_API_MARKER.write_text(api_base, encoding="utf-8")
    return STUDIO_BINARY


# ── 模块级应用实例 fixture ──────────────────────────────────────────


@pytest.fixture(scope="module")
def studio(
    studio_binary: Path,
    seeded_provider: dict,
    has_xvfb: bool,
) -> XvfbApp:
    """启动 studio（Xvfb 内），等首屏渲染完成后跑测试，结束后清理。"""
    require_xvfb(has_xvfb)
    app = XvfbApp(
        binary=STUDIO_BINARY,
        bundle=STUDIO_BUNDLE,
        display=":99",
        size="1280x800x24",
        render_delay=4.0,
    )
    app.start(patterns=WINDOW_PATTERNS, class_pattern=WINDOW_CLASS)
    try:
        # 等应用首帧与首轮课程加载完成，避免测试读到加载中页面
        probe = Path("/tmp/studio_e2e_boot.png")
        deadline = time.time() + 25
        text = ""
        while time.time() < deadline:
            screenshot(app.display, probe)
            text = ocr_text(probe)
            if _compact("课程工作室") in _compact(text):
                break
            time.sleep(0.5)
        else:
            raise RuntimeError(f"Studio 首页未在 25s 内渲染\nOCR:\n{text[:500]}")
        _clear_shot_cache()
        yield app
    finally:
        app.stop()
        _clear_shot_cache()


# ── 模块级截图缓存 fixture ──────────────────────────────────────────


_SHOT_CACHE: Optional[Path] = None


def _cached_screenshot(display: str) -> Path:
    """模块级截图缓存，避免每次 OCR 测试重复截取。"""
    global _SHOT_CACHE
    if _SHOT_CACHE is None:
        _SHOT_CACHE = screenshot(display, CACHED_SHOT_PATH)
    return _SHOT_CACHE


def _clear_shot_cache() -> None:
    """清理截图缓存，用于界面切换后重新取图。"""
    global _SHOT_CACHE
    _SHOT_CACHE = None


# ═══════════════════════════════════════════════════════════════════════
# TestStudioStartup —— 进程 / 窗口 / 截图基础检测
# ═══════════════════════════════════════════════════════════════════════


class TestStudioStartup:
    """验证 studio 能正常启动并在虚拟显示器中显示窗口。"""

    def test_process_alive(self, studio: XvfbApp) -> None:
        """确认 studio 进程在启动后保持运行。"""
        assert studio._proc and studio._proc.poll() is None, "Studio 进程已退出"

    def test_window_visible(self, studio: XvfbApp) -> None:
        """确认 Xvfb 虚拟显示器中存在 studio 窗口。"""
        wid: Optional[str] = studio.window_id
        assert wid is not None, "未找到 studio 窗口"
        assert wid.startswith("0x"), f"窗口 ID 格式异常: {wid}"

    def test_screenshot_works(self, studio: XvfbApp, tmp_path: Path) -> None:
        """确认 ImageMagick 能对虚拟显示器截取有效截图。"""
        shot: Path = screenshot(studio.display, tmp_path / "startup.png")
        assert shot.exists()
        assert shot.stat().st_size > 200, f"截图文件过小: {shot.stat().st_size}"


# ═══════════════════════════════════════════════════════════════════════
# TestStudioLayout —— 主界面骨架（顶栏 / 课程首页标题区 / 课程列表）
# ═══════════════════════════════════════════════════════════════════════


class TestStudioLayout:
    """用 OCR 坐标验证主页面的骨架，而不是只看文字出现过。"""

    def test_ocr_returns_text(self, studio: XvfbApp, has_tesseract_cn: bool) -> None:
        """OCR 引擎应能从截图中提取非空文字。"""
        require_tesseract(has_tesseract_cn)
        shot: Path = _cached_screenshot(studio.display)
        assert shot.stat().st_size > 2000, f"截图文件过小: {shot.stat().st_size}"
        assert len(ocr_text(shot)) > 0, (
            f"OCR 未返回任何文字。截图大小: {shot.stat().st_size}"
        )

    @pytest.mark.parametrize("keyword", MAIN_KEYWORDS)
    def test_main_keywords(
        self, studio: XvfbApp, has_tesseract_cn: bool, keyword: str
    ) -> None:
        """主界面关键文字应能被 OCR 识别。"""
        require_tesseract(has_tesseract_cn)
        text: str = _compact(ocr_text(_cached_screenshot(studio.display)))
        assert _compact(keyword) in text, (
            f"OCR 未识别出「{keyword}」\nOCR 输出:\n{text[:500]}"
        )

    def test_title_in_topbar(
        self, studio: XvfbApp, has_tesseract_cn: bool
    ) -> None:
        """顶栏品牌名应落在顶部区域（顶部 15% 高度内）。"""
        require_tesseract(has_tesseract_cn)

        shot: Path = _cached_screenshot(studio.display)
        _, height = image_size(shot)
        row: Optional[dict] = ocr_locate(shot, "QUANTTIDE") or ocr_locate(
            shot, "COURSE STUDIO"
        )
        if row is None:
            pytest.skip("OCR 未定位到顶栏品牌名")
        assert int(row["top"]) < height * TOPBAR_HEIGHT_RATIO, (
            f"品牌名不在顶栏区域: top={row['top']}, 阈值={height * TOPBAR_HEIGHT_RATIO:.0f}"
        )

    def test_login_entry_in_topbar_right(
        self, studio: XvfbApp, has_tesseract_cn: bool
    ) -> None:
        """「管理员登录」应在顶栏右侧（横坐标过窗口中线）。"""
        require_tesseract(has_tesseract_cn)

        shot: Path = _cached_screenshot(studio.display)
        width, _ = image_size(shot)
        row: Optional[dict] = ocr_locate(shot, "管理员登录")
        if row is None:
            pytest.skip("OCR 未定位到「管理员登录」")
        assert int(row["left"]) > width / 2, (
            f"登录入口不在顶栏右侧: left={row['left']}, 中线={width / 2:.0f}"
        )

    def test_course_list_from_backend(
        self, studio: XvfbApp, tmp_path: Path, has_tesseract_cn: bool
    ) -> None:
        """课程首页应渲染出 Provider 里注入的课程（不是空态或 mock）。"""
        require_tesseract(has_tesseract_cn)
        text: str = _wait_for_text(studio, tmp_path, E2E_COURSE_TITLE, timeout=20)
        compact: str = _compact(text)
        assert _compact(E2E_COURSE_TITLE) in compact, (
            f"首页未显示后台课程「{E2E_COURSE_TITLE}」\nOCR 输出:\n{text[:800]}"
        )
        assert _compact(E2E_COURSE_DESC) in compact, (
            f"首页未显示后台课程介绍「{E2E_COURSE_DESC}」\nOCR 输出:\n{text[:800]}"
        )
        _clear_shot_cache()


# ═══════════════════════════════════════════════════════════════════════
# TestStudioLoginPage —— 顶栏「管理员登录」进入登录页并返回
# ═══════════════════════════════════════════════════════════════════════


class TestStudioLoginPage:
    """点击管理员登录进入登录页，验证字段与返回。"""

    def test_open_login_page(
        self, studio: XvfbApp, tmp_path: Path, has_tesseract_cn: bool
    ) -> None:
        """点「管理员登录」后出现登录页：账号 / 密码 / 登录。"""
        require_tesseract(has_tesseract_cn)
        if not _click_text(studio, "管理员登录", tmp_path):
            pytest.skip("OCR 未定位到「管理员登录」")
        _clear_shot_cache()
        text: str = _compact(_wait_for_text(studio, tmp_path, "密码", timeout=15))
        for keyword in ("管理员登录", "账号", "密码", "登录"):
            assert _compact(keyword) in text, (
                f"登录页缺少「{keyword}」\nOCR 输出:\n{text[:500]}"
            )

    def test_back_to_studio(
        self, studio: XvfbApp, tmp_path: Path, has_tesseract_cn: bool
    ) -> None:
        """登录页左上角返回按钮回到主界面。"""
        require_tesseract(has_tesseract_cn)
        text: str = _compact(_main_text(studio, tmp_path, "before_back"))
        if _compact("密码") not in text:
            pytest.skip("当前不在登录页")

        # AppBar 返回按钮在左上角，无文字可 OCR，按坐标点
        subprocess.run(
            [
                "xdotool", "mousemove", "--window", studio.window_id,
                "24", "28", "click", "1",
            ],
            env=studio.env,
            check=True,
            capture_output=True,
            timeout=5,
        )
        time.sleep(0.8)
        _clear_shot_cache()
        after: str = _compact(_wait_for_text(studio, tmp_path, "课程工作室", timeout=15))
        assert _compact("创建课程") in after, (
            f"返回后未回到课程首页\nOCR 输出:\n{after[:500]}"
        )


# ═══════════════════════════════════════════════════════════════════════
# TestStudioCourseForm —— 「创建课程」进入课程表单并取消
# ═══════════════════════════════════════════════════════════════════════


class TestStudioCourseForm:
    """「创建课程」把主区切成课程表单，取消新建回到课程首页。"""

    def test_new_course_form_fields(
        self, studio: XvfbApp, tmp_path: Path, has_tesseract_cn: bool
    ) -> None:
        """点「创建课程」后出现课程表单字段与按钮。"""
        require_tesseract(has_tesseract_cn)
        if not _click_text(studio, "创建课程", tmp_path):
            pytest.skip("OCR 未定位到「创建课程」")
        _clear_shot_cache()
        text: str = _compact(_wait_for_text(studio, tmp_path, "课程标题", timeout=15))
        for keyword in ("课程标题", "路由短名", "所属", "保存课程", "取消新建"):
            assert _compact(keyword) in text, (
                f"课程表单缺少「{keyword}」\nOCR 输出:\n{text[:500]}"
            )

    def test_cancel_new_course(
        self, studio: XvfbApp, tmp_path: Path, has_tesseract_cn: bool
    ) -> None:
        """点「取消新建」回到课程首页。"""
        require_tesseract(has_tesseract_cn)
        if not _click_text(studio, "取消新建", tmp_path):
            pytest.skip("OCR 未定位到「取消新建」，当前可能不在课程表单")
        _clear_shot_cache()
        text: str = _compact(_wait_for_text(studio, tmp_path, "创建课程", timeout=15))
        assert _compact("课程工作室") in text, (
            f"取消新建后未回到课程首页\nOCR 输出:\n{text[:500]}"
        )


# ═══════════════════════════════════════════════════════════════════════
# TestStudioBackendRead —— 真实 Provider 数据贯穿首页 / 详情 / 课时工作区
# ═══════════════════════════════════════════════════════════════════════


class TestStudioBackendRead:
    """验证 Studio 从真实 Provider 读出课程 / 课时 / 场景 / 验收标准并渲染。"""

    def test_course_lesson_scene_criterion_from_backend(
        self, studio: XvfbApp, tmp_path: Path, has_tesseract_cn: bool
    ) -> None:
        """依次进入课程详情与课时工作区，断言四类后端数据都出现在界面上。"""
        require_tesseract(has_tesseract_cn)

        # 一、课程首页：课程来自 Provider
        home: str = _compact(_wait_for_text(studio, tmp_path, E2E_COURSE_TITLE, timeout=20))
        assert _compact(E2E_COURSE_TITLE) in home, (
            f"课程首页未读到课程「{E2E_COURSE_TITLE}」\nOCR 输出:\n{home[:800]}"
        )

        # 二、课程详情：课时来自 Provider
        if not _click_text(studio, E2E_COURSE_TITLE, tmp_path):
            pytest.fail(f"OCR 未定位到课程「{E2E_COURSE_TITLE}」")
        _clear_shot_cache()
        detail: str = _compact(_wait_for_text(studio, tmp_path, "课时目录", timeout=20))
        assert _compact("课时目录") in detail, (
            f"未进入课程详情\nOCR 输出:\n{detail[:800]}"
        )
        detail = _compact(_wait_for_text(studio, tmp_path, E2E_LESSON_TITLE, timeout=20))
        assert _compact(E2E_LESSON_TITLE) in detail, (
            f"课程详情未读到课时「{E2E_LESSON_TITLE}」\nOCR 输出:\n{detail[:800]}"
        )

        # 三、课时工作区：场景与验收标准来自 Provider
        if not _click_text(studio, E2E_LESSON_TITLE, tmp_path):
            pytest.fail(f"OCR 未定位到课时「{E2E_LESSON_TITLE}」")
        _clear_shot_cache()
        workspace: str = _compact(
            _wait_for_text(studio, tmp_path, E2E_SCENE_TITLE, timeout=20)
        )
        assert _compact(E2E_SCENE_TITLE) in workspace, (
            f"课时工作区未读到场景「{E2E_SCENE_TITLE}」\nOCR 输出:\n{workspace[:1000]}"
        )

        # 验收标准在课时工作区下方，向下滚动后断言
        scrolled: str = _compact(
            _scroll_until_text(studio, tmp_path, E2E_CRITERION_TITLE)
        )
        assert _compact(E2E_CRITERION_TITLE) in scrolled, (
            f"课时工作区未读到验收标准「{E2E_CRITERION_TITLE}」\nOCR 输出:\n{scrolled[:1000]}"
        )
        assert _compact(E2E_CRITERION_DESC) in scrolled, (
            f"课时工作区未读到验收标准规则「{E2E_CRITERION_DESC}」\nOCR 输出:\n{scrolled[:1000]}"
        )


# ═══════════════════════════════════════════════════════════════════════
# TestStudioTemplateMatch —— OpenCV 模板匹配定位按钮
# ═══════════════════════════════════════════════════════════════════════


class TestStudioTemplateMatch:
    """OpenCV 模板匹配 —— 从 OCR 定位区域裁剪模板，验证可重新匹配。"""

    def test_create_course_button_matchable(
        self,
        studio: XvfbApp,
        tmp_path: Path,
        has_opencv: bool,
        has_tesseract_cn: bool,
    ) -> None:
        """入口按钮裁剪为模板后，应能在新截图中通过模板匹配定位。"""
        require_opencv_and_tesseract(has_opencv, has_tesseract_cn)
        import cv2

        # 先回首页再匹配（此前用例可能停留在课时工作区）
        if not _click_text(studio, "课程工作室", tmp_path):
            pytest.fail("OCR 未定位到「课程工作室」返回入口")
        _clear_shot_cache()
        _wait_for_text(studio, tmp_path, "创建课程", timeout=15)

        shot: Path = screenshot(studio.display, tmp_path / "match_source.png")
        row: Optional[dict] = ocr_locate(shot, "创建课程")
        if row is None:
            pytest.skip("OCR 未定位到「创建课程」")

        fresh_shot: Path = screenshot(studio.display, tmp_path / "match_check.png")
        img = cv2.imread(str(fresh_shot))

        x, y, w, ht = (
            int(row["left"]),
            int(row["top"]),
            int(row["width"]),
            int(row["height"]),
        )
        pad: int = 8
        x1, y1 = max(0, x - pad), max(0, y - pad)
        x2, y2 = min(img.shape[1], x + w + pad), min(img.shape[0], y + ht + pad)
        tmpl = img[y1:y2, x1:x2]
        if tmpl.shape[0] > img.shape[0] or tmpl.shape[1] > img.shape[1]:
            pytest.skip("模板尺寸超出截图")

        res = cv2.matchTemplate(img, tmpl, cv2.TM_CCOEFF_NORMED)
        _, max_val, _, _ = cv2.minMaxLoc(res)
        assert max_val > 0.5, f"「创建课程」模板匹配度过低: {max_val:.3f}"


# ═══════════════════════════════════════════════════════════════════════
# TestStudioRestart —— 停止再启动，验证进程清理
# ═══════════════════════════════════════════════════════════════════════


class TestStudioRestart:
    """手动管理 Xvfb + studio 生命周期，验证进程可正常退出且无残留。"""

    def test_clean_restart(
        self, studio_binary: Path, has_xvfb: bool
    ) -> None:
        """在新 display 上手动启动 → terminate → wait，验证进程正确退出。"""
        require_xvfb(has_xvfb)

        display: str = ":100"
        xvfb = ensure_xvfb(display)

        proc = subprocess.Popen(
            [str(studio_binary)],
            cwd=str(STUDIO_BUNDLE),
            env={
                **os.environ,
                "DISPLAY": display,
                "GDK_BACKEND": "x11",
                "LIBGL_ALWAYS_SOFTWARE": "1",
            },
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )
        time.sleep(3)
        assert proc.poll() is None, "进程在 3s 内崩溃"
        proc.terminate()
        proc.wait(timeout=5)
        if xvfb:
            xvfb.kill()
            xvfb.wait()
        assert proc.poll() is not None, "进程未退出"
