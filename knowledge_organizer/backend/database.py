import sys, os
sys.path.insert(0, os.path.join(os.path.dirname(__file__), "_lib"))
"""数据库初始化和连接管理模块。"""

from pathlib import Path

import aiosqlite

DB_DIR = Path(__file__).parent.parent / "data"
DB_PATH = DB_DIR / "knowledge.db"


async def get_db() -> aiosqlite.Connection:
    """获取 SQLite 数据库连接。"""
    db = await aiosqlite.connect(str(DB_PATH))
    db.row_factory = aiosqlite.Row
    await db.execute("PRAGMA journal_mode=WAL")
    return db


async def init_db() -> None:
    """初始化数据库表结构（幂等）。"""
    DB_DIR.mkdir(parents=True, exist_ok=True)
    db = await get_db()
    try:
        await db.executescript("""
            CREATE TABLE IF NOT EXISTS articles (
                id TEXT PRIMARY KEY,
                platform TEXT NOT NULL,
                url TEXT NOT NULL UNIQUE,
                title TEXT NOT NULL DEFAULT '',
                raw_path TEXT,
                wiki_path TEXT,
                summary TEXT,
                tags TEXT,
                status TEXT NOT NULL DEFAULT 'pending',
                error_message TEXT,
                created_at TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
                updated_at TEXT NOT NULL DEFAULT (datetime('now', 'localtime'))
            );

            CREATE TABLE IF NOT EXISTS settings (
                key TEXT PRIMARY KEY,
                value TEXT NOT NULL
            );

            CREATE TABLE IF NOT EXISTS wiki_index (
                id TEXT PRIMARY KEY,
                article_id TEXT NOT NULL,
                slug TEXT NOT NULL,
                category TEXT NOT NULL DEFAULT '未分类',
                title TEXT NOT NULL,
                tags TEXT,
                FOREIGN KEY (article_id) REFERENCES articles(id)
            );

            CREATE TABLE IF NOT EXISTS knowledge_chunks (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                article_id TEXT NOT NULL,
                content TEXT NOT NULL,
                embedding TEXT,
                chunk_index INTEGER NOT NULL,
                FOREIGN KEY (article_id) REFERENCES articles(id)
            );

            CREATE VIRTUAL TABLE IF NOT EXISTS knowledge_fts USING fts5(
                content, source_url, article_id, tokenize='unicode61'
            );
        """)
        await db.commit()
    finally:
        await db.close()
