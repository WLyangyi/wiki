"""设置路由 —— 读取 / 更新 / 密码修改。

GET  /api/settings          获取所有设置项（key-value）
PUT  /api/settings          批量更新设置（API Key / 模型 / 偏好等）
PUT  /api/settings/password 修改应用锁屏密码（需验证原密码）
"""

import hashlib
import os

import aiosqlite
from fastapi import APIRouter, Depends
from pydantic import BaseModel

from dependencies import get_db, success, fail


def _hash_password(password: str) -> str:
    """使用 PBKDF2-SHA256 哈希密码。"""
    salt = os.urandom(32)
    key = hashlib.pbkdf2_hmac("sha256", password.encode("utf-8"), salt, 100000)
    return salt.hex() + ":" + key.hex()


def _verify_password(password: str, stored: str) -> bool:
    """验证密码是否匹配存储的哈希值。"""
    try:
        salt_hex, key_hex = stored.split(":")
        salt = bytes.fromhex(salt_hex)
        key = bytes.fromhex(key_hex)
        new_key = hashlib.pbkdf2_hmac("sha256", password.encode("utf-8"), salt, 100000)
        return new_key == key
    except (ValueError, AttributeError):
        return False

router = APIRouter(tags=["设置"])


class SettingsUpdate(BaseModel):
    """可更新的设置项。所有字段可选，仅更新传入的字段。"""
    api_key: str | None = None
    api_provider: str | None = None       # openai / claude
    model: str | None = None              # gpt-4o / claude-sonnet-4-20250514 等
    whisper_model: str | None = None      # tiny / base / small / medium
    mcp_manual: str | None = None         # true=手动启动 MCP Server


class PasswordChange(BaseModel):
    old_password: str
    new_password: str


@router.get("/api/settings")
async def get_settings(db: aiosqlite.Connection = Depends(get_db)) -> dict:
    """获取所有设置项，返回 key-value 字典。"""
    cursor = await db.execute("SELECT key, value FROM settings")
    rows = await cursor.fetchall()
    settings_dict = {row["key"]: row["value"] for row in rows}
    return success(data=settings_dict)


@router.put("/api/settings")
async def update_settings(
    req: SettingsUpdate,
    db: aiosqlite.Connection = Depends(get_db),
) -> dict:
    """批量更新设置项。使用 UPSERT 语义：key 不存在则插入，存在则更新。"""
    updates = req.model_dump(exclude_none=True)
    if not updates:
        return fail(400, "没有需要更新的字段")

    for key, value in updates.items():
        await db.execute(
            """INSERT INTO settings(key, value) VALUES(?, ?)
               ON CONFLICT(key) DO UPDATE SET value = excluded.value""",
            [key, str(value)],
        )
    await db.commit()
    return success(message="设置已更新")


@router.put("/api/settings/password")
async def change_password(
    req: PasswordChange,
    db: aiosqlite.Connection = Depends(get_db),
) -> dict:
    """修改应用密码。首次设置时 old_password 可为空。"""
    # 查询现有密码哈希
    cursor = await db.execute(
        "SELECT value FROM settings WHERE key = 'app_password'"
    )
    row = await cursor.fetchone()
    stored_hash = row["value"] if row else None

    # 已有密码时验证旧密码
    if stored_hash is not None and not _verify_password(req.old_password, stored_hash):
        return fail(400, "原密码不正确")

    # 存储新密码哈希
    new_hash = _hash_password(req.new_password)
    await db.execute(
        """INSERT INTO settings(key, value) VALUES('app_password', ?)
           ON CONFLICT(key) DO UPDATE SET value = excluded.value""",
        [new_hash],
    )
    await db.commit()
    return success(message="密码已修改")
