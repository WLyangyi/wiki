"""FastAPI 依赖注入与响应辅助模块。

提供：
- get_db: 请求级数据库连接依赖（每次请求自动获取和关闭连接）
- success / fail: 统一 JSON 响应格式构建函数
"""

from typing import Any, AsyncIterator
from database import get_db as _get_raw_db
import aiosqlite



async def get_db() -> AsyncIterator[aiosqlite.Connection]:
    """FastAPI Depends 用数据库连接依赖。

    每个请求获取一个独立的 aiosqlite 连接，请求处理完毕后自动关闭。
    用法:
        @router.get("/api/xxx")
        async def handler(db: aiosqlite.Connection = Depends(get_db)):
            ...
    """
    db = await _get_raw_db()
    try:
        yield db
    finally:
        await db.close()


def success(data: Any = None, message: str = "success") -> dict:
    """构建统一成功响应。

    返回:
        {"code": 0, "message": "success", "data": {...}}
    """
    return {"code": 0, "message": message, "data": data}


def fail(code: int, message: str) -> dict:
    """构建统一错误响应。

    返回:
        {"code": <code>, "message": <message>, "data": None}
    """
    return {"code": code, "message": message, "data": None}
