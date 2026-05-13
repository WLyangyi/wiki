"""Content ingestion pipeline for the Knowledge Organizer.

Fetches remote content via MCPClient, saves raw Markdown, splits text with
RecursiveCharacterTextSplitter, and classifies each chunk as core knowledge
or fragment knowledge via LLM.

Called from routers/process.py.
"""

from __future__ import annotations

import json
import logging
import re
from pathlib import Path
from typing import Any

import aiosqlite
from langchain_text_splitters import RecursiveCharacterTextSplitter

from services.mcp_client import MCPClient
from services.knowledge_base import KnowledgeBase

logger = logging.getLogger(__name__)

PROMPTS_DIR = Path(__file__).parent.parent / "prompts"
CHUNK_SIZE = 2000
CHUNK_OVERLAP = 200
_VALID_CLASSIFICATIONS = {"核心知识", "碎片知识"}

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

    Supports OpenAI, DeepSeek (via OpenAI-compatible base_url), and Anthropic.
    Returns None when no API key is configured.
    """
    if not api_key or not api_key.strip():
        logger.warning("API Key not configured; LLM features disabled")
        return None

    provider = settings.get("api_provider", "openai").lower()
    model = settings.get("model", "")

    # Anthropic / Claude
    if provider in ("anthropic", "claude"):
        try:
            from langchain_anthropic import ChatAnthropic
        except ImportError:
            logger.error("langchain_anthropic not installed; cannot use Claude")
            return None
        return ChatAnthropic(
            model=model or "claude-sonnet-4-20250514",
            api_key=api_key,
            temperature=0.3,
            max_tokens=4096,
            streaming=True,
        )

    # OpenAI / DeepSeek / compatible
    try:
        from langchain_openai import ChatOpenAI
    except ImportError:
        logger.error("langchain_openai not installed; cannot use OpenAI API")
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
        logger.info("Using DeepSeek API: base_url=%s", kwargs["base_url"])

    return ChatOpenAI(**kwargs)

def _split_text(content: str) -> list[str]:
    """Split text into overlapping chunks with RecursiveCharacterTextSplitter."""
    splitter = RecursiveCharacterTextSplitter(
        chunk_size=CHUNK_SIZE,
        chunk_overlap=CHUNK_OVERLAP,
        separators=["\n\n", "\n", "。", "！", "？", ".", "!", "?", " "],
        length_function=len,
    )
    docs = splitter.create_documents([content])
    chunks = [doc.page_content for doc in docs]
    logger.info(
        "Text split complete: %d chunks (chunk_size=%d, overlap=%d)",
        len(chunks), CHUNK_SIZE, CHUNK_OVERLAP,
    )
    return chunks


async def _classify_chunks_batch(
    chunks: list[str],
    llm: Any,
    system_prompt: str,
) -> list[str]:
    """Classify every chunk in a single batched LLM call.

    Returns a list of classification labels parallel to chunks.
    Falls back to all-fragment when LLM is unavailable or fails.
    """
    n = len(chunks)
    if n == 0:
        return []
    if llm is None:
        logger.warning("LLM unavailable; classifying all chunks as fragment")
        return ["碎片知识"] * n

    fragments_text_parts: list[str] = []
    for i, chunk in enumerate(chunks, 1):
        snippet = chunk[:1200] + ("..." if len(chunk) > 1200 else "")
        fragments_text_parts.append(f"--- chunk {i} ---\n{snippet}\n")
    fragments_text = "\n".join(fragments_text_parts)

    user_prompt = (
        f"Please classify each of the following {n} text chunks.\n\n"
        f"{fragments_text}\n\n"
        f"Output exactly {n} lines in this format (no extra text):\n"
        f"1:核心知识\n"
        f"2:碎片知识\n"
        f"..."
    )

    try:
        from langchain_core.messages import SystemMessage, HumanMessage

        messages = [
            SystemMessage(content=system_prompt),
            HumanMessage(content=user_prompt),
        ]
        response = await llm.ainvoke(messages)
        raw = response.content if hasattr(response, "content") else str(response)
        logger.debug("LLM classification raw response:\n%s", raw)

        classifications = _parse_batch_classification(raw, n)
        return classifications

    except Exception as exc:
        logger.error("LLM classification call failed: %s", exc)
        return ["碎片知识"] * n


def _parse_batch_classification(raw: str, expected_count: int) -> list[str]:
    """Parse LLM classification output into a list of labels.

    Handles numbered lines (1:核心知识) and JSON arrays as fallback.
    Insufficient results are padded with 碎片知识.
    """
    results: list[str] = []

    pattern = re.compile(
        r"^\s*(\d+)\s*[:：\s]\s*(核心知识|碎片知识)\s*$", re.MULTILINE
    )
    matches = pattern.findall(raw)

    if matches:
        mapping: dict[int, str] = {}
        for num_str, label in matches:
            mapping[int(num_str)] = label
        for i in range(1, expected_count + 1):
            results.append(mapping.get(i, "碎片知识"))
        return results

    # Fallback: try JSON array
    try:
        cleaned = re.sub(r"```(?:json)?\s*", "", raw).strip()
        parsed = json.loads(cleaned)
        if isinstance(parsed, list):
            for item in parsed:
                if isinstance(item, str) and item in _VALID_CLASSIFICATIONS:
                    results.append(item)
                else:
                    results.append("碎片知识")
    except (json.JSONDecodeError, TypeError):
        pass

    if not results:
        logger.warning("Unable to parse LLM classification; defaulting to fragment")
        return ["碎片知识"] * expected_count

    while len(results) < expected_count:
        results.append("碎片知识")
    return results[:expected_count]

# ---------------------------------------------------------------------------
# Public API
# ---------------------------------------------------------------------------
async def ingest_content(
    url: str,
    platform: str,
    api_key: str,
    db: aiosqlite.Connection,
) -> dict[str, Any]:
    """Run the full content ingestion pipeline.

    Args:
        url:      Target article / video URL.
        platform: Platform identifier (wechat / douyin / bilibili).
        api_key:  LLM API key (from X-API-Key request header).
        db:       Active database connection.

    Returns:
        {
            "raw_path":   str,
            "chunks":     [{"content": str, "type": str}, ...],
            "article_id": str,
        }
    """
    settings = await _get_settings(db)
    llm = _create_llm(settings, api_key)

    # Step 1: Fetch content via MCPClient
    logger.info("Fetching content: platform=%s url=%s", platform, url)
    client = MCPClient(platform=platform)
    try:
        content_result = await client.fetch_content(url)
    except Exception as exc:
        logger.error("MCPClient fetch failed: %s", exc)
        raise RuntimeError(f"Content fetch failed: {exc}") from exc
    finally:
        await client.close()

    article_id = content_result.get("id", "")
    raw_content = content_result.get("content", "")

    if not raw_content.strip():
        raise ValueError("Fetched content is empty")

    # Step 2: Save raw Markdown to filesystem
    kb = KnowledgeBase()
    raw_path = await kb.save_raw(platform, article_id, raw_content)
    logger.info("Raw content saved: %s", raw_path)

    # Step 3: Split text into chunks
    chunks = _split_text(raw_content)

    # Step 4: Classify chunks via LLM
    if llm is not None:
        try:
            system_prompt = _load_prompt("ingest_system.txt")
            classifications = await _classify_chunks_batch(
                chunks, llm, system_prompt,
            )
        except Exception as exc:
            logger.error(
                "Classification failed, falling back to fragment: %s", exc
            )
            classifications = ["碎片知识"] * len(chunks)
    else:
        classifications = ["碎片知识"] * len(chunks)

    # Assemble result
    chunk_results: list[dict[str, str]] = [
        {"content": c, "type": t}
        for c, t in zip(chunks, classifications)
    ]

    core_count = sum(1 for r in chunk_results if r["type"] == "核心知识")
    logger.info(
        "Ingestion complete: article_id=%s chunks=%d (core=%d, fragment=%d)",
        article_id, len(chunk_results), core_count,
        len(chunk_results) - core_count,
    )

    return {
        "raw_path": str(raw_path),
        "chunks": chunk_results,
        "article_id": article_id,
    }
