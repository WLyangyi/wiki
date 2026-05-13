"""知识整理助手 FastAPI 应用入口。"""

from contextlib import asynccontextmanager
from typing import AsyncIterator

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from database import init_db
from routers import fetch, process, articles, qa, settings


@asynccontextmanager
async def lifespan(app: FastAPI) -> AsyncIterator[None]:
    """应用生命周期管理：启动时初始化数据库。"""
    await init_db()
    yield


app = FastAPI(title="知识整理助手 API", version="0.1.0", lifespan=lifespan)

# CORS — MVP 阶段允许所有来源（Flutter 同机运行 localhost:8000）
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=False,
    allow_methods=["*"],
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
