"""知识库文件系统管理模块。

职责：
- 管理本地 Markdown 文件 (raw 原文存档 + wiki AI 整理版)
- 目录结构:
    data/
    +-- raw/{platform}/{article_id}.md
    +-- wiki/{platform}/{slug}.md

约定:
- 所有路径操作使用 pathlib.Path
- 文件编码统一为 UTF-8
- 目录不存在时自动创建
"""

from __future__ import annotations

from pathlib import Path

_PROJECT_ROOT = Path(__file__).parent.parent.parent.resolve()
DATA_ROOT = _PROJECT_ROOT / "data"
RAW_ROOT = DATA_ROOT / "raw"
WIKI_ROOT = DATA_ROOT / "wiki" / "碎片笔记"

ALLOWED_PLATFORMS = {"wechat", "douyin", "bilibili"}

def _validate_platform(platform: str) -> None:
    if platform not in ALLOWED_PLATFORMS:
        raise ValueError(f"platform {platform} not allowed: {ALLOWED_PLATFORMS}")


def _safe_filename(name: str) -> str:
    safe = "".join(c for c in name if c.isalnum() or c in ("-", "_", "."))
    return safe or "untitled"


class KnowledgeBase:
    """File-system knowledge base manager.

    Manages local Markdown files: raw archives and AI-organized wiki notes.
    Directory layout:
        data/raw/{platform}/{article_id}.md
        data/wiki/碎片笔记/{platform}/{slug}.md
    """

    __slots__ = ("data_root", "raw_root", "wiki_root")

    def __init__(
        self,
        data_root: Path | None = None,
        raw_root: Path | None = None,
        wiki_root: Path | None = None,
    ) -> None:
        self.data_root = data_root or DATA_ROOT
        self.raw_root = raw_root or RAW_ROOT
        self.wiki_root = wiki_root or WIKI_ROOT

    def _raw_dir(self, platform: str) -> Path:
        d = self.raw_root / platform
        d.mkdir(parents=True, exist_ok=True)
        return d

    def _wiki_dir(self, platform: str) -> Path:
        d = self.wiki_root / platform
        d.mkdir(parents=True, exist_ok=True)
        return d

    def raw_path(self, platform: str, article_id: str) -> Path:
        return self.raw_root / platform / f"{article_id}.md"

    def wiki_path(self, platform: str, slug: str) -> Path:
        return self.wiki_root / platform / f"{slug}.md"

    async def save_raw(self, platform: str, article_id: str, content: str) -> Path:
        _validate_platform(platform)
        safe_id = _safe_filename(article_id)
        fp = self._raw_dir(platform) / f"{safe_id}.md"
        fp.write_text(content, encoding="utf-8")
        return fp

    async def save_wiki(self, platform: str, slug: str, content: str) -> Path:
        _validate_platform(platform)
        safe = _safe_filename(slug)
        fp = self._wiki_dir(platform) / f"{safe}.md"
        fp.write_text(content, encoding="utf-8")
        return fp

    def _validate_path(self, p: Path) -> Path:
        """确保路径在 data 目录内，防止路径穿越攻击。"""
        resolved = p.resolve()
        if not str(resolved).startswith(str(self.data_root.resolve())):
            raise ValueError(f"Path outside data root: {p}")
        return resolved

    async def load_raw(self, path: str | Path) -> str | None:
        p = self._validate_path(Path(path))
        return p.read_text(encoding="utf-8") if p.exists() else None

    async def load_wiki(self, path: str | Path) -> str | None:
        p = self._validate_path(Path(path))
        return p.read_text(encoding="utf-8") if p.exists() else None

    async def list_raw_files(self, platform: str) -> list[Path]:
        _validate_platform(platform)
        return sorted(
            self._raw_dir(platform).glob("*.md"),
            key=lambda p: p.stat().st_mtime,
            reverse=True,
        )

    async def list_wiki_files(self, platform: str) -> list[Path]:
        _validate_platform(platform)
        return sorted(
            self._wiki_dir(platform).glob("*.md"),
            key=lambda p: p.stat().st_mtime,
            reverse=True,
        )

    async def list_all_raw_files(self) -> dict[str, list[Path]]:
        result: dict[str, list[Path]] = {}
        for p in ALLOWED_PLATFORMS:
            files = await self.list_raw_files(p)
            if files:
                result[p] = files
        return result

    async def list_all_wiki_files(self) -> dict[str, list[Path]]:
        result: dict[str, list[Path]] = {}
        for p in ALLOWED_PLATFORMS:
            files = await self.list_wiki_files(p)
            if files:
                result[p] = files
        return result

    async def delete_raw_file(self, path: str | Path) -> bool:
        p = self._validate_path(Path(path))
        if p.exists():
            p.unlink()
            return True
        return False

    async def delete_wiki_file(self, path: str | Path) -> bool:
        p = self._validate_path(Path(path))
        if p.exists():
            p.unlink()
            return True
        return False

    async def delete_article_files(
        self, raw_path: str | None, wiki_path: str | None
    ) -> dict[str, bool]:
        result: dict[str, bool] = {"raw": False, "wiki": False}
        if raw_path:
            result["raw"] = await self.delete_raw_file(raw_path)
        if wiki_path:
            result["wiki"] = await self.delete_wiki_file(wiki_path)
        return result


_default_kb = KnowledgeBase()


async def save_raw(platform: str, article_id: str, content: str) -> Path:
    return await _default_kb.save_raw(platform, article_id, content)


async def save_wiki(platform: str, slug: str, content: str) -> Path:
    return await _default_kb.save_wiki(platform, slug, content)


async def load_raw(path: str | Path) -> str | None:
    return await _default_kb.load_raw(path)


async def load_wiki(path: str | Path) -> str | None:
    return await _default_kb.load_wiki(path)


async def delete_article_files(
    raw_path: str | None, wiki_path: str | None
) -> dict[str, bool]:
    return await _default_kb.delete_article_files(raw_path, wiki_path)


async def list_wiki_files(platform: str) -> list[Path]:
    return await _default_kb.list_wiki_files(platform)
