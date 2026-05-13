"""处理路由 —— 触发 AI 整理管线。

POST /api/process
    确认处理请求，创建文章记录，依次执行：
    1. LangChain Ingest（获取内容 → 存 raw/）
    2. LangChain Organize（AI 整理 → 存 wiki/）
    3. 更新文章状态为 done

MVP 约束：同一时间只允许一个任务处理中。
"""

import uuid

import aiosqlite
from fastapi import APIRouter, Depends
from pydantic import BaseModel, field_validator

from dependencies import get_db, success, fail

router = APIRouter(tags=["AI处理"])


class ProcessRequest(BaseModel):
    url: str
    platform: str  # wechat / douyin / bilibili
    title: str | None = None

    @field_validator("platform")
    @classmethod
    def validate_platform(cls, v: str) -> str:
        allowed = {"wechat", "douyin", "bilibili"}
        if v not in allowed:
            raise ValueError(f"platform 必须是 {allowed} 之一")
        return v


@router.post("/api/process")
async def trigger_process(req: ProcessRequest, db: aiosqlite.Connection = Depends(get_db)) -> dict:
    """触发 AI 处理管线。"""
    # MVP: 互斥检查，使用事务保证原子性
    await db.execute("BEGIN IMMEDIATE")
    try:
        cursor = await db.execute(
            "SELECT COUNT(*) FROM articles WHERE status = 'processing'"
        )
        row = await cursor.fetchone()
        if row[0] > 0:
            await db.execute("ROLLBACK")
            return fail(409, "当前有任务正在处理中，请等待完成后再提交")

        # 创建文章记录（状态: processing）
        article_id = str(uuid.uuid4())
        await db.execute(
            """INSERT INTO articles(id, platform, url, title, status)
               VALUES(?, ?, ?, ?, 'processing')""",
            [article_id, req.platform, req.url, req.title or ""],
        )
        await db.commit()
    except Exception:
        await db.execute("ROLLBACK")
        raise

    # TODO: 执行 LangChain 管线
    # 1. Ingest: 通过 MCP Client 获取内容 → 存 raw/{platform}/...
    #    from langchain_pipelines.ingest import ingest_content
    #    raw_path = await ingest_content(req.url, req.platform, db)
    #
    # 2. Organize: AI 整理 → 存 wiki/碎片笔记/{platform}/...
    #    from langchain_pipelines.organize import organize_content
    #    wiki_path, summary, tags = await organize_content(raw_path, db)
    #
    # 3. 更新文章状态
    #    await db.execute(
    #        """UPDATE articles SET raw_path=?, wiki_path=?, summary=?, tags=?,
    #           status='done', updated_at=datetime('now','localtime') WHERE id=?""",
    #        [raw_path, wiki_path, summary, tags, article_id]
    #    )
    #    await db.commit()

    # 当前占位：直接标记完成
    await db.execute(
        "UPDATE articles SET status = 'done', updated_at = datetime('now','localtime') WHERE id = ?",
        [article_id],
    )
    await db.commit()

    return success(data={"article_id": article_id})
