"""Q&A query pipeline for the Knowledge Organizer.

Builds a RAG prompt from retrieved context chunks, calls LLM with streaming,
and yields tokens one by one as an async generator for SSE delivery.

Called from routers/qa.py.
"""

from __future__ import annotations

import logging
from pathlib import Path
from typing import Any, AsyncIterator

import aiosqlite

logger = logging.getLogger(__name__)

# ---------------------------------------------------------------------------
# Constants
# ---------------------------------------------------------------------------
PROMPTS_DIR = Path(__file__).parent.parent / "prompts"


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


def _build_context_prompt(context_chunks: list[str]) -> str:
    """Build the context section for the RAG prompt from retrieved chunks."""
    parts: list[str] = []
    for i, chunk in enumerate(context_chunks, 1):
        parts.append(f"知识片段 {i}:\n{chunk}\n")
    return "\n".join(parts)


def _build_messages(
    system_prompt: str,
    question: str,
    context_text: str,
) -> list[Any]:
    """Build LangChain message list for the RAG query."""
    from langchain_core.messages import SystemMessage, HumanMessage

    system_content = (
        f"{system_prompt}\n\n"
        f"以下是知识库中与问题相关的知识片段：\n\n"
        f"{context_text}"
    )

    user_content = f"问题：{question}\n\n请基于上述知识片段回答。"

    return [
        SystemMessage(content=system_content),
        HumanMessage(content=user_content),
    ]

# ---------------------------------------------------------------------------
# Public API
# ---------------------------------------------------------------------------
async def stream_query(
    question: str,
    context_chunks: list[str],
    api_key: str,
    db: aiosqlite.Connection,
) -> AsyncIterator[str]:
    """Stream LLM-generated answer tokens for SSE delivery.

    Args:
        question:        User question.
        context_chunks:  List of relevant text chunks from FTS5 search.
        api_key:         LLM API key.
        db:              Active database connection.

    Yields:
        str: One token at a time from the LLM stream.
    """
    if not context_chunks:
        yield "知识库中未找到相关内容。"
        return

    settings = await _get_settings(db)
    llm = _create_llm(settings, api_key)

    if llm is None:
        # Graceful degradation: return concatenated context
        async for token in _fallback_answer(question, context_chunks):
            yield token
        return

    try:
        system_prompt = _load_prompt("query_system.txt")
    except (FileNotFoundError, OSError):
        logger.warning("Failed to load query prompt, using fallback")
        async for token in _fallback_answer(question, context_chunks):
            yield token
        return

    context_text = _build_context_prompt(context_chunks)
    messages = _build_messages(system_prompt, question, context_text)

    try:
        logger.info("Starting LLM stream for question: %s", question[:80])
        async for chunk in llm.astream(messages):
            content = chunk.content if hasattr(chunk, "content") else str(chunk)
            if content:
                yield content
        logger.info("LLM stream complete")
    except Exception as exc:
        logger.error("LLM stream failed: %s", exc)
        yield f"\n\n（AI 服务暂时不可用：{exc}）"
        async for token in _fallback_answer(question, context_chunks):
            yield token


async def _fallback_answer(
    question: str, context_chunks: list[str]
) -> AsyncIterator[str]:
    """Generate a fallback answer when LLM is unavailable.

    Concatenates retrieved context chunks as a simple answer.
    """
    yield f"基于知识库中 {len(context_chunks)} 条相关内容：\n\n"

    for i, chunk in enumerate(context_chunks, 1):
        display = chunk[:300] + ("..." if len(chunk) > 300 else "")
        yield f"--- 相关内容 {i} ---\n{display}\n\n"

    yield "\n（提示：配置 API Key 后可使用 AI 智能回答）"
