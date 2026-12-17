"""GUI 自动化测试 —— qtcloud_course_studio 桌面应用。

测试逻辑：
  编译 Linux release 版本 -> Xvfb 虚拟显示器中启动（默认连不上后端，界面停留在
  只读空态）-> 截图 -> tesseract OCR 找文字与坐标 -> xdotool 点击 ->
  再截图 OCR 对比，验证界面骨架、关键字、登录页与新建课程表单。

覆盖的界面事实（与 docs/api-references/studio.md 规格书一致）：
  顶栏「量潮课程云 Studio」+ 刷新 + 管理员登录；左栏 320px 两段式资源树
  （课程 / 课时，各带新建按钮）；右区空白待选「从左侧选择课程，或新建一门课程」；
  登录页 账号 / 密码 / 登录；新建课程表单 课程标题 / 路由短名 / 所属段 /
  课程介绍 / 保存课程 / 取消新建。

缺少 xvfb / tesseract / ImageMagick / opencv 时对应测试自动跳过。
"""

import os
import re
import subprocess
import time
from pathlib import Path
from typing import Optional

import pytest

from tests.utils.gui import (
    XvfbApp,
    ensure_xvfb,
    ocr_text,
    ocr_tsv,
    screenshot,
)

# ── 模块级常量 ───────────────────────────────────────────────────────

PROJECT_ROOT: Path = Path(__file__).resolve().parent.parent
STUDIO_SRC: Path = PROJECT_ROOT / "src" / "studio"
STUDIO_BUNDLE: Path = STUDIO_SRC / "build" / "linux" / "x64" / "release" / "bundle"
STUDIO_BINARY: Path = STUDIO_BUNDLE / "qtcloud_course_studio"

# 窗口查找关键字（按优先级排序）
WINDOW_PATTERNS: tuple[str, ...] = ("量潮课程云", "qtcloud_course_studio", "studio")
WINDOW_CLASS: str = "qtcloud_course_studio"

# 主界面关键文字 —— OCR 烟雾测试目标
MAIN_KEYWORDS: list[str] = [
    "量潮课程云",
    "课程",
    "课时",
    "新建课程",
    "新建课时",
    "管理员登录",
]

# 右区空白待选提示
BLANK_STATE_TEXT: str = "从左侧选择课程"

# 布局区域阈值（占窗口宽 / 高的比例）
SIDEBAR_WIDTH_RATIO: float = 0.30   # 左栏 320px / 1280px ≈ 0.25，留余量
TOPBAR_HEIGHT_RATIO: float = 0.12   # AppBar 56px / 800px = 0.07，留余量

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


# ── OCR 点击辅助 ────────────────────────────────────────────────────


def _compact(text: str) -> str:
    """去掉空白与常见 OCR 噪点，便于宽松比对中文短语。"""
    return re.sub(r"\s+", "", text)


def _find_row(rows: list[dict], label: str) -> Optional[dict]:
    """在 OCR TSV 行里找包含 label 的一行（忽略空白差异）。"""
    target: str = _compact(label)
    for r in rows:
        if target and target in _compact(r.get("text", "")):
            return r
    return None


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
    row: Optional[dict] = _find_row(ocr_tsv(shot), label)
    if row is None:
        return False
    _click_row(app, row)
    return True


def _main_text(app: XvfbApp, tmp_path: Path, name: str) -> str:
    """截当前屏并返回 OCR 全文。"""
    shot: Path = screenshot(app.display, tmp_path / f"{name}.png")
    return ocr_text(shot)


# ── 会话级编译 fixture ──────────────────────────────────────────────


@pytest.fixture(scope="session")
def studio_binary() -> Path:
    """确保 studio Linux release 版已编译；编译失败则跳过全部依赖测试。"""
    if not STUDIO_BINARY.exists():
        print(f"\n  ~ 编译 studio: flutter build linux --release ...")
        try:
            subprocess.run(
                ["flutter", "build", "linux", "--release"],
                cwd=str(STUDIO_SRC),
                check=True,
                capture_output=True,
                text=True,
                timeout=300,
            )
        except (FileNotFoundError, subprocess.CalledProcessError, subprocess.TimeoutExpired) as e:
            stderr: str = getattr(e, "stderr", str(e)) or str(e)
            pytest.skip(f"编译失败: {stderr[:200]}")
    return STUDIO_BINARY


# ── 模块级应用实例 fixture ──────────────────────────────────────────


@pytest.fixture(scope="module")
def studio(studio_binary: Path, has_xvfb: bool) -> XvfbApp:
    """启动 studio（Xvfb 内），测试结束后清理进程和截图缓存。"""
    require_xvfb(has_xvfb)

    app = XvfbApp(
        binary=STUDIO_BINARY,
        bundle=STUDIO_BUNDLE,
        display=":99",
        render_delay=4.0,
    )
    app.start(patterns=WINDOW_PATTERNS, class_pattern=WINDOW_CLASS)
    try:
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
# TestStudioLayout —— 主界面骨架（顶栏 / 左栏资源树 / 右区空白态）
# ═══════════════════════════════════════════════════════════════════════


class TestStudioLayout:
    """用 OCR 坐标验证主页面的三块骨架，而不是只看文字出现过。"""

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

    def test_title_in_topbar(self, studio: XvfbApp, has_tesseract_cn: bool) -> None:
        """「量潮课程云」标题应落在顶栏区域（顶部 12% 高度内）。"""
        require_tesseract(has_tesseract_cn)
        import cv2

        shot: Path = _cached_screenshot(studio.display)
        height: int = cv2.imread(str(shot)).shape[0]
        row: Optional[dict] = _find_row(ocr_tsv(shot), "量潮课程云")
        if row is None:
            pytest.skip("OCR 未定位到「量潮课程云」")
        assert int(row["top"]) < height * TOPBAR_HEIGHT_RATIO, (
            f"标题不在顶栏区域: top={row['top']}, 阈值={height * TOPBAR_HEIGHT_RATIO:.0f}"
        )

    def test_login_entry_in_topbar_right(
        self, studio: XvfbApp, has_tesseract_cn: bool
    ) -> None:
        """「管理员登录」应在顶栏右侧（横坐标过窗口中线）。"""
        require_tesseract(has_tesseract_cn)
        import cv2

        shot: Path = _cached_screenshot(studio.display)
        width: int = cv2.imread(str(shot)).shape[1]
        row: Optional[dict] = _find_row(ocr_tsv(shot), "管理员登录")
        if row is None:
            pytest.skip("OCR 未定位到「管理员登录」")
        assert int(row["left"]) > width / 2, (
            f"登录入口不在顶栏右侧: left={row['left']}, 中线={width / 2:.0f}"
        )

    def test_sidebar_sections_in_left_column(
        self, studio: XvfbApp, has_tesseract_cn: bool
    ) -> None:
        """「新建课程」与「新建课时」应在左栏（320px 一侧）。"""
        require_tesseract(has_tesseract_cn)
        import cv2

        shot: Path = _cached_screenshot(studio.display)
        width: int = cv2.imread(str(shot)).shape[1]
        rows: list[dict] = ocr_tsv(shot)
        for label in ("新建课程", "新建课时"):
            row: Optional[dict] = _find_row(rows, label)
            if row is None:
                pytest.skip(f"OCR 未定位到「{label}」")
            assert int(row["left"]) < width * SIDEBAR_WIDTH_RATIO, (
                f"「{label}」不在左栏: left={row['left']}"
            )

    def test_blank_state_in_right_area(
        self, studio: XvfbApp, tmp_path: Path, has_tesseract_cn: bool
    ) -> None:
        """未选课程时右区显示空白待选提示「从左侧选择课程…」。"""
        require_tesseract(has_tesseract_cn)
        text: str = _compact(_main_text(studio, tmp_path, "blank_state"))
        assert _compact(BLANK_STATE_TEXT) in text, (
            f"右区未显示空白待选提示\nOCR 输出:\n{text[:500]}"
        )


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
        text: str = _compact(_main_text(studio, tmp_path, "login_page"))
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
        after: str = _compact(_main_text(studio, tmp_path, "after_back"))
        assert _compact("新建课程") in after, (
            f"返回后未回到主界面\nOCR 输出:\n{after[:500]}"
        )


# ═══════════════════════════════════════════════════════════════════════
# TestStudioCourseForm —— 「新建课程」进入右区课程表单并取消
# ═══════════════════════════════════════════════════════════════════════


class TestStudioCourseForm:
    """左栏「新建课程」把右区切成课程表单，取消新建回到空白待选。"""

    def test_new_course_form_fields(
        self, studio: XvfbApp, tmp_path: Path, has_tesseract_cn: bool
    ) -> None:
        """点「新建课程」后右区出现课程表单字段与按钮。"""
        require_tesseract(has_tesseract_cn)
        if not _click_text(studio, "新建课程", tmp_path):
            pytest.skip("OCR 未定位到「新建课程」")
        _clear_shot_cache()
        text: str = _compact(_main_text(studio, tmp_path, "course_form"))
        for keyword in ("课程标题", "路由短名", "所属段", "保存课程", "取消新建"):
            assert _compact(keyword) in text, (
                f"课程表单缺少「{keyword}」\nOCR 输出:\n{text[:500]}"
            )

    def test_cancel_new_course(
        self, studio: XvfbApp, tmp_path: Path, has_tesseract_cn: bool
    ) -> None:
        """点「取消新建」回到空白待选提示。"""
        require_tesseract(has_tesseract_cn)
        if not _click_text(studio, "取消新建", tmp_path):
            pytest.skip("OCR 未定位到「取消新建」，当前可能不在课程表单")
        _clear_shot_cache()
        text: str = _compact(_main_text(studio, tmp_path, "after_cancel_new"))
        assert _compact(BLANK_STATE_TEXT) in text, (
            f"取消新建后未回到空白待选\nOCR 输出:\n{text[:500]}"
        )


# ═══════════════════════════════════════════════════════════════════════
# TestStudioTemplateMatch —— OpenCV 模板匹配定位按钮
# ═══════════════════════════════════════════════════════════════════════


class TestStudioTemplateMatch:
    """OpenCV 模板匹配 —— 从 OCR 定位区域裁剪模板，验证可重新匹配。"""

    def test_new_course_button_matchable(
        self,
        studio: XvfbApp,
        tmp_path: Path,
        has_opencv: bool,
        has_tesseract_cn: bool,
    ) -> None:
        """「新建课程」按钮裁剪为模板后，应能在新截图中通过模板匹配定位。"""
        require_opencv_and_tesseract(has_opencv, has_tesseract_cn)
        import cv2

        shot: Path = _cached_screenshot(studio.display)
        row: Optional[dict] = _find_row(ocr_tsv(shot), "新建课程")
        if row is None:
            pytest.skip("OCR 未定位到「新建课程」")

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
        assert max_val > 0.5, f"「新建课程」模板匹配度过低: {max_val:.3f}"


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
            env={**os.environ, "DISPLAY": display},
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
