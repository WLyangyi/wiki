"""问答路由 —— SSE 流式检索增强生成。

POST /api/qa
    接收用户问题 → FTS5 全文检索知识库 → 拼接上下文 →
    LLM 流式生成回答（SSE 逐 token 推送）。

无匹配结果时返回错误提示，防止 LLM 幻觉。
"""

import json

import aiosqlite
from fastapi import APIRouter, Depends
from fastapi.responses import StreamingResponse
from pydantic import BaseModel

from dependencies import get_db, fail

router = APIRouter(tags=["问答"])


class QARequest(BaseModel):
    question: str
    session_id: str | None = None


async def _stream_answer(question: str, context_chunks: list[str]) -> None:
    """SSE 流式生成回答。

    逐 token 推送 LLM 回答。当前为占位实现，待 LangChain 管线集成后替换。
    """
    # 发送开始事件（含检索到的上下文引用）
    yield f"data: {json.dumps({'type': 'start', 'chunks_count': len(context_chunks)}, ensure_ascii=False)}\n\n"

    # TODO: 调用 LLM 流式生成
    # from langchain_pipelines.query import stream_query
    # async for token in stream_query(question, context_chunks):
    #     yield f"data: {json.dumps({'type': 'token', 'content': token}, ensure_ascii=False)}\n\n"

    # 占位：返回拼接的上下文作为回答
    placeholder_answer = f"基于知识库中 {len(context_chunks)} 条相关内容的回答（LLM 尚未集成）"
    yield f"data: {json.dumps({'type': 'token', 'content': placeholder_answer}, ensure_ascii=False)}\n\n"

    # 结束事件
    yield f"data: {json.dumps({'type': 'done'})}\n\n"


@router.post("/api/qa", response_model=None)
async def ask_question(
    req: QARequest,
    db: aiosqlite.Connection = Depends(get_db),
) -> StreamingResponse | dict:
    """知识库问答（SSE 流式响应）。

    SSE 事件格式:
        {"type": "start",  "chunks_count": N}    # 开始
        {"type": "token",  "content": "..."}      # 逐 token
        {"type": "done"}                          # 结束
    """
    # FTS5 全文检索（对特殊字符做转义）
    safe_query = req.question.replace('"', '""')
    try:
        cursor = await db.execute(
            """SELECT content, article_id
               FROM knowledge_fts
               WHERE knowledge_fts MATCH ?
               LIMIT 5""",
            [f'"{safe_query}"'],
        )
        results = await cursor.fetchall()
    except aiosqlite.OperationalError:
        return fail(400, "搜索查询包含无法识别的字符，请简化问题后重试")

    if not results:
        return fail(404, "知识库中未找到相关内容")

    context_chunks = [row["content"] for row in results]

    # TODO: 保存用户问题到 qa_messages（待 qa_sessions/qa_messages 表建好后启用）
    # await db.execute(
    #     "INSERT INTO qa_messages(session_id, role, content) VALUES(?, 'user', ?)",
    #     [req.session_id, req.question]
    # )
    # await db.commit()

    return StreamingResponse(
        _stream_answer(req.question, context_chunks),
        media_type="text/event-stream",
        headers={
            "Cache-Control": "no-cache",
            "Connection": "keep-alive",
            "X-Accel-Buffering": "no",  # 禁用 Nginx 缓冲
        },
    )
