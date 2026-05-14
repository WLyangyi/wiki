"""MCP Client —— 与各平台 MCP Server 通信的客户端模块。

职责：
- 根据 URL/平台路由到对应的 MCP Server（WeChat / Douyin / Bilibili）
- 提供统一接口：预览获取 / 内容抓取 / 字幕提取
- MCP Server 不可用时自动回退到占位数据

MCP Server 通信：
    MCP Server 为独立进程，提供 HTTP 接口。
    地址通过数据库 settings 表配置（mcp_*_base_url），默认 localhost 不同端口。
"""

import logging
from __future__ import annotations

import hashlib
from datetime import datetime, timezone
from typing import Any

import httpx

# ── 常量 ────────────────────────────────────────────────────────
ALLOWED_PLATFORMS = {"wechat", "douyin", "bilibili"}

DEFAULT_MCP_PORTS: dict[str, int] = {
    "wechat": 9001,
    "douyin": 9002,
    "bilibili": 9003,
}

PLATFORM_LABELS: dict[str, str] = {
    "wechat": "微信公众号",
    "douyin": "抖音",
    "bilibili": "B站",
}

logger = logging.getLogger(__name__)


# ── 辅助 ────────────────────────────────────────────────────────
def _make_id(url: str, prefix: str = "preview") -> str:
    """基于 URL 哈希生成短 ID。"""
    h = hashlib.md5(url.encode()).hexdigest()[:12]
    return f"{prefix}_{h}"


# ── MCP Client ─────────────────────────────────────────────────
class MCPClient:
    """统一 MCP Client —— 路由平台请求到对应 MCP Server。

    Attributes:
        platform: 目标平台标识（wechat / douyin / bilibili）
        base_url: MCP Server 基础地址，默认根据平台取 localhost + 端口
        timeout: HTTP 请求超时秒数
        fallback_on_error: 当 MCP Server 不可用时是否回退到占位数据
    """

    __slots__ = ("platform", "base_url", "timeout", "fallback_on_error", "_client")

    def __init__(
        self,
        platform: str,
        base_url: str | None = None,
        timeout: float = 30.0,
        fallback_on_error: bool = True,
    ) -> None:
        if platform not in ALLOWED_PLATFORMS:
            raise ValueError(
                f"不支持的平台 '{platform}'，允许的值：{ALLOWED_PLATFORMS}"
            )
        self.platform = platform
        self.base_url = base_url or f"http://127.0.0.1:{DEFAULT_MCP_PORTS[platform]}"
        self.timeout = timeout
        self.fallback_on_error = fallback_on_error
        self._client: httpx.AsyncClient | None = None

    async def _get_client(self) -> httpx.AsyncClient:
        """惰性创建/复用 httpx AsyncClient。"""
        if self._client is None:
            self._client = httpx.AsyncClient(timeout=self.timeout)
        return self._client

    async def close(self) -> None:
        """关闭底层 HTTP 客户端。"""
        if self._client is not None:
            await self._client.aclose()
            self._client = None

    async def __aenter__(self) -> "MCPClient":
        return self

    async def __aexit__(self, *args: Any) -> None:
        await self.close()

    # ── 公开 API ────────────────────────────────────────────

    async def fetch_preview(self, url: str) -> dict[str, Any]:
        """获取内容预览（标题 / 作者 / 封面 / 简介），不下载正文。

        返回字典字段：
            - id: 临时预览 ID
            - title: 标题
            - author: 作者/发布者
            - cover_url: 封面图片 URL（可为 None）
            - preview: 简介/摘要文字
            - platform: 平台标识
            - url: 原始链接
        """
        try:
            client = await self._get_client()
            resp = await client.post(
                f"{self.base_url}/preview", json={"url": url}
            )
            resp.raise_for_status()
            data = resp.json()
            logger.debug(f"MCP Server {self.platform} 预览获取成功: {url[:30]}...")
            return data
        except httpx.HTTPError as e:
            logger.warning(f"MCP Server {self.platform} 预览获取失败 ({e})，回退到占位数据")
            if self.fallback_on_error:
                return self._placeholder_preview(url)
            raise
        except Exception as e:
            logger.error(f"MCP Server {self.platform} 预览获取异常 ({e})")
            if self.fallback_on_error:
                return self._placeholder_preview(url)
            raise

    async def fetch_content(self, url: str) -> dict[str, Any]:
        """抓取完整正文内容（含图片/视频描述），不保存文件。

        返回字典字段：
            - id: 文章/内容 ID
            - platform: 平台标识
            - url: 原始链接
            - title: 标题
            - author: 作者
            - published_at: 发布时间（ISO 格式字符串，可为 None）
            - content: 正文 Markdown 文本
            - images: 图片 URL 列表
            - video_url: 视频/音频 URL（可为 None）
        """
        try:
            client = await self._get_client()
            resp = await client.post(
                f"{self.base_url}/fetch", json={"url": url}
            )
            resp.raise_for_status()
            data = resp.json()
            logger.debug(f"MCP Server {self.platform} 内容抓取成功: {url[:30]}...")
            return data
        except httpx.HTTPError as e:
            logger.warning(f"MCP Server {self.platform} 内容抓取失败 ({e})，回退到占位数据")
            if self.fallback_on_error:
                return self._placeholder_content(url)
            raise
        except Exception as e:
            logger.error(f"MCP Server {self.platform} 内容抓取异常 ({e})")
            if self.fallback_on_error:
                return self._placeholder_content(url)
            raise

    async def extract_subtitle(self, video_url: str) -> dict[str, Any]:
        """从视频 URL 提取字幕/转写文本。

        对支持字幕的平台（B站），提取已有字幕。
        对无字幕平台（抖音），下载音频后调用 faster-whisper 转写。
        本方法仅负责与 MCP Server 通信，不直接调用转录引擎。

        返回字典字段：
            - success: 是否成功
            - text: 字幕/转写全文
            - source: 'builtin'（内置字幕）/ 'transcript'（转写）
            - segments: 带时间戳的片段列表（可为空列表）
            - error: 错误信息（仅失败时）
        """
        try:
            client = await self._get_client()
            resp = await client.post(
                f"{self.base_url}/subtitle", json={"video_url": video_url}
            )
            resp.raise_for_status()
            data = resp.json()
            logger.debug(f"MCP Server {self.platform} 字幕提取成功: {video_url[:30]}...")
            return data
        except httpx.HTTPError as e:
            logger.warning(f"MCP Server {self.platform} 字幕提取失败 ({e})，回退到占位数据")
            if self.fallback_on_error:
                return self._placeholder_subtitle()
            raise
        except Exception as e:
            logger.error(f"MCP Server {self.platform} 字幕提取异常 ({e})")
            if self.fallback_on_error:
                return self._placeholder_subtitle()
            raise

    # ── MVP 占位数据 ─────────────────────────────────────────

    def _placeholder_preview(self, url: str) -> dict[str, Any]:
        """生成预览占位数据。"""
        label = PLATFORM_LABELS[self.platform]
        return {
            "id": _make_id(url),
            "title": f"（占位）{label} 文章 — {url[:40]}...",
            "author": f"{label} 创作者",
            "cover_url": None,
            "preview": f"这是来自 {label} 的内容预览。MCP Server 尚未实现，此处为占位数据。",
            "platform": self.platform,
            "url": url,
        }

    def _placeholder_content(self, url: str) -> dict[str, Any]:
        """生成内容抓取占位数据。"""
        label = PLATFORM_LABELS[self.platform]
        return {
            "id": _make_id(url, "article"),
            "platform": self.platform,
            "url": url,
            "title": f"（占位）{label} 文章 — {url[:40]}...",
            "author": f"{label} 创作者",
            "published_at": datetime.now(timezone.utc).isoformat(),
            "content": (
                f"# （占位）{label} 文章标题\n\n"
                f"这是从 {url} 抓取的内容。\n\n"
                "MCP Server 尚未实现，此处为占位正文。\n\n"
                "## 说明\n\n"
                "当 MCP Server 完成后，此处将替换为真实的文章全文（Markdown 格式）。\n"
                "图片将以 URL 引用形式保留，视频描述也会包含在内。\n"
            ),
            "images": [],
            "video_url": None,
        }

    def _placeholder_subtitle(self) -> dict[str, Any]:
        """生成字幕占位数据。"""
        return {
            "success": True,
            "text": f"（占位字幕：{PLATFORM_LABELS[self.platform]} MCP Server 尚未实现）",
            "source": "builtin",
            "segments": [],
            "error": None,
        }

    # ── 静态工具方法 ─────────────────────────────────────────

    @staticmethod
    def detect_platform(url: str) -> str | None:
        """根据 URL 检测所属平台。

        Returns:
            平台标识字符串，无法识别时返回 None。
        """
        url_lower = url.lower()
        if "mp.weixin.qq.com" in url_lower or "weixin.qq.com" in url_lower:
            return "wechat"
        if "douyin.com" in url_lower or "iesdouyin.com" in url_lower:
            return "douyin"
        if "bilibili.com" in url_lower or "b23.tv" in url_lower:
            return "bilibili"
        return None

    @staticmethod
    def is_video_url(url: str, platform: str) -> bool:
        """判断 URL 是否为视频链接。"""
        if platform == "douyin":
            return "video" in url or "aweme" in url
        if platform == "bilibili":
            return "video" in url or "/BV" in url
        return False
