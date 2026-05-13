"""知识库文章路由 —— 列表 / 详情 / 删除。

GET  /api/articles        列表（分页 + 平台筛选）
GET  /api/articles/{id}   详情
DELETE /api/articles/{id} 删除文章及关联数据
"""

from pathlib import Path

import aiosqlite
from fastapi import APIRouter, Depends, Query

from dependencies import get_db, success, fail

router = APIRouter(tags=["知识库"])


@router.get("/api/articles")
async def list_articles(
    page: int = Query(1, ge=1, description="页码，从 1 开始"),
    page_size: int = Query(20, ge=1, le=100, description="每页条数"),
    platform: str | None = Query(None, description="按平台筛选: wechat/douyin/bilibili"),
    db: aiosqlite.Connection = Depends(get_db),
) -> dict:
    """获取文章列表，支持分页和按平台筛选。"""
    # 构建 WHERE 子句
    where = ""
    params: list = []
    if platform:
        where = "WHERE platform = ?"
        params.append(platform)

    # 总数
    cursor = await db.execute(f"SELECT COUNT(*) FROM articles {where}", params)
    row = await cursor.fetchone()
    total = row[0]

    # 分页查询
    offset = (page - 1) * page_size
    cursor = await db.execute(
        f"SELECT * FROM articles {where} ORDER BY created_at DESC LIMIT ? OFFSET ?",
        params + [page_size, offset],
    )
    rows = await cursor.fetchall()
    items = [dict(r) for r in rows]

    return success(data={
        "items": items,
        "total": total,
        "page": page,
        "page_size": page_size,
    })


@router.get("/api/articles/{article_id}")
async def get_article(
    article_id: str,
    db: aiosqlite.Connection = Depends(get_db),
) -> dict:
    """获取单篇文章详情。"""
    cursor = await db.execute("SELECT * FROM articles WHERE id = ?", [article_id])
    row = await cursor.fetchone()
    if not row:
        return fail(404, "文章不存在")

    article = dict(row)

    # 如果有 wiki 文件，读取内容一起返回
    if article.get("wiki_path"):
        wiki_file = Path(article["wiki_path"])
        if wiki_file.exists():
            article["wiki_content"] = wiki_file.read_text(encoding="utf-8")

    return success(data=article)


@router.delete("/api/articles/{article_id}")
async def delete_article(
    article_id: str,
    db: aiosqlite.Connection = Depends(get_db),
) -> dict:
    """删除文章及所有关联数据（wiki_index / knowledge_chunks / FTS / 文件）。"""
    # 确认文章存在
    cursor = await db.execute("SELECT * FROM articles WHERE id = ?", [article_id])
    row = await cursor.fetchone()
    if not row:
        return fail(404, "文章不存在")

    article = dict(row)

    # 删除关联的数据库记录
    await db.execute("DELETE FROM wiki_index WHERE article_id = ?", [article_id])
    await db.execute("DELETE FROM knowledge_chunks WHERE article_id = ?", [article_id])
    await db.execute("DELETE FROM knowledge_fts WHERE article_id = ?", [article_id])
    await db.execute("DELETE FROM articles WHERE id = ?", [article_id])
    await db.commit()

    # 删除文件系统中的 raw/ wiki/ 文件
    for path_key in ("raw_path", "wiki_path"):
        file_path = article.get(path_key)
        if file_path:
            p = Path(file_path)
            if p.exists():
                p.unlink()

    return success(message="删除成功")
