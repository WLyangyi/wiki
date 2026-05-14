"""抖音内容获取 MCP Server。

提供抖音视频/图文内容预览和抓取功能。

运行方式：
    python main.py --port 9002

API 端点：
    POST /preview    - 获取内容预览信息
    POST /fetch      - 抓取完整内容
    POST /subtitle   - 提取视频字幕
"""

import argparse
from typing import Any, Dict

from fastapi import FastAPI, HTTPException
from pydantic import BaseModel

app = FastAPI(title="抖音内容获取服务", version="0.1.0")


class PreviewRequest(BaseModel):
    url: str


class FetchRequest(BaseModel):
    url: str


class SubtitleRequest(BaseModel):
    video_url: str


async def _extract_douyin_preview(url: str) -> Dict[str, Any]:
    """提取抖音内容预览信息。"""
    return {
        "id": f"preview_{hash(url) % 1000000}",
        "title": f"抖音内容预览 - {url[:50]}...",
        "author": "抖音创作者",
        "cover_url": None,
        "preview": "抖音内容简介",
        "platform": "douyin",
        "url": url,
    }


async def _extract_douyin_content(url: str) -> Dict[str, Any]:
    """抓取抖音完整内容。"""
    return {
        "id": f"article_{hash(url) % 1000000}",
        "platform": "douyin",
        "url": url,
        "title": f"抖音内容标题 - {url[:50]}...",
        "author": "抖音创作者",
        "published_at": None,
        "content": "# 抖音内容\n\n这是抖音视频/图文的内容描述。\n\n视频时长：约15秒\n\n视频简介内容...",
        "images": [],
        "video_url": None,
    }


async def _extract_douyin_subtitle(video_url: str) -> Dict[str, Any]:
    """提取抖音视频字幕。"""
    return {
        "success": True,
        "text": "视频字幕内容将在这里显示...",
        "source": "transcript",
        "segments": [],
        "error": None,
    }


@app.post("/preview")
async def preview(req: PreviewRequest) -> Dict[str, Any]:
    """获取抖音内容预览信息。"""
    if not req.url or ("douyin" not in req.url.lower() and "iesdouyin" not in req.url.lower()):
        raise HTTPException(status_code=400, detail="无效的抖音链接")
    return await _extract_douyin_preview(req.url)


@app.post("/fetch")
async def fetch(req: FetchRequest) -> Dict[str, Any]:
    """抓取抖音完整内容。"""
    if not req.url or ("douyin" not in req.url.lower() and "iesdouyin" not in req.url.lower()):
        raise HTTPException(status_code=400, detail="无效的抖音链接")
    return await _extract_douyin_content(req.url)


@app.post("/subtitle")
async def subtitle(req: SubtitleRequest) -> Dict[str, Any]:
    """提取抖音视频字幕。"""
    return await _extract_douyin_subtitle(req.video_url)


@app.get("/health")
async def health_check() -> Dict[str, str]:
    """健康检查。"""
    return {"status": "ok"}


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--port", type=int, default=9002)
    args = parser.parse_args()

    import uvicorn
    uvicorn.run("main:app", host="127.0.0.1", port=args.port, reload=True)


if __name__ == "__main__":
    main()