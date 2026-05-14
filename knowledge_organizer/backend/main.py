"""知识整理助手 FastAPI 应用入口。"""

import os
from contextlib import asynccontextmanager
from typing import AsyncIterator

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from database import init_db
from logging_config import setup_logging, get_logger
from routers import fetch, process, articles, qa, settings

logger = get_logger(__name__)


@asynccontextmanager
async def lifespan(app: FastAPI) -> AsyncIterator[None]:
    """应用生命周期管理：启动时初始化数据库和日志。"""
    log_level = os.getenv("LOG_LEVEL", "INFO")
    log_color = os.getenv("LOG_COLOR", "true").lower() == "true"
    setup_logging(level=log_level, color=log_color)
    
    await init_db()
    logger.info("知识整理助手 API 启动成功")
    yield


app = FastAPI(title="知识整理助手 API", version="0.1.0", lifespan=lifespan)

# CORS 配置 - 从环境变量读取允许的来源
allowed_origins = os.getenv(
    "ALLOWED_ORIGINS",
    "http://localhost:8000,http://localhost:5000,http://127.0.0.1:8000,http://127.0.0.1:5000"
).split(",")

app.add_middleware(
    CORSMiddleware,
    allow_origins=allowed_origins,
    allow_credentials=True,
    allow_methods=["GET", "POST", "PUT", "DELETE", "OPTIONS"],
    allow_headers=["*"],
)

# ── 路由注册 ──────────────────────────────────────────────
app.include_router(fetch.router)       # POST /api/fetch
app.include_router(process.router)     # POST /api/process
app.include_router(articles.router)    # GET/DELETE /api/articles, /api/articles/{id}
app.include_router(qa.router)          # POST /api/qa (SSE)
app.include_router(settings.router)    # GET/PUT /api/settings, PUT /api/settings/password


@app.get("/health")
async def health_check() -> dict[str, str]:
    """健康检查端点。"""
    return {"status": "ok"}


if __name__ == "__main__":
    import uvicorn
    uvicorn.run("main:app", host="0.0.0.0", port=8000, reload=True)
