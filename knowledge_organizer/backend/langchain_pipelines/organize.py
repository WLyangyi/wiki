"""Knowledge organization pipeline for the Knowledge Organizer.

Loads raw content, uses LLM to extract structured knowledge (title, summary,
tags, category, key_points), generates wiki Markdown with YAML frontmatter,
stores fragment chunks for RAG, and updates the database.

Called from routers/process.py.
"""

from __future__ import annotations

import json
import logging
import re
from datetime import datetime, timezone
from pathlib import Path
from typing import Any

import aiosqlite

from services.knowledge_base import KnowledgeBase

logger = logging.getLogger(__name__)

# ---------------------------------------------------------------------------
# Constants
# ---------------------------------------------------------------------------
PROMPTS_DIR = Path(__file__).parent.parent / "prompts"

VALID_CATEGORIES = {"技术", "商业", "生活", "健康", "教育", "娱乐", "未分类"}


# ---------------------------------------------------------------------------
# Internal helpers
# ---------------------------------------------------------------------------
def _load_prompt(name: str) -> str:
    """Load a prompt template file from the prompts/ directory."""
    fp = PROMPTS_DIR / name
    if not fp.exists():
        raise FileNotFoundError(f"Prompt file not found: {fp}")
    return fp.read_text(encoding="utf-8")


async def _get_settings(db: aiosqlite.Connection) -> dict[str, str]:
    """Read all settings from the database as a flat dict."""
    cursor = await db.execute("SELECT key, value FROM settings")
    rows = await cursor.fetchall()
    return {row["key"]: row["value"] for row in rows}


def _create_llm(settings: dict[str, str], api_key: str) -> Any:
    """Create a LangChain ChatModel from DB settings.

    Supports OpenAI, DeepSeek, and Anthropic.
    Returns None when no API key is configured.
    """
    if not api_key or not api_key.strip():
        logger.warning("API Key not configured; LLM features disabled")
        return None

    provider = settings.get("api_provider", "openai").lower()
    model = settings.get("model", "")

    if provider in ("anthropic", "claude"):
        try:
            from langchain_anthropic import ChatAnthropic
        except ImportError:
            logger.error("langchain_anthropic not installed")
            return None
        return ChatAnthropic(
            model=model or "claude-sonnet-4-20250514",
            api_key=api_key,
            temperature=0.3,
            max_tokens=4096,
            streaming=True,
        )

    try:
        from langchain_openai import ChatOpenAI
    except ImportError:
        logger.error("langchain_openai not installed")
        return None

    kwargs: dict[str, Any] = {
        "model": model or "gpt-4o",
        "api_key": api_key,
        "temperature": 0.3,
        "max_tokens": 4096,
        "streaming": True,
    }
    if "deepseek" in provider:
        kwargs["base_url"] = "https://api.deepseek.com/v1"

    return ChatOpenAI(**kwargs)


def _generate_slug(title: str, article_id: str) -> str:
    """Generate a URL-friendly slug from title and article_id."""
    slug = title.lower().strip()
    slug = re.sub(r"[^\w\s-]", "", slug)
    slug = re.sub(r"[-\s]+", "-", slug)
    slug = slug.strip("-")
    if not slug:
        slug = "untitled"
    short_hash = article_id.replace("-", "")[:6] if article_id else ""
    return f"{slug}-{short_hash}"


def _build_wiki_markdown(
    structured: dict[str, Any],
    platform: str,
    source_url: str,
) -> str:
    """Build a structured Markdown note with YAML frontmatter.

    Args:
        structured: Dict with title, summary, tags, category, key_points.
        platform:  Source platform.
        source_url: Original article URL.

    Returns:
        Complete Markdown string with YAML frontmatter.
    """
    title = structured.get("title", "未命名")
    summary = structured.get("summary", "")
    tags = structured.get("tags", [])
    category = structured.get("category", "未分类")
    key_points = structured.get("key_points", [])
    date_str = datetime.now(timezone.utc).strftime("%Y-%m-%d")

    # Build YAML frontmatter
    lines: list[str] = ["---"]
    lines.append(f'title: "{title}"')
    lines.append(f"date: {date_str}")
    lines.append(f"platform: {platform}")
    lines.append(f'source_url: "{source_url}"')
    lines.append(f'category: "{category}"')

    if tags:
        tag_items = ", ".join(f'"{t}"' for t in tags)
        lines.append(f"tags: [{tag_items}]")
    else:
        lines.append("tags: []")

    # Escape summary for YAML
    safe_summary = summary.replace("\\", "\\\\").replace('"', '\\"')
    lines.append(f'summary: "{safe_summary}"')

    if key_points:
        lines.append("key_points:")
        for kp in key_points:
            safe_kp = kp.replace("\\", "\\\\").replace('"', '\\"')
            lines.append(f'  - "{safe_kp}"')

    lines.append("---")
    frontmatter = "\n".join(lines) + "\n\n"

    # Build content body
    body_parts: list[str] = [f"# {title}\n"]
    body_parts.append("## 摘要\n")
    body_parts.append(f"{summary}\n")
    body_parts.append("## 核心要点\n")
    for i, kp in enumerate(key_points, 1):
        body_parts.append(f"{i}. {kp}\n")

    body_parts.append(f"\n> 来源: {platform} | 整理日期: {date_str}\n")
    if source_url:
        body_parts.append(f"> 原文链接: {source_url}\n")

    return frontmatter + "\n".join(body_parts)

def _parse_llm_extraction(raw: str) -> dict[str, Any]:
    """Parse LLM extraction response into structured dict.

    Handles JSON responses, with optional markdown code block markers.
    Returns a dict with safe defaults if parsing fails.
    """
    default: dict[str, Any] = {
        "title": "未命名",
        "summary": "",
        "tags": [],
        "category": "未分类",
        "key_points": [],
    }

    if not raw or not raw.strip():
        return default

    cleaned = raw.strip()
    # Remove markdown code fences if present
    cleaned = re.sub(r"^```(?:json)?\s*", "", cleaned)
    cleaned = re.sub(r"\s*```$", "", cleaned)

    try:
        parsed = json.loads(cleaned)
    except json.JSONDecodeError:
        # Try to extract JSON block from within text
        match = re.search(r"\{[\s\S]*\}", cleaned)
        if match:
            try:
                parsed = json.loads(match.group(0))
            except json.JSONDecodeError:
                logger.warning("Failed to parse LLM extraction response as JSON")
                return default
        else:
            logger.warning("No JSON found in LLM extraction response")
            return default

    if not isinstance(parsed, dict):
        return default

    # Extract and validate fields
    title = str(parsed.get("title", "")).strip()
    summary = str(parsed.get("summary", "")).strip()
    tags = parsed.get("tags", [])
    category = str(parsed.get("category", "")).strip()
    key_points = parsed.get("key_points", [])

    if not title:
        title = "未命名"
    if category not in VALID_CATEGORIES:
        category = "未分类"
    if not isinstance(tags, list):
        tags = []
    tags = [str(t).strip() for t in tags if str(t).strip()][:5]
    if not isinstance(key_points, list):
        key_points = []
    key_points = [str(k).strip() for k in key_points if str(k).strip()][:7]

    return {
        "title": title,
        "summary": summary,
        "tags": tags,
        "category": category,
        "key_points": key_points,
    }


async def _extract_structured_info(
    raw_content: str,
    llm: Any,
    system_prompt: str,
) -> dict[str, Any]:
    """Use LLM to extract structured information from raw content.

    Returns a dict with title, summary, tags, category, key_points.
    Falls back to heuristics when LLM is unavailable.
    """
    if llm is None:
        return _heuristic_extraction(raw_content)

    from langchain_core.messages import SystemMessage, HumanMessage

    user_prompt = f"请分析以下文章内容并提取结构化信息：\n\n{raw_content}"

    try:
        messages = [
            SystemMessage(content=system_prompt),
            HumanMessage(content=user_prompt),
        ]
        response = await llm.ainvoke(messages)
        raw = response.content if hasattr(response, "content") else str(response)
        logger.debug("LLM extraction response:\n%s", raw)
        return _parse_llm_extraction(raw)
    except Exception as exc:
        logger.error("LLM extraction failed: %s", exc)
        return _heuristic_extraction(raw_content)


def _heuristic_extraction(raw_content: str) -> dict[str, Any]:
    """Fallback: extract basic metadata from content without LLM.

    Uses simple heuristics: first heading as title, first paragraph as summary.
    """
    lines = raw_content.strip().split("\n")

    # Title: first # heading or first non-empty line
    title = "未命名"
    for line in lines:
        stripped = line.strip()
        if stripped.startswith("# "):
            title = stripped[2:].strip()
            break
    if title == "未命名" and lines:
        for line in lines:
            stripped = line.strip()
            if stripped and not stripped.startswith("#"):
                title = stripped[:50]
                break

    # Summary: first substantial paragraph
    summary = ""
    for line in lines:
        stripped = line.strip()
        if len(stripped) > 20 and not stripped.startswith("#"):
            summary = stripped[:200]
            break
    if not summary:
        summary = raw_content[:200].strip()

    return {
        "title": title,
        "summary": summary,
        "tags": [],
        "category": "未分类",
        "key_points": [],
    }


async def _store_fragment_chunks(
    db: aiosqlite.Connection,
    article_id: str,
    chunks: list[dict[str, str]],
    source_url: str,
) -> int:
    """Store fragment-knowledge chunks into knowledge_chunks and FTS tables.

    Args:
        db:          Database connection.
        article_id:  Parent article ID.
        chunks:      List of {"content": str, "type": str} dicts.
        source_url:  Original source URL for FTS metadata.

    Returns:
        Number of fragment chunks stored.
    """
    fragment_chunks = [
        (i, c)
        for i, c in enumerate(chunks)
        if c.get("type") == "碎片知识"
    ]

    if not fragment_chunks:
        return 0

    for orig_idx, chunk in fragment_chunks:
        content = chunk.get("content", "")
        if not content.strip():
            continue

        # Insert into knowledge_chunks (embedding is placeholder for MVP)
        await db.execute(
            """INSERT INTO knowledge_chunks(article_id, content, embedding, chunk_index)
               VALUES(?, ?, ?, ?)""",
            [article_id, content, None, orig_idx],
        )

        # Insert into FTS5 index
        await db.execute(
            """INSERT INTO knowledge_fts(content, source_url, article_id)
               VALUES(?, ?, ?)""",
            [content, source_url, article_id],
        )

    await db.commit()
    logger.info(
        "Stored %d fragment chunks for article %s", len(fragment_chunks), article_id
    )
    return len(fragment_chunks)

# ---------------------------------------------------------------------------
# Public API
# ---------------------------------------------------------------------------
async def organize_content(
    raw_path: str,
    article_id: str,
    platform: str,
    api_key: str,
    db: aiosqlite.Connection,
    chunks: list[dict[str, str]] | None = None,
) -> dict[str, Any]:
    """Run the full knowledge organization pipeline.

    Args:
        raw_path:   Path to the raw Markdown file from ingest step.
        article_id: Article unique identifier.
        platform:   Source platform (wechat / douyin / bilibili).
        api_key:    LLM API key.
        db:         Active database connection.
        chunks:     Optional pre-classified chunks from ingest step.
                    Fragment chunks will be stored for RAG retrieval.

    Returns:
        {
            "wiki_path": str,
            "summary":   str,
            "tags":      list[str],
            "slug":      str,
            "title":     str,
        }
    """
    settings = await _get_settings(db)
    llm = _create_llm(settings, api_key)

    kb = KnowledgeBase()

    # Step 1: Load raw content from file
    logger.info("Loading raw content: %s", raw_path)
    raw_content = await kb.load_raw(raw_path)
    if not raw_content:
        raise FileNotFoundError(f"Raw content not found: {raw_path}")

    # Step 2: Get source URL from database
    cursor = await db.execute("SELECT url FROM articles WHERE id = ?", [article_id])
    row = await cursor.fetchone()
    source_url = row["url"] if row else ""

    # Step 3: LLM extract structured info
    logger.info("Extracting structured info via LLM for article %s", article_id)
    try:
        system_prompt = _load_prompt("organize_system.txt")
    except (FileNotFoundError, OSError) as e:
        logger.warning("Failed to load organize prompt: %s, using heuristic", e)
        structured = _heuristic_extraction(raw_content)
    else:
        structured = await _extract_structured_info(raw_content, llm, system_prompt)

    title = structured["title"]
    summary = structured["summary"]
    tags = structured["tags"]
    category = structured["category"]
    key_points = structured["key_points"]

    logger.info(
        "Extraction complete: title=%s category=%s tags=%d points=%d",
        title, category, len(tags), len(key_points),
    )

    # Step 4: Generate structured Markdown with YAML frontmatter
    slug = _generate_slug(title, article_id)
    wiki_md = _build_wiki_markdown(structured, platform, source_url)

    # Step 5: Save wiki Markdown to filesystem
    wiki_path = await kb.save_wiki(platform, slug, wiki_md)
    logger.info("Wiki saved: %s", wiki_path)

    # Step 6: Update wiki_index in database
    tags_json = json.dumps(tags, ensure_ascii=False)
    await db.execute(
        """INSERT OR REPLACE INTO wiki_index(id, article_id, slug, category, title, tags)
           VALUES(?, ?, ?, ?, ?, ?)""",
        [article_id, article_id, slug, category, title, tags_json],
    )

    # Step 7: Store fragment chunks in knowledge_chunks + FTS
    if chunks:
        fragment_count = await _store_fragment_chunks(
            db, article_id, chunks, source_url,
        )
        logger.info("Stored %d fragment chunks for RAG", fragment_count)
    else:
        logger.info("No chunks provided; skipping fragment chunk storage")

    # Step 8: Update articles table
    tags_str = ", ".join(tags) if tags else ""
    await db.execute(
        """UPDATE articles
           SET wiki_path = ?, summary = ?, tags = ?, status = 'done',
               updated_at = datetime('now', 'localtime')
           WHERE id = ?""",
        [str(wiki_path), summary, tags_str, article_id],
    )
    await db.commit()

    logger.info("Organization complete: article_id=%s slug=%s", article_id, slug)

    return {
        "wiki_path": str(wiki_path),
        "summary": summary,
        "tags": tags,
        "slug": slug,
        "title": title,
    }
