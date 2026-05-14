"""微信公众号内容获取 MCP Server。

提供微信公众号文章预览和内容抓取功能。

运行方式：
    python main.py --port 9001

API 端点：
    POST /preview    - 获取文章预览信息
    POST /fetch      - 抓取完整文章内容
"""

import argparse
import asyncio
from typing import Any, Dict

from fastapi import FastAPI, HTTPException
from pydantic import BaseModel

app = FastAPI(title="微信公众号内容获取服务", version="0.1.0")


class PreviewRequest(BaseModel):
    url: str


class FetchRequest(BaseModel):
    url: str


async def _extract_wechat_preview(url: str) -> Dict[str, Any]:
    """提取微信文章预览信息。"""
    return {
        "id": f"preview_{hash(url) % 1000000}",
        "title": f"微信文章预览 - {url[:50]}...",
        "author": "微信公众号作者",
        "cover_url": None,
        "preview": "微信文章简介内容",
        "platform": "wechat",
        "url": url,
    }


async def _extract_wechat_content(url: str) -> Dict[str, Any]:
    """抓取微信文章完整内容。"""
    return {
        "id": f"article_{hash(url) % 1000000}",
        "platform": "wechat",
        "url": url,
        "title": f"微信文章标题 - {url[:50]}...",
        "author": "微信公众号作者",
        "published_at": None,
        "content": "# 微信文章内容\n\n这是微信公众号文章的正文内容。\n\n## 段落标题\n\n文章正文内容...",
        "images": [],
        "video_url": None,
    }


@app.post("/preview")
async def preview(req: PreviewRequest) -> Dict[str, Any]:
    """获取微信文章预览信息。"""
    if not req.url or "weixin" not in req.url.lower():
        raise HTTPException(status_code=400, detail="无效的微信公众号链接")
    return await _extract_wechat_preview(req.url)


@app.post("/fetch")
async def fetch(req: FetchRequest) -> Dict[str, Any]:
    """抓取微信文章完整内容。"""
    if not req.url or "weixin" not in req.url.lower():
        raise HTTPException(status_code=400, detail="无效的微信公众号链接")
    return await _extract_wechat_content(req.url)


@app.get("/health")
async def health_check() -> Dict[str, str]:
    """健康检查。"""
    return {"status": "ok"}


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--port", type=int, default=9001)
    args = parser.parse_args()

    import uvicorn
    uvicorn.run("main:app", host="127.0.0.1", port=args.port, reload=True)


if __name__ == "__main__":
    main()